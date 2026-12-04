// The SVG baseline check's tests (P2-T05 ruling 6): the working tree
// keeps every SVG the baseline lists, byte for byte; and on a scratch copy
// of the listed files, under .build/, the check names a file with one
// byte changed and a listed file that is missing, each alone, and passes
// the unchanged copy.
// The baseline is pinned at 129 files (refreshed for P2-T05b), among
// them a gallery drawing, so an emptied or shrunken baseline fails here.

import assert from "node:assert/strict"
import { cpSync, mkdirSync, mkdtempSync, readFileSync, rmSync,
  writeFileSync } from "node:fs"
import { dirname, join, relative, resolve } from "node:path"
import { describe, it } from "node:test"
import { baselineFiles, findingsIn } from "./svg-baseline.mjs"

const listedCount = 129
const namedMember = "docs/gallery/adjective.svg"

// Scratch copies stand under .build/, where the task puts scratch files
// (P2-T05 review round 2, F6), never in the OS temporary directory.
const scratchParent = join(".build", "svg-baseline")

/** Copies every listed file under the root. */
const copyListed = (files, root) => {
  for (const path of Object.keys(files)) {
    mkdirSync(dirname(join(root, path)), { recursive: true })
    cpSync(path, join(root, path))
  }
}

/**
 * A scratch directory under .build/ holding a copy of every listed file;
 * a copy that fails part way is removed before the failure is raised.
 */
const scratchCopy = (files) => {
  mkdirSync(scratchParent, { recursive: true })
  const root = mkdtempSync(join(scratchParent, "copy-"))
  try {
    copyListed(files, root)
  } catch (failure) {
    rmSync(root, { recursive: true, force: true })
    throw failure
  }
  return root
}

/** Whether the path lies inside .build/. */
const underBuild = (path) => {
  const inside = relative(resolve(".build"), resolve(path))
  return inside !== "" && !inside.startsWith("..")
}

/** The file with its first byte replaced by another. */
const changeOneByte = (path) => {
  const bytes = readFileSync(path)
  bytes[0] = bytes[0] === 0x3c ? 0x3e : 0x3c
  writeFileSync(path, bytes)
}

describe("SVG baseline", () => {
  it("lists 129 files, a gallery drawing among them", () => {
    const files = baselineFiles()
    assert.equal(Object.keys(files).length, listedCount)
    assert.ok(namedMember in files)
  })

  it("finds every listed SVG unchanged in the working tree", () => {
    assert.deepEqual(findingsIn(".", baselineFiles()), [])
  })

  it("passes an unchanged copy, and names one changed byte", () => {
    const files = baselineFiles()
    const root = scratchCopy(files)
    try {
      assert.ok(underBuild(root), `${root} lies outside .build/`)
      assert.deepEqual(findingsIn(root, files), [])
      changeOneByte(join(root, namedMember))
      assert.deepEqual(findingsIn(root, files),
        [`${namedMember} has changed`])
    } finally {
      rmSync(root, { recursive: true, force: true })
    }
  })

  it("names a listed path that is missing", () => {
    const files = baselineFiles()
    const root = scratchCopy(files)
    try {
      rmSync(join(root, namedMember))
      assert.deepEqual(findingsIn(root, files),
        [`${namedMember} is missing`])
    } finally {
      rmSync(root, { recursive: true, force: true })
    }
  })
})
