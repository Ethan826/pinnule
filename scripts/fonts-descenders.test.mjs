// Tests for the fonts gate's check of descenders.json (P2-T04d ruling 9,
// scripts/fonts-descenders.mjs, run by scripts/fonts.mjs): each rule has a
// must-fail case, on an entry built by hand and, where a file on disk can
// show it, on a copy of the repository's fonts with one change made.

import assert from "node:assert/strict"
import { readFileSync, rmSync, writeFileSync } from "node:fs"
import { join } from "node:path"
import { describe, it } from "node:test"
import { descenders, descendersText, entry, metrics, scanAfter, sha }
  from "./fonts-fixtures.mjs"
import * as fonts from "./fonts.mjs"

/** The findings for descenders.json with the records given. */
const withRecords = (records) => fonts.findingsIn(entry({
  descenders: descendersText({ ...descenders, descenders: records }) }))

describe("fonts gate, descenders.json", () => {
  it("passes the repository's descenders, which hold j, p and Q", () => {
    const table = JSON.parse(
      readFileSync("assets/fonts/eb-garamond/descenders.json", "utf8"))
    const named = table.descenders.map((record) => record.codePoint)
    assert.ok(named.includes(0x6A) && named.includes(0x70) &&
      named.includes(0x51))
    assert.deepEqual(fonts.scan("assets/fonts").findings, [])
  })

  it("reports a missing or malformed descenders.json", () => {
    assert.deepEqual(fonts.findingsIn(entry({ descenders: undefined })),
      ["demo: descenders.json is missing"])
    assert.deepEqual(fonts.findingsIn(entry({ descenders: "{\"id\": " })),
      ["demo: descenders.json is not JSON"])
    assert.deepEqual(fonts.findingsIn(entry({ descenders: "[]" })),
      ["demo: descenders.json has no array of descenders"])
    const removed = (directory) => rmSync(join(directory, "descenders.json"))
    assert.deepEqual(scanAfter(removed),
      ["eb-garamond: descenders.json is missing"])
    const truncated = (directory) => {
      const path = join(directory, "descenders.json")
      writeFileSync(path, readFileSync(path, "utf8").slice(0, 100))
    }
    assert.deepEqual(scanAfter(truncated),
      ["eb-garamond: descenders.json is not JSON"])
  })

  it("reports a descender record repeated or out of order", () => {
    const [space, letter] = descenders.descenders
    assert.deepEqual(withRecords([space, letter, letter]),
      ["demo: descenders.json record 2 does not follow code point 76"])
    assert.deepEqual(withRecords([letter, space]),
      ["demo: descenders.json record 1 does not follow code point 76"])
  })

  it("reports a descender value out of range", () => {
    const letter = descenders.descenders[1]
    assert.deepEqual(withRecords([{ ...letter, right: 2 ** 53 }]),
      ["demo: descenders.json record 0 has a right that is not a safe " +
        "integer"])
    assert.deepEqual(withRecords([{ ...letter, depth: 0 }]),
      ["demo: descenders.json record 0 has a depth below 1"])
    assert.deepEqual(withRecords([{ ...letter, left: 601 }]),
      ["demo: descenders.json record 0 has its left past its right"])
    assert.deepEqual(withRecords([{ ...letter, codePoint: 0xD800 }]),
      ["demo: descenders.json record 0 has a code point that is no " +
        "Unicode scalar value"])
    assert.deepEqual(withRecords([{ ...letter, codePoint: 77 }]),
      ["demo: descenders.json record 0 has code point 77, which has no " +
        "advance"])
    const { depth, ...partial } = letter
    assert.deepEqual(withRecords([partial]),
      ["demo: descenders.json record 0 has a depth that is not a safe " +
        "integer"])
  })

  it("reports a field the runtime decoder refuses, wherever it stands",
    () => {
      const letter = descenders.descenders[1]
      assert.deepEqual(withRecords([{ ...letter, name: "j" }]),
        ["demo: descenders.json record 0 has a field other than " +
          "codePoint, depth, left and right: name"])
      assert.deepEqual(fonts.findingsIn(entry({ descenders: descendersText(
        { ...descenders, extra: 1 }) })),
      ["demo: descenders.json has a field other than builtFrom, " +
        "descenders, id and unitsPerEm: extra"])
      assert.deepEqual(fonts.findingsIn(entry({ descenders: descendersText(
        { ...descenders, builtFrom: { ...descenders.builtFrom, extra: 1 } })
      })),
      ["demo: descenders.json builtFrom has a field other than font and " +
        "instance: extra"])
      const named = (directory) => {
        const path = join(directory, "descenders.json")
        const table = JSON.parse(readFileSync(path, "utf8"))
        const [first, ...rest] = table.descenders
        writeFileSync(path, JSON.stringify({ ...table,
          descenders: [{ ...first, name: "first" }, ...rest] }))
      }
      assert.deepEqual(scanAfter(named),
        ["eb-garamond: descenders.json record 0 has a field other than " +
          "codePoint, depth, left and right: name"])
    })

  it("reports advances that are no object, keeping its other findings",
    () => {
      const malformed = { ...metrics, advances: "123" }
      const findings = fonts.findingsIn(entry({
        metrics: malformed,
        descenders: descendersText({ ...descenders, id: "other" }),
      }))
      assert.ok(findings.includes(
        "demo: descenders.json code points cannot be checked: " +
        "metrics.json advances is not an object"))
      assert.ok(findings.includes("demo: descenders.json id is other"))
    })

  it("reports descenders that do not match the metrics and source", () => {
    const mismatched = { ...descenders, id: "other", unitsPerEm: 2048,
      builtFrom: { font: sha("c"), instance: { wght: 700 } } }
    assert.deepEqual(
      fonts.findingsIn(entry({ descenders: descendersText(mismatched) })),
      ["demo: descenders.json id is other",
        "demo: descenders.json unitsPerEm is not metrics.json's",
        "demo: descenders.json was built from another font file",
        "demo: descenders.json was built from another instance"])
    const otherFont = (directory) => {
      const path = join(directory, "descenders.json")
      const table = JSON.parse(readFileSync(path, "utf8"))
      writeFileSync(path, JSON.stringify({ ...table,
        builtFrom: { ...table.builtFrom, font: sha("c") } }))
    }
    assert.deepEqual(scanAfter(otherFont),
      ["eb-garamond: descenders.json was built from another font file"])
  })
})
