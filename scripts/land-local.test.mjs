// Tests for scripts/land.mjs (CI-2), part two: local main after the push.
// With no checkout holding local main, the ref itself moves. When local
// main moved after the check, or the checkout holding it cannot
// fast-forward, origin's main is at the commit, local main stays where it
// is, the script exits with failure and prints the one command that
// finishes the job without losing local work. Each asserts the exact
// hashes, then runs the printed command and asserts where both mains and
// the local work end: both mains at the commit, unless local main had
// diverged, when it is rebased onto the commit and keeps its work (R10).
// With no checkout holding it, the rebase checks out main where it is run,
// even from another branch with uncommitted work, which it puts back.
// origin's post-receive hook stands in for a move made during the push.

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
  runIn,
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
const finishing = "to finish, run: "
const aheadLine = "local main holds commits that origin's main does not; " +
  "the rebase keeps them, and main will then stand ahead of GitHub's"
const switchLine = "no checkout holds main, so the rebase checks out main " +
  "in the checkout where it is run, setting aside and putting back " +
  "uncommitted work, and leaves main checked out there"

/** Makes origin move the clone's main to `hash` once it has received a
 * push: in the checkout that holds it, with its files, or the ref alone. */
const moveLocalMainOnPush = (world, hash, { checkedOut }) => {
  const hook = join(world.remote, "hooks/post-receive")
  const move = checkedOut ? `reset --quiet --hard ${hash}`
    : `update-ref refs/heads/main ${hash}`
  writeFileSync(hook, "#!/bin/sh\n" +
    "unset GIT_DIR GIT_WORK_TREE GIT_INDEX_FILE GIT_OBJECT_DIRECTORY " +
    "GIT_ALTERNATE_OBJECT_DIRECTORIES GIT_QUARANTINE_PATH\n" +
    `exec git -C '${world.clone}' ${move}\n`)
  chmodSync(hook, 0o755)
}

const detach = (world) =>
  gitIn(world, world.clone, ["checkout", "--quiet", "--detach"])

const assertNotFollowed = (result, lines) => {
  assert.equal(result.status, 1)
  assert.deepEqual(result.errors.slice(-lines.length), lines)
  assert.ok(result.stdout.split("\n").includes(failLine), result.stdout)
  assert.ok(!result.stdout.includes("land: PASS"), result.stdout)
}

/** Runs the command the script printed, as the owner would. */
const finish = (world, result) => {
  const line = result.errors.find((each) => each.startsWith(finishing))
  return runIn(world, "sh", ["-c", line.slice(finishing.length)])
}

const show = (world, name) => gitIn(world, world.clone, ["show", name])

/** A commit between the base and a ready commit on it. */
const betweenAndReady = async (world) => {
  const between = commitWith(world, world.base,
    { "docs/between.md": "Between.\n" }, "Between\n")
  return { between, commit: await readyCommit(world, between) }
}

const aside = (world) => commitWith(world, world.base,
  { "docs/aside.md": "Aside.\n" }, "Aside\n")

