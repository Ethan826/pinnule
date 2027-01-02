// Tests for scripts/land.mjs (CI-2), part one: landing. A commit that
// meets the four checks lands by the real script through the installed
// hook, and both mains end at its exact hash; each verdict lands with what
// it needs; a green run beside a failed one started by hand lands. Local
// main diverged, and GitHub's main moved after the fetch to a commit
// between the base and this one, are refused and neither main moves. The
// moves of local main after the push are in scripts/land-local.test.mjs.

import assert from "node:assert/strict"
import { after, describe, it } from "node:test"
import { runsPath } from "./landing-ci.mjs"
import {
  answerRuns,
  commitWith,
  createWorld,
  endings,
  gitIn,
  mains,
  pagePath,
  push,
  readyCommit,
  record,
  removeWorld,
  reportText,
  run,
  script,
  writeReport,
} from "./landing-fixtures.mjs"

const worlds = []
after(() => worlds.forEach(removeWorld))

const newWorld = async () => {
  const world = await createWorld()
  worlds.push(world)
  return world
}

const passLine = (commit) => `land: PASS (main is ${commit} on origin and here)`

const assertLanded = (world, result, commit) => {
  assert.equal(result.status, 0, result.stderr)
  assert.ok(result.stdout.split("\n").includes(passLine(commit)),
    result.stdout)
  assert.deepEqual(mains(world), { origin: commit, local: commit })
}

const landWithVerdict = async (verdict, files, optionsOf) => {
  const world = await newWorld()
  const commit = commitWith(world, world.base, files, "A change\n")
  answerRuns(world, commit, [run(1, commit)])
  const report = writeReport(world, "report.md", reportText(commit, verdict))
  const recorded = await record(world, commit, report, optionsOf(world))
  assert.equal(recorded.status, 0, recorded.stderr)
  assertLanded(world, await script(world, "land.mjs", [commit]), commit)
}

describe("land, a commit that meets the four checks", () => {
  it("lands through the installed hook, both mains at its hash", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    const result = await script(world, "land.mjs", [commit.slice(0, 12)])
    assertLanded(world, result, commit)
    assert.ok(result.errors.includes("pre-push: PASS (1 refs)") ||
      result.stdout.includes("pre-push: PASS (1 refs)"), result.stderr)
    const asked = world.requests.filter((path) =>
      path === pagePath(runsPath(commit)))
    assert.equal(asked.length, 2, "the script and the hook each read runs")
  })

  it("lands with the verdict NOTHING", async () => {
    await landWithVerdict("NOTHING", { "README.md": "New.\n" }, () => [])
  })

  it("lands with LESSON ONLY, the lesson's file and its words", async () => {
    await landWithVerdict("LESSON ONLY", { "README.md": "New.\n" },
      (world) => ["--recorded-in", writeReport(world, "lessons.md",
        "Lessons.\nKeep the lease.\n"), "--lesson", "Keep the lease."])
  })

  it("lands with FAILURE STANDS, the owner's words and the date", async () => {
    await landWithVerdict("FAILURE STANDS", { "README.md": "New.\n" },
      () => ["--owner-approved", "Land it; I know of the failure.",
        "--date", "2027-01-01"])
  })

  it("lands with a green run beside a failed one started by hand",
    async () => {
      const world = await newWorld()
      const commit = await readyCommit(world)
      answerRuns(world, commit, [run(1, commit), run(2, commit,
        { event: "workflow_dispatch", head_branch: "main",
          conclusion: endings.failed })])
      assertLanded(world, await script(world, "land.mjs", [commit]), commit)
    })
})

describe("land, main elsewhere", () => {
  it("refuses a local main that has diverged, and nothing moves",
    async () => {
      const world = await newWorld()
      const commit = await readyCommit(world)
      const diverged = commitWith(world, world.base,
        { "docs/local.md": "Local work.\n" }, "Local work\n")
      gitIn(world, world.clone, ["update-ref", "refs/heads/main", diverged])
      const result = await script(world, "land.mjs", [commit])
      assert.equal(result.status, 1)
      assert.deepEqual(result.errors,
        [`local main, ${diverged}, is not an ancestor of ${commit}`])
      assert.deepEqual(mains(world),
        { origin: world.base, local: diverged })
    })

  it("moves nothing when GitHub's main moved after the fetch to a commit " +
    "between the base and this one", async () => {
    const world = await newWorld()
    const between = commitWith(world, world.base,
      { "docs/between.md": "Between.\n" }, "Between\n")
    const commit = await readyCommit(world, between)
    const sent = await push(world, ["--quiet", "--no-verify", "origin",
      `${between}:refs/heads/ci/between`])
    assert.equal(sent.status, 0, sent.stderr)
    let moved = false
    world.onRequest = (path) => {
      if (moved || path !== pagePath(runsPath(commit))) return
      moved = true
      gitIn(world, world.remote, ["update-ref", "refs/heads/main", between])
    }
    const result = await script(world, "land.mjs", [commit])
    assert.equal(result.status, 1)
    assert.ok(result.errors.includes(`the push of ${commit} to origin's ` +
      "main failed, so neither main moved"), result.stderr)
    assert.deepEqual(mains(world), { origin: between, local: world.base })
  })
})
