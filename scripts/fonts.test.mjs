// Tests for scripts/fonts.mjs: each rule has a must-fail case, and the
// real entries pass.

import assert from "node:assert/strict"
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

const entry = (changes = {}) => ({
  name: "demo",
  source,
  metrics,
  licenseSha256: sha("b"),
  ...changes,
})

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
})
