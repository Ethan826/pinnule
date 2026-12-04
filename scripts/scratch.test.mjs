// Tests for scripts/scratch.mjs, the scratch copy and snapshot the format
// and gallery scripts' tests use (P2-T04f ruling 3): a changed, an added
// and a removed file are each named, at any depth, and so is one
// rewritten with the same bytes (round 1, F4); an untouched tree names
// none; a skipped top-level directory is left out; and a copy holds what
// git would commit, with the build's products only when built.

import assert from "node:assert/strict"
import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync,
  writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { describe, it } from "node:test"
import { buildDirectories, changedContent, changedPaths, projectCopy,
  snapshot } from "./scratch.mjs"

/** A scratch tree with three files, one of them two levels down. */
const tree = () => {
  const root = mkdtempSync(join(tmpdir(), "scratch-"))
  mkdirSync(join(root, "a/b"), { recursive: true })
  for (const path of ["kept.txt", "changed.txt", "a/b/removed.txt"]) {
    writeFileSync(join(root, path), path)
  }
  return root
}

describe("scratch snapshots", () => {
  it("name no file in an untouched tree", () => {
    const root = tree()
    try {
      assert.deepEqual(changedPaths(snapshot(root), snapshot(root)), [])
      assert.equal(snapshot(root).size, 3)
    } finally {
      rmSync(root, { recursive: true })
    }
  })

  it("name a changed, an added and a removed file, sorted", () => {
    const root = tree()
    try {
      const before = snapshot(root)
      writeFileSync(join(root, "changed.txt"), "other")
      writeFileSync(join(root, "a/added.txt"), "new")
      rmSync(join(root, "a/b/removed.txt"))
      assert.deepEqual(changedPaths(before, snapshot(root)),
        ["a/added.txt", "a/b/removed.txt", "changed.txt"])
    } finally {
      rmSync(root, { recursive: true })
    }
  })

  it("name a file rewritten with the same bytes (round 1, F4)", () => {
    const root = tree()
    try {
      const before = snapshot(root)
      writeFileSync(join(root, "a/b/removed.txt"),
        readFileSync(join(root, "a/b/removed.txt")))
      const after = snapshot(root)
      assert.deepEqual(changedPaths(before, after), ["a/b/removed.txt"])
      assert.deepEqual(changedContent(before, after), [])
      writeFileSync(join(root, "kept.txt"), "other")
      assert.deepEqual(changedContent(before, snapshot(root)), ["kept.txt"])
    } finally {
      rmSync(root, { recursive: true })
    }
  })

  it("leave out only the top-level directories skipped", () => {
    const root = tree()
    try {
      assert.deepEqual([...snapshot(root, ["a"]).keys()].sort(),
        ["changed.txt", "kept.txt"])
      assert.equal(snapshot(root, ["b"]).size, 3)
    } finally {
      rmSync(root, { recursive: true })
    }
  })
})

describe("scratch copies of the project", () => {
  it("hold what git would commit, and build products only if built", () => {
    const [plain, built] = [projectCopy(), projectCopy({ built: true })]
    try {
      for (const root of [plain, built]) {
        for (const path of ["package.json", "scripts/scratch.mjs",
          "docs/gallery/adverb.json"]) {
          assert.ok(readFileSync(join(root, path)).equals(
            readFileSync(path)), path)
        }
      }
      assert.deepEqual(buildDirectories.filter((path) =>
        existsSync(join(plain, path))), [])
      assert.deepEqual(["output/Test.Main/index.js", ".build/home",
        ".spago"].filter((path) => !existsSync(join(built, path))), [])
      assert.ok(!existsSync(join(built, ".build/gallery")))
    } finally {
      rmSync(plain, { recursive: true, force: true })
      rmSync(built, { recursive: true, force: true })
    }
  })
})
