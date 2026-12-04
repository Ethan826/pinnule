// Tests for `npm run format` (P2-T04f ruling 1): scripts/format.mjs
// formats in place exactly the directories the check's purs-tidy step
// checks, with the project's .tidyrc.json. In a scratch copy of the
// project, with a misformatted module in each of those directories and
// one elsewhere, `npm run format` itself runs (round 1, F2), so its every
// step is covered: afterwards each of the four passes `purs-tidy check`,
// no file outside the four directories is written at all, and no file in
// them but the probes changes its bytes. (purs-tidy rewrites each file it
// formats, so the sources already formatted are written with the same
// bytes; they are the script's own.)
//
// Blind spot: a write outside the copy (scripts/scratch.mjs).

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { dirname, join } from "node:path"
import { describe, it } from "node:test"
import { formattedRoots } from "./format.mjs"
import { changedContent, changedPaths, projectCopy, snapshot }
  from "./scratch.mjs"

/** The roots the check's `purs-tidy check` step names. */
const checkedRoots = () => {
  const { check } = JSON.parse(readFileSync("package.json", "utf8")).scripts
  const step = check.split("&&").map((part) => part.trim())
    .find((part) => part.startsWith("purs-tidy check "))
  return step.split(" ").slice(2)
}

/** A module purs-tidy rewrites: no space around `::` or `=`. */
const misformatted = "module Probe where\nvalue::Int\nvalue=1\n"

const probeIn = (root) => `${root}/FormatProbe.purs`

/** Outside every formatted root. */
const stray = "elsewhere/FormatProbe.purs"

/** Whether `purs-tidy check` passes the file under the scratch root. */
const tidy = (root, path) =>
  spawnSync("purs-tidy", ["check", path], { cwd: root }).status === 0

/** A scratch copy of the project with one misformatted module in each
 * formatted root and in `elsewhere`. */
const scratch = () => {
  const root = projectCopy()
  for (const path of [...formattedRoots.map(probeIn), stray]) {
    mkdirSync(dirname(join(root, path)), { recursive: true })
    writeFileSync(join(root, path), misformatted)
  }
  return root
}

describe("npm run format", () => {
  it("formats exactly the directories the check formats", () => {
    assert.deepEqual(formattedRoots, checkedRoots())
    assert.ok(formattedRoots.includes("tools/style/src"), formattedRoots)
  })

  it("fixes a misformatted file in each formatted directory only", () => {
    const root = scratch()
    try {
      const probes = formattedRoots.map(probeIn)
      assert.deepEqual([...probes, stray].filter((path) => tidy(root, path)),
        [])
      const before = snapshot(root)
      const result = spawnSync("npm", ["run", "format"],
        { cwd: root, encoding: "utf8" })
      assert.equal(result.status, 0, result.stderr)
      const after = snapshot(root)
      assert.deepEqual(changedPaths(before, after).filter((path) =>
        !formattedRoots.some((formatted) =>
          path.startsWith(`${formatted}/`))), [])
      assert.deepEqual(changedContent(before, after), [...probes].sort())
      for (const path of probes) {
        assert.ok(tidy(root, path), path)
        assert.match(readFileSync(join(root, path), "utf8"), /value ∷ Int/,
          `${path} is not formatted with .tidyrc.json`)
      }
    } finally {
      rmSync(root, { recursive: true, force: true })
    }
  })
})
