// The spelling gate's own tests (skill gate-integrity): its must-fail
// cases, a near miss it must pass, and a scan minimum. British forms are
// taken from the list, never written here, so this file passes the gate.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import * as spelling from "./spelling.mjs"

const entries = spelling.listedEntries()
const first = entries[0]
const capitalized = (word) => word[0].toUpperCase() + word.slice(1)

describe("spelling gate", () => {
  it("reads a non-empty list of pairs", () => {
    assert.ok(entries.length >= 50)
    assert.ok(entries.every((entry) => entry.british && entry.american))
  })

  it("parses an entry and lower-cases its British form", () => {
    assert.deepEqual(spelling.entriesOf("  Foo   bar \n\n"),
      [{ british: "foo", american: "bar" }])
  })

  it("reports each listed word, with its line and American form", () => {
    for (const entry of entries) {
      const text = `fine\nthe ${entry.british} here\n`
      assert.deepEqual(spelling.findingsIn("f", text, [entry]),
        [`f:2: ${entry.british} (use ${entry.american})`])
    }
  })

  it("matches a capitalized word and the head of an identifier", () => {
    const text = `${capitalized(first.british)} and ` +
      `${first.british}Line\n`
    assert.equal(spelling.findingsIn("f", text, [first]).length, 1)
    const camel = `${first.british}Line\n`
    assert.equal(spelling.findingsIn("f", camel, [first]).length, 1)
  })

  it("passes the American form and a longer word", () => {
    const text = `${first.american} x${first.british} ` +
      `${first.british}z\n`
    assert.deepEqual(spelling.findingsIn("f", text, [first]), [])
  })

  it("reports a missing root", () => {
    assert.deepEqual(spelling.scan(["no-such-root"], entries).findings,
      ["no-such-root: root does not exist"])
  })

  it("reads the project's files and finds none", () => {
    const result = spelling.scan(["src", "test", "scripts", "docs"],
      entries)
    assert.ok(result.files >= 300)
    assert.deepEqual(result.findings, [])
  })
})
