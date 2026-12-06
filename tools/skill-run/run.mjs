// Runs the analysis skill on corpus sentences, one fresh model session
// per sentence, and records each raw reply (P2-T08; design, "Testing the
// skill"). Owner-side: it calls the Claude Code CLI, which needs the
// network and is billed, so it runs outside the sandbox, by the
// supervising session, never by an implementer step.
//
// Each session is `claude -p` in an empty directory, with no tools, no
// settings, no MCP servers and no saved session; its system prompt is
// the skill's three files and its one message names the sentence. So a
// run sees only the skill and the sentence (owner, 2026-12-05).
//
// Usage: node tools/skill-run/run.mjs <out-dir> <model>... [-- <id>...]
// Writes <out-dir>/<model>/<id>.txt (the reply, byte for byte; plain
// text, since it is the model's words, not the project's prose),
// <out-dir>/references/<id>.json (each reference as it stood, so the run
// is judged against what it was run with) and <out-dir>/run.json (what
// produced them, with each sentence's group). Without ids it runs every
// corpus row and held-out sentence. Existing replies are kept, so a run
// cut off part-way resumes.

import { execFile } from "node:child_process"
import { createHash } from "node:crypto"
import {
  mkdtemp, mkdir, readFile, readdir, rm, writeFile
} from "node:fs/promises"
import { existsSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { promisify } from "node:util"

const run = promisify(execFile)

const skillFiles = [
  "skills/pinnule-analysis/SKILL.md",
  "skills/pinnule-analysis/format.md",
  "skills/pinnule-analysis/examples.md"]

const corpusDirectories = ["docs/corpus/phase-2", "docs/corpus/held-out"]

const parallelSessions = 4

// A session that runs past this is taken as stalled, killed and tried
// again, up to `tries` times in all; a normal one takes seconds.
const sessionTimeoutMs = 300000
const tries = 3

const messageFor = (sentence) =>
  `Encode this sentence for Pinnule:\n\n${sentence}`

const flags = [
  "-p", "--tools", "", "--setting-sources", "", "--strict-mcp-config",
  "--mcp-config", "{\"mcpServers\":{}}", "--no-session-persistence",
  "--output-format", "json"]

const sha256 = (text) => createHash("sha256").update(text).digest("hex")

const systemPrompt = async () => {
  const parts = await Promise.all(skillFiles.map(async (path) =>
    `<file path="${path}">\n${await readFile(path, "utf8")}</file>`))
  return "You have this skill. Its files follow.\n\n" + parts.join("\n\n")
}

const sentences = async () => {
  const found = []
  for (const directory of corpusDirectories) {
    for (const name of (await readdir(directory)).sort()) {
      if (!name.endsWith(".json")) continue
      const document = JSON.parse(await readFile(join(directory, name)))
      found.push({ id: name.slice(0, -5), sentence: document.sentence,
        path: join(directory, name) })
    }
  }
  return found
}

// A held-out row is held-out; any other row is in-skill when its sentence
// appears, character for character, in the skill's files (owner,
// 2026-12-05), and corpus otherwise.
const groupOf = (item, prompt) =>
  item.id.startsWith("H") ? "held-out"
    : prompt.includes(item.sentence) ? "in-skill" : "corpus"

const session = async (model, prompt, sentence) => {
  const empty = await mkdtemp(join(tmpdir(), "skill-run-"))
  try {
    const launched = run("claude",
      [...flags, "--model", model, "--system-prompt", prompt,
        messageFor(sentence)],
      { cwd: empty, maxBuffer: 1 << 26, timeout: sessionTimeoutMs })
    // Close standard input, or the CLI waits for it before it starts.
    launched.child.stdin.end()
    const { stdout } = await launched
    return JSON.parse(stdout)
  } finally {
    await rm(empty, { recursive: true, force: true })
  }
}

const recordOne = async (outDirectory, model, prompt, item, log) => {
  const path = join(outDirectory, model, `${item.id}.txt`)
  if (existsSync(path)) return
  const { result, attempts } = await withRetries(() =>
    session(model, prompt, item.sentence), `${model} ${item.id}`)
  if (result.is_error) throw new Error(`${model} ${item.id}: ${result.result}`)
  await writeFile(path, result.result)
  const usage = result.usage
  log.push({ model, id: item.id, attempts,
    servedBy: Object.keys(result.modelUsage ?? {}),
    inputTokens: usage.input_tokens,
    cacheCreationTokens: usage.cache_creation_input_tokens,
    cacheReadTokens: usage.cache_read_input_tokens,
    outputTokens: usage.output_tokens,
    durationMs: result.duration_ms, costUsd: result.total_cost_usd })
  console.log(`${model} ${item.id} done`)
}

// A run resumes only with the inputs it began with: the same models, the
// same system prompt and the same reference for every id it already
// holds. Anything else needs a fresh directory, or old replies would be
// recorded against new inputs.
const refuseChangedInputs = async (outDirectory, models, prompt, chosen) => {
  const recordPath = join(outDirectory, "run.json")
  if (!existsSync(recordPath)) return
  const earlier = JSON.parse(await readFile(recordPath, "utf8"))
  const changed = []
  if (JSON.stringify(earlier.models) !== JSON.stringify(models)) {
    changed.push("models")
  }
  if (earlier.systemPromptSha256 !== sha256(prompt)) {
    changed.push("the skill's files")
  }
  for (const item of chosen) {
    const kept = join(outDirectory, "references", `${item.id}.json`)
    if (existsSync(kept) && sha256(await readFile(kept, "utf8"))
      !== sha256(await readFile(item.path, "utf8"))) {
      changed.push(`the reference ${item.id}`)
    }
  }
  if (changed.length > 0) {
    console.error(`${outDirectory} was run with other inputs `
      + `(${changed.join(", ")}); use a fresh directory`)
    process.exit(2)
  }
}

// Runs a session, trying a stalled (killed) one again; any other failure,
// or a third stall, stops the run.
const withRetries = async (start, label, attempt = 1) => {
  try {
    return { result: await start(), attempts: attempt }
  } catch (error) {
    if (!error.killed || attempt >= tries) throw error
    console.log(`${label} stalled; trying again (${attempt + 1} of ${tries})`)
    return withRetries(start, label, attempt + 1)
  }
}

const inBatches = async (jobs, size) => {
  for (let start = 0; start < jobs.length; start += size) {
    await Promise.all(jobs.slice(start, start + size).map((job) => job()))
  }
}

const main = async () => {
  const argv = process.argv.slice(2)
  const split = argv.indexOf("--")
  const head = split < 0 ? argv : argv.slice(0, split)
  const ids = split < 0 ? [] : argv.slice(split + 1)
  const [outDirectory, ...models] = head
  if (!outDirectory || models.length === 0) {
    console.error("usage: run.mjs <out-dir> <model>... [-- <id>...]")
    process.exit(2)
  }
  const prompt = await systemPrompt()
  const all = await sentences()
  const chosen = ids.length === 0 ? all : all.filter((s) => ids.includes(s.id))
  await refuseChangedInputs(outDirectory, models, prompt, chosen)
  const log = []
  for (const model of models) {
    await mkdir(join(outDirectory, model), { recursive: true })
  }
  await mkdir(join(outDirectory, "references"), { recursive: true })
  for (const item of chosen) {
    await writeFile(join(outDirectory, "references", `${item.id}.json`),
      await readFile(item.path))
  }
  const jobs = models.flatMap((model) => chosen.map((item) =>
    () => recordOne(outDirectory, model, prompt, item, log)))
  try {
    await inBatches(jobs, parallelSessions)
  } finally {
    await writeRecord(outDirectory, models, prompt, chosen, log)
  }
}

// Writes run.json, after a run that stopped part-way too, so the replies
// already written keep their record.
const writeRecord = async (outDirectory, models, prompt, chosen, log) => {
  const { stdout: version } = await run("claude", ["--version"])
  const { stdout: commit } = await run("git", ["rev-parse", "HEAD"])
  const recordPath = join(outDirectory, "run.json")
  const earlier = existsSync(recordPath)
    ? JSON.parse(await readFile(recordPath, "utf8"))
    : { sessions: [], groups: {} }
  // A resumed run keeps the version and commit it began with; the guard
  // above has checked that its inputs are unchanged.
  await writeFile(recordPath, JSON.stringify({
    ...earlier,
    claudeCode: earlier.claudeCode ?? version.trim(),
    commit: earlier.commit ?? commit.trim(), models,
    flags, message: messageFor("<sentence>"),
    systemPromptSha256: sha256(prompt),
    groups: { ...earlier.groups, ...Object.fromEntries(chosen.map((item) =>
      [item.id, groupOf(item, prompt)])) },
    skillFiles: Object.fromEntries(await Promise.all(skillFiles.map(
      async (path) => [path, sha256(await readFile(path, "utf8"))]))),
    sessions: [...earlier.sessions, ...log]
  }, null, 2) + "\n")
}

await main()
