// Tests for check 2 of the landing (CI-2; scripts/landing-denylist.mjs),
// through scripts/land.mjs. The denylist reads git's objects, never the
// checkout: it finds denylisted text in a file no new commit changes, and
// in a middle commit's file or message where the tip and the checkout are
// clean. A local replacement of the commit does not hide its text. A list
// that is missing or has no entry, a path that is not valid UTF-8, and an
// object that cannot be read, are refusals. Each passes once its one defect
// is removed (the clean commit of scripts/land.test.mjs lands).

import assert from "node:assert/strict"
import { rmSync, writeFileSync } from "node:fs"
import { join } from "node:path"
import { after, describe, it } from "node:test"
import {
  commitWith,
  createWorld,
  forbidden,
  gitIn,
  mains,
  prepare,
  push,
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

const listPath = (world) => join(world.home, ".config/pinnule/denylist")

const assertRefused = async (world, commit, findings) => {
  const before = mains(world)
  const result = await script(world, "land.mjs", [commit])
  assert.equal(result.status, 1, result.stdout)
  assert.deepEqual(result.errors, findings)
  assert.deepEqual(mains(world), before)
}

/** A middle commit and a tip that undoes it, so the tip and the checkout
 * are clean. */
const undone = (world, middleFiles, middleMessage) => {
  const middle = commitWith(world, world.base, middleFiles, middleMessage)
  const tip = commitWith(world, middle, Object.fromEntries(
    Object.keys(middleFiles).map((path) => [path, null])), "Undo\n")
  return { middle, tip }
}

describe("land, the denylist over git's objects", () => {
  it("finds text in a file that no new commit changes", async () => {
    const world = await newWorld()
    const old = commitWith(world, world.base,
      { "docs/old.md": `An old ${forbidden}.\n` }, "Old\n")
    const sent = await push(world, ["--quiet", "--no-verify", "origin",
      `${old}:refs/heads/main`])
    assert.equal(sent.status, 0, sent.stderr)
    gitIn(world, world.clone, ["update-ref", "refs/heads/main", old])
    const commit = await readyCommit(world, old)
    await assertRefused(world, commit,
      [`denylisted text at ${commit}:docs/old.md:1`])
  })

  it("finds text in a middle commit's file", async () => {
    const world = await newWorld()
    const { middle, tip } = undone(world,
      { "docs/middle.md": `Line.\nA ${forbidden}.\n` }, "Middle\n")
    await prepare(world, tip)
    assert.equal(gitIn(world, world.clone, ["status", "--porcelain"]), "")
    await assertRefused(world, tip,
      [`denylisted text at ${middle}:docs/middle.md:2`])
  })

  it("finds text in a middle commit's message", async () => {
    const world = await newWorld()
    const { middle, tip } = undone(world,
      { "docs/middle.md": "Clean.\n" }, `Middle\n\nOn ${forbidden}.\n`)
    await prepare(world, tip)
    await assertRefused(world, tip,
      [`denylisted text at the message of ${middle}:3`])
  })

  it("refuses a missing list", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    rmSync(listPath(world))
    await assertRefused(world, commit,
      [`the denylist has no entries at ${listPath(world)}`])
  })

  it("refuses a list with no entry", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    writeFileSync(listPath(world), "\n   \n")
    await assertRefused(world, commit,
      [`the denylist has no entries at ${listPath(world)}`])
  })

  it("reads the objects themselves, not a local replacement", async () => {
    const world = await newWorld()
    const commit = await prepare(world, commitWith(world, world.base,
      { "docs/new.md": `A ${forbidden}.\n` }, "New\n"))
    const clean = commitWith(world, world.base,
      { "docs/new.md": "Clean.\n" }, "New\n")
    gitIn(world, world.clone, ["replace", commit, clean])
    await assertRefused(world, commit,
      [`denylisted text at ${commit}:docs/new.md:1`])
  })

  it("refuses a path that is not valid UTF-8", async () => {
    const world = await newWorld()
    const hash = (text) => gitIn(world, world.clone,
      ["hash-object", "-w", "--stdin"], text)
    const entry = (oid, byte) => Buffer.concat([
      Buffer.from(`100644 blob ${oid}\tdocs-`), Buffer.from([byte, 10])])
    // Both names would read as "docs-�"; the first holds the text.
    const tree = gitIn(world, world.clone, ["mktree"], Buffer.concat([
      Buffer.from(`${gitIn(world, world.clone, ["ls-tree", world.base])}\n`),
      entry(hash(`A ${forbidden}.\n`), 0xfe), entry(hash("Clean.\n"), 0xff)]))
    const commit = await prepare(world, gitIn(world, world.clone,
      ["commit-tree", tree, "-p", world.base, "-m", "Bytes"]))
    await assertRefused(world, commit,
      [`${commit} has a path that is not valid UTF-8`])
  })

  it("refuses an object it cannot read", async () => {
    const world = await newWorld()
    const missing = "0123456789abcdef0123456789abcdef01234567"
    const baseTree = gitIn(world, world.clone, ["ls-tree", world.base])
    const tree = gitIn(world, world.clone, ["mktree", "--missing"],
      `${baseTree}\n100644 blob ${missing}\tghost.md\n`)
    const commit = await prepare(world, gitIn(world, world.clone,
      ["commit-tree", tree, "-p", world.base, "-m", "Ghost"]))
    await assertRefused(world, commit,
      [`${commit}:ghost.md could not be read`])
  })
})
