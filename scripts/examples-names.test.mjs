// Tests for the examples gate's P2-T05 constructs (ruling 7): a name, a
// possessive, a nested possessive and an appositive are each seen where
// their JSON v2 shows them, at any depth, and not in their near misses;
// the skill and the primer each fail without any one of the four; and a
// broken example of each fails the compiled check.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import * as markdown from "./examples-markdown.mjs"
import * as examples from "./examples.mjs"

const noun = (word, modifiers = [], extra = {}) =>
  ({ head: { noun: word }, modifiers, ...extra })
const name = (words) => ({ head: { name: words }, modifiers: [] })
const possessive = (head, modifiers = []) =>
  ({ possessive: { head, modifiers } })
const inPhrase = (object) =>
  ({ phrase: { preposition: "in", object, modifiers: [] } })
const clause = (subject, verbModifiers = [], directObject = undefined) =>
  ({ subject, predicate: { verb: { words: ["v"], modifiers: verbModifiers },
    ...(directObject === undefined ? {} : { directObject }) } })
const shown = (constructName) => (found) => examples.coverageFindings("s",
  [{ path: "d.md", line: 1, name: constructName, json: JSON.stringify({
    format: 2, sentence: "x", alternatives: [found] }) }], [constructName])
  .length === 0
const his = possessive({ pronoun: "his" })
const masters = possessive({ noun: "Master's" }, [his])
const disciple = noun("disciple", [{ article: "the" }])

describe("examples gate, names, possessives and appositives", () => {
  for (const [constructName, seen, missed] of [
    ["name", [clause(name(["St.", "Paul"])), clause(noun("s"),
      [inPhrase(name(["Helena"]))]), clause(noun("s", [possessive({ name:
      ["King", "James's"] })]))],
    [clause(noun("St. Paul")), clause(name([])), clause(noun("s",
      [{ name: ["x"] }]))]],
    ["possessive", [clause(noun("s", [possessive({ noun: "x's" })])),
      clause(noun("s"), [inPhrase(noun("o", [his]))])],
    [clause(noun("s", [{ noun: "x's" }])), clause(noun("s",
      [{ possessive: "x's" }]))]],
    ["nested-possessive", [clause(noun("s", [masters])), clause(noun("s"), [],
      noun("o", [masters]))],
    [clause(noun("s", [his])), clause(noun("s", [possessive({ noun: "x's" },
      [{ article: "A" }])])), clause(noun("s", [his, his]))]],
    ["appositive", [clause(noun("John", [], { appositive: disciple })),
      clause(noun("s"), [inPhrase(noun("o", [], { appositive: disciple }))],
        undefined)],
    [clause(noun("John", [], { appositive: null })), clause(noun("John", [],
      { appositive: "disciple" })), clause(noun("s", [{ adjective:
      { word: "x", appositive: disciple } }]))]],
  ]) {
    it(`sees ${constructName} where it is, at depth, and not in its near ` +
      "misses", () => assert.deepEqual([...seen, ...missed]
      .map(shown(constructName)),
    [...seen.map(() => true), ...missed.map(() => false)]))
  }
  // The bare noun example has no modifiers anywhere, so an appositive,
  // with or without modifiers of its own, is its near miss (review round 2,
  // F5); the bare example itself, and one whose appositive is null, the
  // format's way of leaving it out, still count.
  it("keeps the bare noun-subject and misses it with an appositive", () => {
    const bare = noun("John")
    assert.deepEqual([clause(bare), clause(noun("John", [],
      { appositive: null })), clause(noun("John", [], { appositive:
      disciple })), clause(noun("John", [], { appositive: noun("teacher") }))]
      .map(shown("noun-subject")), [true, true, false, false])
  })
  // A broken example of each: the format refuses it, so the compiled
  // check names it, and a sound one runs clean.
  const runner = () => examples.programRunner(examples.garamondTables())
  const document = (sentence, found) => JSON.stringify({ format: 2,
    sentence, alternatives: [found] })
  const brokenAndSound = [
    ["name", "St. Paul v.", clause(name(["St. Paul"])),
      clause(name(["St.", "Paul"]))],
    ["possessive", "s x's in o v.", clause(noun("s", [possessive({ noun:
      "x's" }, [inPhrase(noun("o"))])])), clause(noun("s", [possessive({
      noun: "x's" })]))],
    ["nested-possessive", "his Master's s v.", clause(noun("s", [possessive(
      { noun: "Master's" }, [{ possessive: { head: { pronoun: "his" },
        appositive: noun("x") } }])])), clause(noun("s", [masters]))],
    ["appositive", "John the disciple x v.", clause(noun("John", [],
      { appositive: { ...disciple, appositive: noun("x") } })),
    clause(noun("John", [], { appositive: disciple }))],
  ]
  it("fails a broken example of each, and runs a sound one", () => {
    const run = runner()
    const findings = (constructName, sentence, found) => examples
      .runFindings({ path: "d.md", line: 1, name: constructName,
        json: document(sentence, found) }, run).length
    assert.deepEqual(brokenAndSound.map(([constructName, sentence, broken,
      sound]) => [findings(constructName, sentence, broken) > 0,
      findings(constructName, sentence.replace(" x v.", " v.")
        .replace(" in o", ""), sound)]),
    brokenAndSound.map(() => [true, 0]))
  })
  // P2-T05 ruling 7's four names, pinned here apart from the gate's list.
  const required = ["name", "possessive", "nested-possessive", "appositive"]
  it("requires P2-T05's four names, and reports a set missing one", () => {
    assert.deepEqual(required.filter((constructName) =>
      !examples.requiredNames.includes(constructName)), [])
    for (const set of examples.documentSets().slice(0, 2)) {
      const found = markdown.scanSet(set.files).examples
      const without = (constructName) => examples.coverageFindings(set.name,
        found.filter((example) => example.name !== constructName))
      assert.deepEqual(required.map(without), required.map((constructName) =>
        [`${set.name}: no example named "${constructName}"`]))
    }
  })
})
