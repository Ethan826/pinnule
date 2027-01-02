// Tests for .githooks/pre-push and scripts/pre-push.mjs (CI-2), part one:
// main and the notes. The installed hook is executable. It reads every
// line: a bad main that comes second is refused. It checks the commit
// being pushed, not local main, tried both ways. It requires the old hash
// git gives it to be the one fetched, and the URL git gives it to be
// origin's. It refuses a deletion of main, a main on another remote, and
// the notes ref by name or by a mirror push.
// Branches and tags are in scripts/pre-push-branches.test.mjs.

import assert from "node:assert/strict"
import { statSync } from "node:fs"
import { join } from "node:path"
import { after, describe, it } from "node:test"
import {
  answerRuns,
  commitWith,
  createWorld,
  gitIn,
  hookPath,
  mains,
  push,
  readyCommit,
  removeWorld,
  runHook,
} from "./landing-fixtures.mjs"
import { notesRef } from "./second-reader-note.mjs"

const worlds = []
after(() => worlds.forEach(removeWorld))

const newWorld = async () => {
  const world = await createWorld()
  worlds.push(world)
  return world
}

const zero = "0".repeat(40)

const failLine = (count) =>
  `pre-push: FAIL (${count} finding${count === 1 ? "" : "s"})`

/** A push the hook refused, with these findings among git's lines. */
const assertRefused = (result, findings) => {
  assert.equal(result.status, 1, result.stderr)
  for (const finding of findings) {
    assert.ok(result.errors.includes(finding), `${finding}\n${result.stderr}`)
  }
  // git gives the hook its own output, so the last line may be on either.
  const lines = [...result.stdout.split("\n"), ...result.errors]
  assert.ok(lines.includes(failLine(findings.length)), lines.join("\n"))
}

const remoteHas = (world, ref) =>
  gitIn(world, world.remote, ["for-each-ref", "--format=%(refname)", ref])
    !== ""

/** A clean commit with no run on GitHub and no verdict recorded. */
const unready = (world) => {
  const commit = commitWith(world, world.base,
    { "docs/unready.md": "Unready.\n" }, "Unready\n")
  answerRuns(world, commit, [])
  return commit
}

const unreadyFindings = (commit) => [
  `no run of ci.yml on ${commit} was started by a push to a ci/ branch`,
  `no verdict is recorded for ${commit} under ${notesRef}`,
]

describe("pre-push, main", () => {
  it("is installed executable", () => {
    assert.notEqual(statSync(hookPath).mode & 0o111, 0)
  })

  it("refuses a bad main that comes second", async () => {
    const world = await newWorld()
    const clean = await readyCommit(world)
    const bad = unready(world)
    const result = await runHook(world, "origin", [
      `refs/heads/ci/clean ${clean} refs/heads/ci/clean ${zero}`,
      `refs/heads/main ${bad} refs/heads/main ${world.base}`,
    ])
    assert.equal(result.status, 1)
    assert.deepEqual(result.errors, unreadyFindings(bad))
  })

  it("passes a good commit while local main is bad", async () => {
    const world = await newWorld()
    const good = await readyCommit(world)
    const bad = unready(world)
    gitIn(world, world.clone, ["update-ref", "refs/heads/main", bad])
    const result = await push(world, ["origin", `${good}:refs/heads/main`])
    assert.equal(result.status, 0, result.stderr)
    assert.equal(mains(world).origin, good)
  })

  it("refuses a bad commit while local main is good", async () => {
    const world = await newWorld()
    const good = await readyCommit(world)
    const bad = unready(world)
    gitIn(world, world.clone, ["update-ref", "refs/heads/main", good])
    const result = await push(world, ["origin", `${bad}:refs/heads/main`])
    assertRefused(result, unreadyFindings(bad))
    assert.equal(mains(world).origin, world.base)
  })

  it("refuses an old hash that is not the one fetched", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    const other = unready(world)
    const result = await runHook(world, "origin",
      [`refs/heads/main ${commit} refs/heads/main ${other}`])
    assert.equal(result.status, 1)
    assert.deepEqual(result.errors, [`git gave ${other} as origin's main, ` +
      `but the fetch found ${world.base}`])
  })

  it("refuses main sent to a URL that is not origin's", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    const elsewhere = join(world.root, "elsewhere.git")
    const result = await runHook(world, "origin",
      [`refs/heads/main ${commit} refs/heads/main ${world.base}`], elsewhere)
    assert.equal(result.status, 1)
    assert.deepEqual(result.errors, [`git pushes to ${elsewhere}, not ` +
      `origin's push URL ${world.remote}`])
  })

  it("refuses main to an origin with a second push URL", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    const elsewhere = join(world.root, "elsewhere.git")
    gitIn(world, world.root, ["init", "--quiet", "--bare", "-b", "main",
      elsewhere])
    for (const url of [world.remote, elsewhere]) {
      gitIn(world, world.clone, ["remote", "set-url", "--add", "--push",
        "origin", url])
    }
    const result = await push(world, ["origin", `${commit}:refs/heads/main`])
    assert.equal(result.status, 1, result.stderr)
    assert.ok(result.errors.includes("origin has 2 push URLs, not one"),
      result.stderr)
    assert.equal(mains(world).origin, world.base)
    assert.equal(gitIn(world, elsewhere, ["for-each-ref"]), "")
  })

  it("refuses a deletion of main", async () => {
    const world = await newWorld()
    const result = await push(world, ["origin", ":refs/heads/main"])
    assertRefused(result, ["the hook refuses to delete main"])
    assert.equal(mains(world).origin, world.base)
  })

  it("refuses main on another remote", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    const other = join(world.root, "other.git")
    gitIn(world, world.root, ["init", "--quiet", "--bare", "-b", "main",
      other])
    gitIn(world, world.clone, ["remote", "add", "other", other])
    const result = await push(world, ["other", `${commit}:refs/heads/main`])
    assertRefused(result, ["main is pushed only to origin, not other"])
    assert.equal(gitIn(world, other, ["for-each-ref"]), "")
  })
})

describe("pre-push, the second reader's notes", () => {
  it("refuses the notes ref by name", async () => {
    const world = await newWorld()
    await readyCommit(world)
    const result = await push(world, ["origin", notesRef])
    assertRefused(result, [`the hook refuses to push ${notesRef}`])
    assert.equal(remoteHas(world, notesRef), false)
  })

  it("refuses the notes ref under another name", async () => {
    const world = await newWorld()
    await readyCommit(world)
    const result = await push(world,
      ["origin", `${notesRef}:refs/notes/elsewhere`])
    assertRefused(result, [`the hook refuses to push ${notesRef}`])
    assert.equal(remoteHas(world, "refs/notes/elsewhere"), false)
  })

  it("refuses the notes ref in a mirror push", async () => {
    const world = await newWorld()
    await readyCommit(world)
    const result = await push(world, ["--mirror", "origin"])
    assert.equal(result.status, 1, result.stderr)
    assert.ok(result.errors.includes(`the hook refuses to push ${notesRef}`),
      result.stderr)
    assert.equal(remoteHas(world, notesRef), false)
  })
})
