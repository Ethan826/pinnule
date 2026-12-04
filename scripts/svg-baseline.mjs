// The SVG baseline check (P2-T05 ruling 6): every SVG the tranche's base
// committed keeps its exact bytes. test/fixtures/p2-t05-svg-baseline.json
// records the SHA-256 of each listed path; `findingsIn` names each listed
// path that is missing under the root given and each whose bytes hash to
// anything else. scripts/svg-baseline.test.mjs runs it on the working tree
// after `npm run gallery`, and on a scratch copy with one byte changed and
// one listed path removed, which it must name.
//
// Blind spots: it checks only the paths the baseline lists, so a new SVG
// is not checked here (the gallery test and Test.Corpus check those); and
// it trusts that the working tree was redrawn by `npm run gallery` before
// it, which it cannot see.
//
//   node scripts/svg-baseline.mjs

import { createHash } from "node:crypto"
import { existsSync, readFileSync } from "node:fs"
import { join } from "node:path"

export const baselinePath = "test/fixtures/p2-t05-svg-baseline.json"

/** The baseline: each listed path with its SHA-256. */
export const baselineFiles = (path = baselinePath) =>
  JSON.parse(readFileSync(path, "utf8")).files

const sha256 = (path) =>
  createHash("sha256").update(readFileSync(path)).digest("hex")

/** Each listed path missing under root, or whose bytes differ. */
export const findingsIn = (root, files) => Object.entries(files)
  .flatMap(([path, hash]) => {
    const full = join(root, path)
    if (!existsSync(full)) return [`${path} is missing`]
    return sha256(full) === hash ? [] : [`${path} has changed`]
  })

if (import.meta.main) {
  const findings = findingsIn(".", baselineFiles())
  for (const finding of findings) console.error(finding)
  console.log(`svg-baseline: ${findings.length === 0 ? "PASS" : "FAIL"} ` +
    `(${Object.keys(baselineFiles()).length} files)`)
  if (findings.length > 0) process.exitCode = 1
}
