// Tests for scripts/fonts.mjs: each rule has a must-fail case, and the
// real entries pass.

import assert from "node:assert/strict"
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync }
  from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { describe, it } from "node:test"
import * as fonts from "./fonts.mjs"

const sha = (digit) => digit.repeat(64)

const pinned = (file) => `https://example.org/${"0".repeat(40)}/${file}`

const source = {
  id: "demo",
  family: "Demo",
  license: "OFL-1.1",
  instance: { wght: 400 },
  font: { url: pinned("f.ttf"), sha256: sha("a") },
  licenseFile: { url: pinned("OFL.txt"), sha256: sha("b") },
}

const metrics = {
  id: "demo",
  family: "Demo",
  unitsPerEm: 1000,
  ascender: 800,
  descender: 200,
  advances: { 32: 200, 76: 584 },
  builtFrom: { font: sha("a"), licenseFile: sha("b"), instance: { wght: 400 } },
}

/** U+0020 to U+007E, U+00A0 to U+00FF, the dashes and the curly quotes. */
const requiredSet = [
  ...Array.from({ length: 0x7F - 0x20 }, (_, index) => 0x20 + index),
  ...Array.from({ length: 0x100 - 0xA0 }, (_, index) => 0xA0 + index),
  0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D,
]

const embed = {
  builtFrom: { font: sha("a"), instance: { wght: 400 } },
  codePoints: requiredSet,
  file: "embed.woff",
  sha256: sha("e"),
}

const entry = (changes = {}) => ({
  name: "demo",
  source,
  metrics,
  licenseSha256: sha("b"),
  embed,
  embedSha256: sha("e"),
  ...changes,
})

/** A copy of the repository's fonts with one change made, scanned. */
const scanAfter = (change) => {
  const copy = mkdtempSync(join(tmpdir(), "fonts-"))
  cpSync("assets/fonts", copy, { recursive: true })
  change(join(copy, "eb-garamond"))
  const { findings } = fonts.scan(copy)
  rmSync(copy, { recursive: true, force: true })
  return findings
}

describe("fonts gate", () => {
  it("passes a complete, consistent entry", () => {
    assert.deepEqual(fonts.findingsIn(entry()), [])
  })

  it("reports a source.json missing a field", () => {
    const { family, ...partial } = source
    assert.deepEqual(fonts.findingsIn(entry({ source: partial })),
      ["demo: source.json lacks family"])
  })

  it("reports a source URL not pinned to a commit", () => {
    const unpinned = { ...source, font: { ...source.font,
      url: "https://raw.githubusercontent.com/google/fonts/main/f.ttf" } }
    assert.deepEqual(fonts.findingsIn(entry({ source: unpinned })),
      ["demo: font.url is not pinned to a 40-hex commit"])
  })

  it("reports an id that differs from the directory name", () => {
    assert.deepEqual(fonts.findingsIn(entry({ name: "other" })),
      ["other: source.json id is demo",
        "other: metrics.json id is demo"])
  })

  it("reports metrics built from other bytes", () => {
    const stale = { ...metrics, builtFrom: { ...metrics.builtFrom,
      font: sha("c") } }
    assert.deepEqual(fonts.findingsIn(entry({ metrics: stale })),
      ["demo: metrics.json was built from another font file"])
  })

  it("reports missing metrics and a missing license", () => {
    assert.deepEqual(
      fonts.findingsIn(entry({ metrics: undefined, licenseSha256: undefined })),
      ["demo: metrics.json is missing", "demo: LICENSE.txt is missing"])
  })

  it("reports a license file that differs from the pinned one", () => {
    assert.deepEqual(fonts.findingsIn(entry({ licenseSha256: sha("d") })),
      ["demo: LICENSE.txt does not match licenseFile.sha256"])
  })

  it("reports malformed metrics", () => {
    const bad = { ...metrics, unitsPerEm: 0, advances: { 76: -1 } }
    assert.deepEqual(fonts.findingsIn(entry({ metrics: bad })),
      ["demo: metrics.json unitsPerEm is not a positive integer",
        "demo: metrics.json advance for 76 is not a non-negative integer"])
  })

  it("passes the repository's font entries, and there is at least one", () => {
    const { entries, findings } = fonts.scan("assets/fonts")
    assert.ok(entries >= 1)
    assert.deepEqual(findings, [])
  })

  it("requires 197 code points, U+0020 first and U+201D last", () => {
    assert.equal(requiredSet.length, 197)
    assert.deepEqual(fonts.embeddedCodePoints, requiredSet)
  })

  it("reports a changed embed.woff, on disk and as a hash", () => {
    assert.deepEqual(fonts.findingsIn(entry({ embedSha256: sha("f") })),
      ["demo: embed.woff does not match embed.json sha256"])
    const changed = (directory) => {
      const path = join(directory, "embed.woff")
      const bytes = readFileSync(path)
      bytes[bytes.length - 1] ^= 1
      writeFileSync(path, bytes)
    }
    assert.deepEqual(scanAfter(changed),
      ["eb-garamond: embed.woff does not match embed.json sha256"])
  })

  it("reports a missing embed.woff or embed.json", () => {
    assert.deepEqual(fonts.findingsIn(entry({ embedSha256: undefined })),
      ["demo: embed.woff is missing"])
    assert.deepEqual(fonts.findingsIn(entry({ embed: undefined })),
      ["demo: embed.json is missing"])
    const removed = (file) => (directory) => rmSync(join(directory, file))
    assert.deepEqual(scanAfter(removed("embed.woff")),
      ["eb-garamond: embed.woff is missing"])
    assert.deepEqual(scanAfter(removed("embed.json")),
      ["eb-garamond: embed.json is missing"])
  })

  it("reports a recorded set that is not exactly the required one", () => {
    const withSet = (codePoints) =>
      fonts.findingsIn(entry({ embed: { ...embed, codePoints } }))
    assert.deepEqual(withSet(requiredSet.filter((code) => code !== 0xE9)),
      ["demo: embed.json lacks U+00E9"])
    assert.deepEqual(withSet([...requiredSet, 0x100]),
      ["demo: embed.json has U+0100 beyond the required set"])
    assert.deepEqual(withSet([...requiredSet].reverse()),
      ["demo: embed.json's code points are not in ascending order, once each"])
    assert.deepEqual(withSet([0x20, ...requiredSet]),
      ["demo: embed.json's code points are not in ascending order, once each"])
    const editSet = (directory) => {
      const path = join(directory, "embed.json")
      const recorded = JSON.parse(readFileSync(path, "utf8"))
      writeFileSync(path, JSON.stringify({ ...recorded,
        codePoints: [...recorded.codePoints, 0x2026] }))
    }
    assert.deepEqual(scanAfter(editSet),
      ["eb-garamond: embed.json has U+2026 beyond the required set"])
  })

  it("reports an embed.json from other bytes or naming another file", () => {
    const stale = { ...embed, builtFrom: { font: sha("c"),
      instance: { wght: 700 } }, file: "other.woff" }
    assert.deepEqual(fonts.findingsIn(entry({ embed: stale })), [
      "demo: embed.json was built from another font file",
      "demo: embed.json was built from another instance",
      "demo: embed.json names other.woff, not embed.woff",
    ])
  })
})
