// Worlds for the landing tests (CI-2): a temporary bare repository as
// origin, a clone of it with the project's .githooks installed as its
// `core.hooksPath`, a home holding an invented denylist, and a local
// server giving saved answers in place of GitHub's. Nothing here uses the
// network, the real list or the real main. The scripts and the hook under
// test are the real ones, run as child processes.

import { execFileSync, spawn } from "node:child_process"
import {
  mkdirSync,
  mkdtempSync,
  readFileSync,
  realpathSync,
  rmSync,
  writeFileSync,
} from "node:fs"
import { createServer } from "node:http"
import { tmpdir } from "node:os"
import { dirname, join, resolve } from "node:path"
import { fileURLToPath } from "node:url"
import { ciJobs, jobsPath, runsPath } from "./landing-ci.mjs"
import { githubVariable } from "./landing-github.mjs"

const project = resolve(dirname(fileURLToPath(import.meta.url)), "..")

/** GitHub's words for a run's endings, kept as data (the spelling gate
 * refuses one of them). */
export const endings = JSON.parse(readFileSync(
  join(project, "test/fixtures/run-endings.json"), "utf8"))

/** The invented denylist's one entry. */
export const forbidden = "quokka marmalade"

const apiPrefix = "/repos/owner/pinnule"

const cleanEnvironment = () => Object.fromEntries(
  Object.entries(process.env).filter(([name]) =>
    !name.startsWith("GIT_") && name !== "GITHUB_TOKEN" &&
    name !== githubVariable))

/** Runs git in a world, with its home; gives its output, trimmed. */
export const gitIn = (world, cwd, args, input, extra = {}) =>
  execFileSync("git", args, { cwd, input, encoding: "utf8",
    env: { ...world.env, ...extra }, stdio: ["pipe", "pipe", "pipe"] })
    .trim()

let indexes = 0

/** A commit in the clone, made from git's objects alone (no hook runs):
 * the first parent's tree with `files` written (a `null` removes a file).
 * `parent` is a hash, a list of them, or `undefined` for a root. */
export const commitWith = (world, parent, files, message) => {
  indexes += 1
  const index = join(world.root, `index-${indexes}`)
  const parents = parent === undefined ? [] : [parent].flat()
  const git = (args, input) =>
    gitIn(world, world.clone, args, input, { GIT_INDEX_FILE: index })
  git(parents.length === 0 ? ["read-tree", "--empty"]
    : ["read-tree", parents[0]])
  for (const [path, text] of Object.entries(files)) {
    if (text === null) {
      git(["update-index", "--force-remove", path])
    } else {
      const oid = git(["hash-object", "-w", "--stdin"], text)
      git(["update-index", "--add", "--cacheinfo", `100644,${oid},${path}`])
    }
  }
  const tree = git(["write-tree"])
  rmSync(index, { force: true })
  return git(["commit-tree", tree,
    ...parents.flatMap((each) => ["-p", each]), "-F", "-"], message)
}

/** A run of ci.yml on a commit, green from a ci/ branch unless changed. */
export const run = (id, commit, changes = {}) => ({
  id,
  head_sha: commit,
  event: "push",
  head_branch: "ci/work",
  status: endings.completed,
  conclusion: endings.passed,
  run_attempt: 1,
  ...changes,
})

let jobIds = 0

/** A job of a run, green unless changed, with an id of its own. */
export const job = (name, changes = {}) => ({
  id: (jobIds += 1),
  name,
  status: endings.completed,
  conclusion: endings.passed,
  ...changes,
})

/** The seven jobs of CI-1, green. */
export const greenJobs = () => ciJobs.map((name) => job(name))

/** The path GitHub's page of a list is asked for at. */
export const pagePath = (path, page = 1) =>
  `${path}&per_page=100&page=${page}`

/** Saves GitHub's answer for a path: a body as JSON, or text as given;
 * `cut` ends the connection halfway through the body. */
export const answer = (world, path, body, status = 200, cut = false) => {
  world.answers.set(path, { status, cut,
    text: typeof body === "string" ? body : JSON.stringify(body) })
}

/** Saves answers for runs on a commit and each run's jobs, each on one
 * page. */
export const answerRuns = (world, commit, runs, jobsOf = greenJobs) => {
  answer(world, pagePath(runsPath(commit)),
    { total_count: runs.length, workflow_runs: runs })
  for (const each of runs) {
    const jobs = jobsOf(each)
    answer(world, pagePath(jobsPath(each.id)),
      { total_count: jobs.length, jobs })
  }
}

const startServer = (world) => new Promise((done) => {
  const server = createServer((request, response) => {
    const path = request.url.startsWith(apiPrefix)
      ? request.url.slice(apiPrefix.length)
      : request.url
    world.requests.push(path)
    world.authorizations.push(request.headers.authorization)
    world.onRequest?.(path)
    const saved = world.answers.get(path) ?? { status: 404, text: "{}" }
    const length = Buffer.byteLength(saved.text) * (saved.cut ? 2 : 1)
    response.writeHead(saved.status, { "Content-Type": "application/json",
      "Content-Length": String(length) })
    if (saved.cut) response.write(saved.text, () => response.destroy())
    else response.end(saved.text)
  })
  server.listen(0, "127.0.0.1", () => done(server))
})

