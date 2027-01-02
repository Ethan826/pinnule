// Tests for .githooks/pre-push and scripts/pre-push.mjs (CI-2), part two:
// branches and tags get check 2 alone, on every commit beyond origin/main
// (owner, 2027-01-01). The hook refuses a ci/ branch, and a tag, with
// denylisted text in a middle commit or its message, where the tip is
// clean, and an annotated tag whose own message holds it; it lets a clean
// ci/ branch through, and the deletion of one. With no commit beyond
// origin/main (owner, 2027-01-01), it lets a clean branch and clean tags
// through, and refuses a tag whose own message, or a tip whose files, hold
// the text, and a clean tag on a tag whose message holds it; a clean tag on
// a clean tag goes through, both messages read. It refuses a merge beyond
// origin/main, a shallow clone, a tag on no commit, and a ref that is neither
// a branch nor a tag.

import assert from "node:assert/strict"
import { writeFileSync } from "node:fs"
import { join } from "node:path"
import { after, describe, it } from "node:test"
import {
  commitWith,
  createWorld,
  forbidden,
  gitIn,
  push,
  removeWorld,
  runHook,
} from "./landing-fixtures.mjs"

const worlds = []
after(() => worlds.forEach(removeWorld))

const newWorld = async () => {
  const world = await createWorld()
  worlds.push(world)
  return world
}

const zero = "0".repeat(40)

const assertRefused = (result, findings) => {
  assert.equal(result.status, 1, result.stderr)
  for (const finding of findings) {
    assert.ok(result.errors.includes(finding), `${finding}\n${result.stderr}`)
  }
  // git gives the hook its own output, so the last line may be on either.
  const lines = [...result.stdout.split("\n"), ...result.errors]
  assert.ok(lines.includes(`pre-push: FAIL (${findings.length} ` +
    `finding${findings.length === 1 ? "" : "s"})`), lines.join("\n"))
}

const remoteHas = (world, ref) =>
  gitIn(world, world.remote, ["for-each-ref", "--format=%(refname)", ref])
    !== ""

/** A middle commit with these files and message, and a clean tip that
 * removes its files. */
const undone = (world, files, message) => {
  const middle = commitWith(world, world.base, files, message)
  const tip = commitWith(world, middle, Object.fromEntries(
    Object.keys(files).map((path) => [path, null])), "Undo\n")
  return { middle, tip }
}

const middleFile = (world) =>
  undone(world, { "docs/middle.md": `A ${forbidden}.\n` }, "Middle\n")

describe("pre-push, branches and tags", () => {
  it("refuses a ci/ branch with text in a middle commit's file",
    async () => {
      const world = await newWorld()
      const { middle, tip } = middleFile(world)
      const result = await push(world,
        ["origin", `${tip}:refs/heads/ci/work`])
      assertRefused(result, [`denylisted text at ${middle}:docs/middle.md:1`])
      assert.equal(remoteHas(world, "refs/heads/ci/work"), false)
    })

  it("refuses a ci/ branch with text in a middle commit's message",
    async () => {
      const world = await newWorld()
      const { middle, tip } = undone(world, { "docs/middle.md": "Clean.\n" },
        `Middle ${forbidden}\n`)
      const result = await push(world,
        ["origin", `${tip}:refs/heads/ci/work`])
      assertRefused(result, [`denylisted text at the message of ${middle}:1`])
      assert.equal(remoteHas(world, "refs/heads/ci/work"), false)
    })

  it("refuses a tag with text in a middle commit", async () => {
    const world = await newWorld()
    const { middle, tip } = middleFile(world)
    const result = await push(world, ["origin", `${tip}:refs/tags/t1`])
    assertRefused(result, [`denylisted text at ${middle}:docs/middle.md:1`])
    assert.equal(remoteHas(world, "refs/tags/t1"), false)
  })

  it("refuses an annotated tag whose message holds the text", async () => {
    const world = await newWorld()
    const commit = commitWith(world, world.base, { "README.md": "New.\n" },
      "Clean\n")
    gitIn(world, world.clone, ["tag", "-a", "t2", "-m", `On ${forbidden}`,
      commit])
    const tag = gitIn(world, world.clone, ["rev-parse", "refs/tags/t2"])
    const result = await push(world, ["origin", "refs/tags/t2"])
    assertRefused(result, [`denylisted text at the message of ${tag}:1`])
    assert.equal(remoteHas(world, "refs/tags/t2"), false)
  })

  it("lets a clean ci/ branch through, and its deletion", async () => {
    const world = await newWorld()
    const commit = commitWith(world, world.base, { "README.md": "New.\n" },
      "Clean\n")
    const sent = await push(world, ["origin", `${commit}:refs/heads/ci/ok`])
    assert.equal(sent.status, 0, sent.stderr)
    assert.equal(gitIn(world, world.remote, ["rev-parse", "refs/heads/ci/ok"]),
      commit)
    const deleted = await push(world, ["origin", ":refs/heads/ci/ok"])
    assert.equal(deleted.status, 0, deleted.stderr)
    assert.equal(remoteHas(world, "refs/heads/ci/ok"), false)
  })
})

