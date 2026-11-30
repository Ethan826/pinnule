// Negative gate: some guarantees are that a program does not compile (a
// hidden constructor, an absent instance), and only compiling the
// forbidden program tests them; a grep misses a hand-written instance or
// one that arrives through a superclass. Each module in negative/ must fail
// to build, and its first `-- expect: <text>` line names text the error
// must contain. Adapted from MileAhead's scripts/check-negative.sh.
//
// Rules for a case, learned there by writing them wrong: import the module
// under test qualified, never with a selective list, or the case fails
// whether or not the constructor is exported; and write it so it compiles
// cleanly once the guarantee is lost, rather than failing on another
// error. Show each new case failing on a copy with the guarantee removed.
//
// Cases build one at a time in a copy of the workspace under
// .build/negative, never in the tree, so no other build sees them. The copy
// links the package cache and spago's home, and copies output/, so each
// case compiles only itself. A compiler crash by signal is retried, up to
// three builds; any other result is final. With no cases the gate fails
// once src/ holds a module. Blind spot: it checks that the expected text
// appears in the build's output, not which module raised it.
//
//   node scripts/negative.mjs [root]   (default: the current directory)

import { spawnSync } from "node:child_process"
import { cpSync, existsSync, mkdirSync, readdirSync, readFileSync, rmSync,
  statSync, symlinkSync, writeFileSync } from "node:fs"
import { basename, join, resolve } from "node:path"
import { spagoEnvironment } from "./spago.mjs"

const maxAttempts = 3
const expectPrefix = "-- expect: "
const workspaceFiles = ["spago.yaml", "spago.lock", "src", "test",
  "tools/style/spago.yaml", "tools/style/src"]
const colorCode = /\u001b\[[0-9;]*m/g
const crashPattern = /purs exited with non-ok status code: BySignal/

/** The text after a case's first `-- expect: ` line, if it has one. */
export const expectationOf = (text) =>
  text.split("\n").find((line) => line.startsWith(expectPrefix))
    ?.slice(expectPrefix.length)

/** Whether a build's output shows the compiler killed by a signal. */
export const isCrash = (output) => crashPattern.test(output)

/** The finding for one case's build, or undefined when it passes. */
export const verdictOf = (name, expected, { status, output }) => {
  if (expected === undefined) return `${name}: no '-- expect:' line`
  if (status === 0) return `${name}: COMPILED, and must not`
  const plain = output.replace(colorCode, "")
  return plain.includes(expected)
    ? undefined
    : `${name}: failed, but not with "${expected}"\n${errorLines(plain)}`
}

/** The findings when negative/ has no cases. */
export const emptyFindings = ({ cases, sources }) =>
  cases === 0 && sources > 0
    ? [`negative/ has no cases, and src/ has ${sources} modules`]
    : []

const errorLines = (plain) => {
  const lines = plain.split("\n")
  const start = lines.findIndex((line) => line.startsWith("[ERROR"))
  const shown = start === -1 ? lines.slice(-20) : lines.slice(start, start + 8)
  return shown.map((line) => `      ${line}`).join("\n")
}

const pursFilesUnder = (root) =>
  !existsSync(root) ? []
    : statSync(root).isDirectory()
      ? readdirSync(root).flatMap((name) => pursFilesUnder(join(root, name)))
      : root.endsWith(".purs") ? [root] : []

const linkIfPresent = (from, to) => {
  if (existsSync(from)) symlinkSync(from, to)
}

/** A fresh copy of the workspace to build cases in. */
const prepareCopy = (root) => {
  const work = join(root, ".build/negative")
  rmSync(work, { recursive: true, force: true })
  mkdirSync(join(work, ".build"), { recursive: true })
  for (const path of workspaceFiles) {
    const from = join(root, path)
    if (existsSync(from)) cpSync(from, join(work, path), { recursive: true })
  }
  spagoEnvironment(root)
  linkIfPresent(join(root, ".build/home"), join(work, ".build/home"))
  linkIfPresent(join(root, ".spago"), join(work, ".spago"))
  const output = join(root, "output")
  if (existsSync(output)) cpSync(output, join(work, "output"),
    { recursive: true })
  return work
}

const buildOnce = (work) => {
  const result = spawnSync("spago", ["build"], { cwd: work,
    encoding: "utf8", env: spagoEnvironment(work) })
  return { status: result.status ?? 1,
    output: `${result.stdout ?? ""}${result.stderr ?? ""}` }
}

const buildRetryingCrashes = (work, attempt = 1) => {
  const result = buildOnce(work)
  return result.status !== 0 && isCrash(result.output)
    && attempt < maxAttempts
    ? buildRetryingCrashes(work, attempt + 1)
    : result
}

const checkCase = (work, path) => {
  const name = basename(path, ".purs")
  const text = readFileSync(path, "utf8")
  const expected = expectationOf(text)
  if (expected === undefined) return verdictOf(name, expected, {})
  const staged = join(work, "src", `Negative__${name}.purs`)
  writeFileSync(staged, text)
  const result = buildRetryingCrashes(work)
  rmSync(staged, { force: true })
  return verdictOf(name, expected, result)
}

/** Every finding for a root, and how many cases it read. */
export const run = (root) => {
  const cases = pursFilesUnder(join(root, "negative")).sort()
  const sources = pursFilesUnder(join(root, "src")).length
  if (cases.length === 0) {
    return { cases: 0, findings: emptyFindings({ cases: 0, sources }) }
  }
  const work = prepareCopy(root)
  const findings = cases.map((path) => checkCase(work, path))
    .filter((finding) => finding !== undefined)
  rmSync(work, { recursive: true, force: true })
  return { cases: cases.length, findings }
}

if (import.meta.main) {
  const { cases, findings } = run(resolve(process.argv[2] ?? "."))
  for (const finding of findings) console.error(finding)
  console.log(
    findings.length === 0
      ? `negative: PASS (${cases} cases)`
      : `negative: FAIL (${findings.length} findings in ${cases} cases)`
  )
  process.exit(findings.length === 0 ? 0 : 1)
}
