// The entry the fonts gate's tests start from (scripts/fonts.test.mjs and
// scripts/fonts-descenders.test.mjs): a complete, consistent font "demo",
// each file as scripts/fonts.mjs reads it, and a scan of a copy of the
// repository's fonts with one change made.

import { cpSync, mkdtempSync, rmSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import * as fonts from "./fonts.mjs"

export const sha = (digit) => digit.repeat(64)

const pinned = (file) => `https://example.org/${"0".repeat(40)}/${file}`

export const source = {
  id: "demo",
  family: "Demo",
  license: "OFL-1.1",
  instance: { wght: 400 },
  font: { url: pinned("f.ttf"), sha256: sha("a") },
  licenseFile: { url: pinned("OFL.txt"), sha256: sha("b") },
}

export const metrics = {
  id: "demo",
  family: "Demo",
  unitsPerEm: 1000,
  ascender: 800,
  tallLetter: 700,
  descender: 200,
  advances: { 32: 200, 76: 584 },
  builtFrom: { font: sha("a"), licenseFile: sha("b"), instance: { wght: 400 } },
}

/** U+0020 to U+007E, U+00A0 to U+00FF, the dashes and the curly quotes. */
export const requiredSet = [
  ...Array.from({ length: 0x7F - 0x20 }, (_, index) => 0x20 + index),
  ...Array.from({ length: 0x100 - 0xA0 }, (_, index) => 0xA0 + index),
  0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D,
]

export const embed = {
  builtFrom: { font: sha("a"), instance: { wght: 400 } },
  codePoints: requiredSet,
  file: "embed.woff",
  sha256: sha("e"),
}

export const descenders = {
  builtFrom: { font: sha("a"), instance: { wght: 400 } },
  descenders: [{ codePoint: 32, depth: 1, left: 0, right: 0 },
    { codePoint: 76, depth: 14, left: -20, right: 600 }],
  id: "demo",
  unitsPerEm: 1000,
}

/** descenders.json's text, as the gate reads it. */
export const descendersText = (table) => JSON.stringify(table)

export const entry = (changes = {}) => ({
  name: "demo",
  source,
  metrics,
  licenseSha256: sha("b"),
  embed,
  embedSha256: sha("e"),
  descenders: descendersText(descenders),
  ...changes,
})

/** A copy of the repository's fonts with one change made, scanned. */
export const scanAfter = (change) => {
  const copy = mkdtempSync(join(tmpdir(), "fonts-"))
  cpSync("assets/fonts", copy, { recursive: true })
  change(join(copy, "eb-garamond"))
  const { findings } = fonts.scan(copy)
  rmSync(copy, { recursive: true, force: true })
  return findings
}