describe("pre-push, nothing beyond origin/main", () => {
  it("lets a clean branch and a clean tag through", async () => {
    const world = await newWorld()
    gitIn(world, world.clone, ["tag", "-a", "v1", "-m", "Release", world.base])
    const sent = await push(world, ["origin",
      `${world.base}:refs/heads/ci/same`, `${world.base}:refs/tags/v0`,
      "refs/tags/v1"])
    assert.equal(sent.status, 0, sent.stderr)
    for (const ref of ["refs/heads/ci/same", "refs/tags/v0", "refs/tags/v1"]) {
      assert.equal(remoteHas(world, ref), true, ref)
    }
  })

  it("refuses a tag whose own message holds the text", async () => {
    const world = await newWorld()
    gitIn(world, world.clone, ["tag", "-a", "v2", "-m", `On ${forbidden}`,
      world.base])
    const tag = gitIn(world, world.clone, ["rev-parse", "refs/tags/v2"])
    const result = await push(world, ["origin", "refs/tags/v2"])
    assertRefused(result, [`denylisted text at the message of ${tag}:1`])
    assert.equal(remoteHas(world, "refs/tags/v2"), false)
  })

  it("refuses a clean tag on a tag whose message holds the text",
    async () => {
      const world = await newWorld()
      gitIn(world, world.clone, ["tag", "-a", "in1", "-m", `On ${forbidden}`,
        world.base])
      gitIn(world, world.clone, ["tag", "-a", "out1", "-m", "Release",
        "refs/tags/in1"])
      const inner = gitIn(world, world.clone, ["rev-parse", "refs/tags/in1"])
      const result = await push(world, ["origin", "refs/tags/out1"])
      assertRefused(result, [`denylisted text at the message of ${inner}:1`])
      assert.equal(remoteHas(world, "refs/tags/out1"), false)
    })

  it("lets a clean tag on a clean tag through", async () => {
    const world = await newWorld()
    gitIn(world, world.clone, ["tag", "-a", "in2", "-m", "Inner", world.base])
    gitIn(world, world.clone, ["tag", "-a", "out2", "-m", "Outer",
      "refs/tags/in2"])
    const sent = await push(world, ["origin", "refs/tags/out2"])
    assert.equal(sent.status, 0, sent.stderr)
    const found = [...sent.stdout.split("\n"), ...sent.errors]
    assert.ok(found.some((line) => line.includes("and 2 messages")),
      found.join("\n"))
    assert.equal(remoteHas(world, "refs/tags/out2"), true)
  })

  it("refuses a branch whose tip's files hold the text", async () => {
    const world = await newWorld()
    const bad = commitWith(world, world.base,
      { "docs/bad.md": `A ${forbidden}.\n` }, "Bad\n")
    gitIn(world, world.clone, ["push", "--quiet", "--no-verify", "origin",
      `${bad}:refs/heads/main`])
    gitIn(world, world.clone, ["fetch", "--quiet", "origin"])
    const result = await push(world, ["origin", `${bad}:refs/heads/ci/bad`])
    assertRefused(result, [`denylisted text at ${bad}:docs/bad.md:1`])
    assert.equal(remoteHas(world, "refs/heads/ci/bad"), false)
  })
})

describe("pre-push, branches refused outright", () => {
  it("refuses a merge beyond origin/main", async () => {
    const world = await newWorld()
    const left = commitWith(world, world.base, { "docs/l.md": "L.\n" }, "L\n")
    const right = commitWith(world, world.base, { "docs/r.md": "R.\n" },
      "R\n")
    const merge = commitWith(world, [left, right], { "docs/r.md": "R.\n" },
      "Merge\n")
    const result = await runHook(world, "origin",
      [`refs/heads/ci/m ${merge} refs/heads/ci/m ${zero}`])
    assert.equal(result.status, 1)
    assert.deepEqual(result.errors,
      [`${merge} is a merge commit, and the history is linear`])
  })

  it("refuses a branch pushed from a shallow clone", async () => {
    const world = await newWorld()
    const commit = commitWith(world, world.base, { "README.md": "New.\n" },
      "Clean\n")
    writeFileSync(join(world.clone, ".git/shallow"), `${world.base}\n`)
    const result = await runHook(world, "origin",
      [`refs/heads/ci/s ${commit} refs/heads/ci/s ${zero}`])
    assert.equal(result.status, 1)
    assert.deepEqual(result.errors, ["the clone is shallow"])
  })

  it("refuses a tag on no commit", async () => {
    const world = await newWorld()
    const tree = gitIn(world, world.clone, ["rev-parse",
      `${world.base}^{tree}`])
    const result = await runHook(world, "origin",
      [`refs/tags/t3 ${tree} refs/tags/t3 ${zero}`])
    assert.equal(result.status, 1)
    assert.deepEqual(result.errors, [`${tree} is no commit`])
  })

  it("refuses a ref that is neither a branch nor a tag", async () => {
    const world = await newWorld()
    const result = await runHook(world, "origin",
      [`refs/heads/main ${world.base} refs/pull/1 ${zero}`])
    assert.equal(result.status, 1)
    assert.deepEqual(result.errors,
      ["the hook pushes only branches and tags, not refs/pull/1"])
  })
})