/** A new world: origin holding a base commit on main, and a clone with
 * main checked out at it and origin/main fetched. */
export const createWorld = async () => {
  const root = realpathSync(mkdtempSync(join(tmpdir(), "landing-")))
  const home = join(root, "home")
  mkdirSync(join(home, ".config/pinnule"), { recursive: true })
  writeFileSync(join(home, ".config/pinnule/denylist"), `${forbidden}\n`)
  const world = { root, home, remote: join(root, "origin.git"),
    clone: join(root, "clone"), answers: new Map(), requests: [],
    authorizations: [] }
  world.server = await startServer(world)
  const api = `http://127.0.0.1:${world.server.address().port}${apiPrefix}`
  world.env = { ...cleanEnvironment(), HOME: home,
    GIT_CONFIG_NOSYSTEM: "1", GIT_AUTHOR_NAME: "Tester",
    GIT_AUTHOR_EMAIL: "tester@example.invalid", GIT_COMMITTER_NAME: "Tester",
    GIT_COMMITTER_EMAIL: "tester@example.invalid",
    [githubVariable]: JSON.stringify({ api, origins: [world.remote] }) }
  gitIn(world, root, ["init", "--quiet", "--bare", "-b", "main",
    world.remote])
  gitIn(world, root, ["clone", "--quiet", world.remote, world.clone])
  world.base = commitWith(world, undefined,
    { "README.md": "A base.\n", "docs/lessons.md": "Lessons.\n" }, "Base\n")
  gitIn(world, world.clone, ["push", "--quiet", "--no-verify", "origin",
    `${world.base}:refs/heads/main`])
  gitIn(world, world.clone, ["fetch", "--quiet", "origin"])
  gitIn(world, world.clone, ["update-ref", "refs/heads/main", world.base])
  gitIn(world, world.clone, ["symbolic-ref", "HEAD", "refs/heads/main"])
  gitIn(world, world.clone, ["reset", "--quiet", "--hard"])
  gitIn(world, world.clone, ["config", "core.hooksPath",
    join(project, ".githooks")])
  return world
}

/** Removes a world. */
export const removeWorld = (world) => {
  world.server.close()
  rmSync(world.root, { recursive: true, force: true })
}

/** Runs a command to its end in a world: `{ status, stdout, stderr,
 * errors }`, `errors` being stderr's lines. */
export const runIn = (world, command, args, input = "") =>
  new Promise((done) => {
    const child = spawn(command, args, { cwd: world.clone, env: world.env })
    const out = []
    const err = []
    child.stdout.on("data", (chunk) => out.push(chunk))
    child.stderr.on("data", (chunk) => err.push(chunk))
    child.stdin.end(input)
    child.on("close", (status) => {
      const stderr = Buffer.concat(err).toString("utf8")
      done({ status, stdout: Buffer.concat(out).toString("utf8"), stderr,
        errors: stderr.split("\n").filter((line) => line !== "") })
    })
  })

/** Runs one of the project's scripts in a world. */
export const script = (world, name, args) =>
  runIn(world, process.execPath, [join(project, "scripts", name), ...args])

/** The installed hook, as git runs it, given its input. */
export const hookPath = join(project, ".githooks/pre-push")

/** Runs the installed hook in a world with the lines git would give it,
 * and the remote's name and URL. */
export const runHook = (world, remote, lines, url = world.remote) =>
  runIn(world, hookPath, [remote, url],
    lines.map((line) => `${line}\n`).join(""))

/** A push from the clone, through the installed hook. */
export const push = (world, args) => runIn(world, "git", ["push", ...args])

/** Makes a commit meet checks 3 and 4: a green run from a ci/ branch and
 * the verdict NOTHING recorded. */
export const prepare = async (world, commit) => {
  answerRuns(world, commit, [run(1, commit)])
  const report = writeReport(world, `report-${commit}.md`,
    reportText(commit, "NOTHING"))
  const recorded = await record(world, commit, report)
  if (recorded.status !== 0) throw new Error(recorded.stderr)
  return commit
}

/** A report whose last two lines give the commit and the verdict. */
export const reportText = (commit, verdict) =>
  `The reader read everything.\n\nCommit: ${commit}\nVerdict: ${verdict}\n`

/** Writes a report in the world; gives its absolute path. */
export const writeReport = (world, name, text) => {
  const path = join(world.root, name)
  writeFileSync(path, text)
  return path
}

/** Records a verdict with the real script. */
export const record = (world, commit, report, options = []) =>
  script(world, "second-reader.mjs", ["record", commit, report, ...options])

/** Where main is on origin and in the clone. */
export const mains = (world) => ({
  origin: gitIn(world, world.remote, ["rev-parse", "refs/heads/main"]),
  local: gitIn(world, world.clone, ["rev-parse", "refs/heads/main"]),
})

/** A clean commit on the base that meets all four checks: a green run
 * from a ci/ branch and the verdict NOTHING recorded. */
export const readyCommit = (world, parent = world.base) =>
  prepare(world, commitWith(world, parent,
    { "README.md": "A change.\n" }, "A clean change\n"))
