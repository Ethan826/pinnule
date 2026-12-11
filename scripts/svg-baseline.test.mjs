// The SVG baseline check's tests (P2-T05 ruling 6, P2-T05b ruling 8): the
// working tree keeps every SVG the baseline lists, byte for byte; and on
// scratch copies under .build/ of a scratch manifest of real gallery
// entries, the check passes the clean copy, names the exact path of a
// file with one byte changed, and names the exact path of a listed file
// that was never written to the copy. Nothing here deletes a file: each
// probe writes a fresh directory of its own under .build/, which the
// supervising session clears between steps.
// The baseline is pinned at 159 files (refreshed for P3-T01, P3-T02b and
// P3-T02c), among them a gallery drawing, so an emptied or shrunken
// baseline fails here.

import assert from "node:assert/strict"
import { cpSync, mkdirSync, mkdtempSync, readFileSync,
  writeFileSync } from "node:fs"
import { dirname, join, relative, resolve } from "node:path"
import { describe, it } from "node:test"
import { baselineFiles, findingsIn } from "./svg-baseline.mjs"

const listedCount = 159
const namedMember = "docs/gallery/adjective.svg"

// How many of the baseline's gallery drawings a scratch manifest lists.
const scratchCount = 3

// Scratch copies stand under .build/, where the task puts scratch files
// (P2-T05 review round 2, F6), never in the OS temporary directory.
const scratchParent = join(".build", "svg-baseline")

/** Whether the path lies inside .build/. */
const underBuild = (path) => {
  const inside = relative(resolve(".build"), resolve(path))
  return inside !== "" && !inside.startsWith("..")
}

/**
 * A fresh scratch directory under .build/ with a manifest of the named
 * gallery drawing and the first other gallery drawings the baseline
 * lists, written there and read back; and the listed files copied into
 * it, all but those `left` names.
 */
const scratchOf = (left = []) => {
  const baseline = baselineFiles()
  const otherDrawing = (path) =>
    path.startsWith("docs/gallery/") && path !== namedMember
  const gallery = Object.keys(baseline)
    .filter(otherDrawing)
    .sort()
    .slice(0, scratchCount - 1)
  const listed = [namedMember, ...gallery]
  mkdirSync(scratchParent, { recursive: true })
  const root = mkdtempSync(join(scratchParent, "copy-"))
  const manifestPath = join(root, "manifest.json")
  const manifest = Object.fromEntries(
    listed.map((path) => [path, baseline[path]]))
  writeFileSync(manifestPath, JSON.stringify({ files: manifest }))
  for (const path of listed.filter((path) => !left.includes(path))) {
    mkdirSync(dirname(join(root, path)), { recursive: true })
    cpSync(path, join(root, path))
  }
  return { root, files: baselineFiles(manifestPath) }
}

/** The file with its first byte replaced by another. */
const changeOneByte = (path) => {
  const bytes = readFileSync(path)
  bytes[0] = bytes[0] === 0x3c ? 0x3e : 0x3c
  writeFileSync(path, bytes)
}

describe("SVG baseline", () => {
  it("lists 159 files, a gallery drawing among them", () => {
    const files = baselineFiles()
    assert.equal(Object.keys(files).length, listedCount)
    assert.ok(namedMember in files)
  })

  it("finds every listed SVG unchanged in the working tree", () => {
    assert.deepEqual(findingsIn(".", baselineFiles()), [])
  })

  it("passes a clean scratch copy of real gallery entries", () => {
    const { root, files } = scratchOf()
    assert.ok(underBuild(root), `${root} lies outside .build/`)
    assert.equal(Object.keys(files).length, scratchCount)
    assert.ok(namedMember in files)
    assert.deepEqual(findingsIn(root, files), [])
  })

  it("names exactly the path of one changed byte", () => {
    const { root, files } = scratchOf()
    assert.ok(underBuild(root), `${root} lies outside .build/`)
    changeOneByte(join(root, namedMember))
    assert.deepEqual(findingsIn(root, files), [`${namedMember} has changed`])
  })

  it("names exactly the path of a listed file never written", () => {
    const { root, files } = scratchOf([namedMember])
    assert.ok(underBuild(root), `${root} lies outside .build/`)
    assert.deepEqual(findingsIn(root, files), [`${namedMember} is missing`])
  })
})
