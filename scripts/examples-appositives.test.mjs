// Tests for the examples gate's P2-T05b construct (ruling 7): a compound
// appositive, `{ "conjuncts", "joiners", "shared"? }` under a noun
// phrase's `appositive`, is seen on a direct object and on a phrase's
// object, and on a phrase's object inside a host the format refuses it
// on, where that phrase is itself drawn; and not in its near misses: a
// simple appositive, an ordinary compound, a compound appositive on a
// host the format refuses (ruling 5): a conjunct of a fork, a possessive,
// a simple appositive and a conjunct of a compound appositive; and one
// inside a subtree the format refuses unread, a phrase on a possessive.
// The skill and the primer each fail without it; and a broken example
// fails the compiled check, which stays in the gate's path.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import * as markdown from "./examples-markdown.mjs"
import * as examples from "./examples.mjs"

const constructName = "compound-appositive"
const noun = (word, extra = {}) => ({ head: { noun: word }, ...extra })
const joined = (items, extra = {}) => ({ conjuncts: items,
  joiners: items.slice(1).map(() => ({ conjunction: "and" })), ...extra })
const compound = joined([noun("a"), noun("b")])
const inPhrase = (object) =>
  ({ phrase: { preposition: "in", object, modifiers: [] } })
// A noun holding a phrase whose object has a compound appositive.
const holding = (word) => noun(word, { modifiers:
  [inPhrase(noun("o", { appositive: compound }))] })
const clause = (subject, verbModifiers = [], directObject = undefined) =>
  ({ subject, predicate: { verb: { words: ["v"], modifiers: verbModifiers },
    ...(directObject === undefined ? {} : { directObject }) } })
const shown = (found) => examples.coverageFindings("s",
  [{ path: "d.md", line: 1, name: constructName, json: JSON.stringify({
    format: 2, sentence: "x", alternatives: [found] }) }], [constructName])
  .length === 0

describe("examples gate, compound appositives", () => {
  it("sees one on a direct object and on a phrase's object", () => {
    assert.deepEqual([
      clause(noun("s"), [], noun("o", { appositive: compound })),
      clause(noun("s"), [inPhrase(noun("o", { appositive: compound }))]),
    ].map(shown), [true, true])
  })
  it("sees one on a phrase's object inside a refused host", () => {
    assert.deepEqual([
      clause(joined([holding("c"), noun("d")])),
      clause(noun("s", { appositive: holding("x") })),
    ].map(shown), [true, true])
  })
  it("misses one under a phrase on a possessive, refused unread", () => {
    const owned = (word) => noun(word, { modifiers: [
      { possessive: holding("k's") }] })
    assert.deepEqual([
      clause(owned("s")),
      clause(noun("s"), [], owned("o")),
    ].map(shown), [false, false])
  })
  it("misses a simple appositive, a compound, and a refused host", () => {
    assert.deepEqual([
      clause(noun("s", { appositive: noun("x") })),
      clause(compound, [], compound),
      clause(joined([noun("c", { appositive: compound }), noun("d")])),
      clause(noun("s", { appositive: joined([noun("a")]) })),
    ].map(shown), [false, false, false, false])
  })
  it("misses one on a possessive, an appositive or its conjunct", () => {
    const possessive = { possessive: noun("k's", { appositive: compound }) }
    assert.deepEqual([
      clause(noun("s", { modifiers: [possessive] })),
      clause(noun("s", { appositive: noun("x", { appositive: compound }) })),
      // The compound appositive holding the conjunct stands on a fork's
      // conjunct, a refused host itself, so that nothing here counts.
      clause(joined([noun("c", { appositive: joined([
        noun("a", { appositive: compound }), noun("b")]) }), noun("d")])),
    ].map(shown), [false, false, false])
  })
  it("fails a broken example, and runs a sound one", () => {
    const run = examples.programRunner(examples.garamondTables())
    const findings = (sentence, found) => examples.runFindings({ path: "d.md",
      line: 1, name: constructName, json: JSON.stringify({ format: 2,
        sentence, alternatives: [found] }) }, run).length
    const sound = clause(noun("s"), [], noun("o", { appositive: compound }))
    const broken = clause(noun("s"), [], noun("o", { appositive:
      joined([noun("a"), noun("b")], { correlative: "both" }) }))
    assert.deepEqual([findings("s v o both a and b.", broken) > 0,
      findings("s v o a and b.", sound)], [true, 0])
  })
  it("is required, and a set missing it is reported", () => {
    assert.ok(examples.requiredNames.includes(constructName))
    for (const set of examples.documentSets().slice(0, 2)) {
      const found = markdown.scanSet(set.files).examples
      assert.deepEqual(examples.coverageFindings(set.name,
        found.filter((example) => example.name !== constructName)),
      [`${set.name}: no example named "${constructName}"`])
    }
  })
})