/** Local main rebased onto the commit, holding the aside commit's work. */
const assertRebased = (world, commit) => {
  assert.equal(mains(world).origin, commit)
  assert.equal(gitIn(world, world.clone, ["rev-parse", "main^"]), commit)
  assert.equal(show(world, "main:docs/aside.md"), "Aside.")
  assert.equal(show(world, "main:README.md"), "A change.")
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
    const { between, commit } = await betweenAndReady(world)
    moveLocalMainOnPush(world, between, { checkedOut: true })
    const result = await script(world, "land.mjs", [commit])
    assertNotFollowed(result, [
      `origin's main is ${commit}, but local main moved from ` +
        `${world.base} to ${between} after the check`,
      `${finishing}git -C '${world.clone}' merge --ff-only --autostash ` +
        commit,
    ])
    assert.deepEqual(mains(world), { origin: commit, local: between })
    assert.equal((await finish(world, result)).status, 0)
    assert.deepEqual(mains(world), { origin: commit, local: commit })
    assert.equal(readFileSync(join(world.clone, "docs/between.md"), "utf8"),
      "Between.\n")
  })

  it("leaves a main no checkout holds that moved after the check",
    async () => {
      const world = await newWorld()
      const { between, commit } = await betweenAndReady(world)
      detach(world)
      moveLocalMainOnPush(world, between, { checkedOut: false })
      const result = await script(world, "land.mjs", [commit])
      assertNotFollowed(result, [
        `origin's main is ${commit}, but local main moved from ` +
          `${world.base} to ${between} after the check`,
        `${finishing}git update-ref refs/heads/main ${commit} ${between}`,
      ])
      assert.deepEqual(mains(world), { origin: commit, local: between })
      assert.equal((await finish(world, result)).status, 0)
      assert.deepEqual(mains(world), { origin: commit, local: commit })
    })

  it("rebases a main no checkout holds that diverged", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    const moved = aside(world)
    detach(world)
    moveLocalMainOnPush(world, moved, { checkedOut: false })
    const result = await script(world, "land.mjs", [commit])
    assertNotFollowed(result, [
      `origin's main is ${commit}, but local main moved from ` +
        `${world.base} to ${moved} after the check`,
      aheadLine,
      switchLine,
      `${finishing}git rebase --autostash ${commit} main`,
    ])
    assert.deepEqual(mains(world), { origin: commit, local: moved })
    assert.equal((await finish(world, result)).status, 0)
    assertRebased(world, commit)
    assert.equal(gitIn(world, world.clone, ["symbolic-ref", "HEAD"]),
      "refs/heads/main")
  })

  it("rebases a diverged main from a checkout on another branch with work",
    async () => {
      const world = await newWorld()
      const commit = await readyCommit(world)
      const moved = aside(world)
      gitIn(world, world.clone, ["checkout", "--quiet", "-b", "other"])
      const lessons = join(world.clone, "docs/lessons.md")
      writeFileSync(lessons, "Uncommitted work.\n")
      moveLocalMainOnPush(world, moved, { checkedOut: false })
      const result = await script(world, "land.mjs", [commit])
      assertNotFollowed(result, [
        `origin's main is ${commit}, but local main moved from ` +
          `${world.base} to ${moved} after the check`,
        aheadLine,
        switchLine,
        `${finishing}git rebase --autostash ${commit} main`,
      ])
      assert.deepEqual(mains(world), { origin: commit, local: moved })
      assert.equal(readFileSync(lessons, "utf8"), "Uncommitted work.\n")
      assert.equal((await finish(world, result)).status, 0)
      assertRebased(world, commit)
      assert.equal(gitIn(world, world.clone, ["symbolic-ref", "HEAD"]),
        "refs/heads/main")
      assert.equal(gitIn(world, world.clone, ["rev-parse", "other"]),
        world.base)
      assert.equal(readFileSync(lessons, "utf8"), "Uncommitted work.\n")
      assert.equal(gitIn(world, world.clone, ["stash", "list"]), "")
    })

  it("rebases a checked-out main that diverged", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    const moved = aside(world)
    moveLocalMainOnPush(world, moved, { checkedOut: true })
    const result = await script(world, "land.mjs", [commit])
    assertNotFollowed(result, [
      `origin's main is ${commit}, but local main moved from ` +
        `${world.base} to ${moved} after the check`,
      aheadLine,
      `${finishing}git -C '${world.clone}' rebase --autostash ${commit}`,
    ])
    assert.deepEqual(mains(world), { origin: commit, local: moved })
    assert.equal((await finish(world, result)).status, 0)
    assertRebased(world, commit)
    assert.equal(gitIn(world, world.clone, ["symbolic-ref", "HEAD"]),
      "refs/heads/main")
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
        `${finishing}git -C '${world.clone}' merge --ff-only --autostash ` +
          commit,
      ])
      assert.deepEqual(mains(world), { origin: commit, local: world.base })
      assert.equal(readFileSync(readme, "utf8"), "Uncommitted work.\n")
      await finish(world, result)
      assert.deepEqual(mains(world), { origin: commit, local: commit })
      // The work clashes with the commit, so git keeps it in the stash.
      assert.equal(show(world, "stash@{0}:README.md"), "Uncommitted work.")
    })
})
