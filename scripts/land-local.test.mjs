// Tests for scripts/land.mjs (CI-2), part two: local main after the push.
// With no checkout holding local main, the ref itself moves. When local
// main moved after the check, or the checkout holding it cannot
// fast-forward, origin's main is at the commit, local main stays where it
// is, the script exits with failure and prints the one command that
// finishes the job without losing local work. Each asserts the exact
// hashes. origin's post-receive hook stands in for a move made during the
// push.

import assert from "node:assert/strict"
import { chmodSync, readFileSync, writeFileSync } from "node:fs"
import { join } from "node:path"
import { after, describe, it } from "node:test"
import {
  commitWith,
  createWorld,
  gitIn,
  mains,
  readyCommit,
  removeWorld,
  script,
} from "./landing-fixtures.mjs"

const worlds = []
after(() => worlds.forEach(removeWorld))

const newWorld = async () => {
  const world = await createWorld()
  worlds.push(world)
  return world
}

const failLine = "land: FAIL (local main did not follow)"

/** Makes origin move the clone's main to `hash` once it has received a
 * push. */
const moveLocalMainOnPush = (world, hash) => {
  const hook = join(world.remote, "hooks/post-receive")
  writeFileSync(hook, "#!/bin/sh\n" +
    "unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY " +
    "GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_QUARANTINE_PATH\n" +
    `exec git -C '${world.clone}' update-ref refs/heads/main ${hash}\n`)
  chmodSync(hook, 0o755)
}

const detach = (world) =>
  gitIn(world, world.clone, ["checkout", "--quiet", "--detach"])

const assertNotFollowed = (result, lines) => {
  assert.equal(result.status, 1)
  assert.deepEqual(result.errors.slice(-2), lines)
  assert.ok(result.stdout.split("\n").includes(failLine), result.stdout)
  assert.ok(!result.stdout.includes("land: PASS"), result.stdout)
}

describe("land, local main", () => {
  it("updates the ref when no checkout holds main", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    detach(world)
    const result = await script(world, "land.mjs", [commit])
    assert.equal(result.status, 0, result.stderr)
    assert.deepEqual(mains(world), { origin: commit, local: commit })
    assert.equal(gitIn(world, world.clone, ["rev-parse", "HEAD"]),
      world.base)
  })

  it("leaves a checked-out main that moved after the check", async () => {
    const world = await newWorld()
    const between = commitWith(world, world.base,
      { "docs/between.md": "Between.\n" }, "Between\n")
    const commit = await readyCommit(world, between)
    moveLocalMainOnPush(world, between)
    const result = await script(world, "land.mjs", [commit])
    assertNotFollowed(result, [
      `origin's main is ${commit}, but local main moved from ` +
        `${world.base} to ${between} after the check`,
      `to finish, run: git -C '${world.clone}' merge --ff-only ${commit}`,
    ])
    assert.deepEqual(mains(world), { origin: commit, local: between })
  })

  it("leaves a main no checkout holds that moved after the check",
    async () => {
      const world = await newWorld()
      const between = commitWith(world, world.base,
        { "docs/between.md": "Between.\n" }, "Between\n")
      const commit = await readyCommit(world, between)
      detach(world)
      moveLocalMainOnPush(world, between)
      const result = await script(world, "land.mjs", [commit])
      assertNotFollowed(result, [
        `origin's main is ${commit}, but local main moved from ` +
          `${world.base} to ${between} after the check`,
        `to finish, run: git update-ref refs/heads/main ${commit} ` +
          between,
      ])
      assert.deepEqual(mains(world), { origin: commit, local: between })
    })

  it("gives a rebase when main moved off the commit's line", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    const aside = commitWith(world, world.base,
      { "docs/aside.md": "Aside.\n" }, "Aside\n")
    detach(world)
    moveLocalMainOnPush(world, aside)
    const result = await script(world, "land.mjs", [commit])
    assertNotFollowed(result, [
      `origin's main is ${commit}, but local main moved from ` +
        `${world.base} to ${aside} after the check`,
      `to finish, run: git rebase ${commit} main`,
    ])
    assert.deepEqual(mains(world), { origin: commit, local: aside })
  })

  it("reports a local update that fails after the push, with the command",
    async () => {
      const world = await newWorld()
      const commit = await readyCommit(world)
      const readme = join(world.clone, "README.md")
      writeFileSync(readme, "Uncommitted work.\n")
      const result = await script(world, "land.mjs", [commit])
      assertNotFollowed(result, [
        `origin's main is ${commit}, but local main could not ` +
          `fast-forward in ${world.clone}`,
        `to finish, run: git -C '${world.clone}' merge --ff-only ${commit}`,
      ])
      assert.deepEqual(mains(world), { origin: commit, local: world.base })
      assert.equal(readFileSync(readme, "utf8"), "Uncommitted work.\n")
    })
})
