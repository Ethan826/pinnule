// Tests for the examples gate's complement constructs (P3-T01 ruling 7,
// scripts/examples-complements.mjs): each is seen where its JSON v2 shows
// it, on a single part or a conjunct, and not in its near misses; a
// broken example of each fails the compiled check and a sound one runs
// clean; and the skill and the primer each fail without any one of the
// four.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import * as markdown from "./examples-markdown.mjs"
import * as examples from "./examples.mjs"

const noun = (word, modifiers = []) => ({ head: { noun: word }, modifiers })
const verb = (word, modifiers = []) => ({ verb: { words: [word], modifiers } })
const joined = (items, extra = {}, joiner = { conjunction: "and" }) =>
  ({ conjuncts: items, joiners: items.slice(1).map(() => joiner), ...extra })
const inPhrase = (object) =>
  ({ phrase: { preposition: "in", object, modifiers: [] } })
const clauseShown = (name) => (clause) => examples.coverageFindings("s",
  [{ path: "d.md", line: 1, name, json: JSON.stringify({ format: 2,
    sentence: "x", alternatives: [clause] }) }], [name]).length === 0
const adjective = { adjective: "x" }
const attributes = joined([adjective, noun("y")])
const isPart = (fields) => ({ ...verb("is"), ...fields })
const madePart = (fields) =>
  ({ ...verb("made"), directObject: noun("o"), ...fields })
const withPredicate = (predicate) => ({ subject: noun("s"), predicate })
const twoParts = (first, extra = {}) =>
  withPredicate(joined([first, verb("w")], extra))

describe("examples gate, complements", () => {
  for (const [name, seen, missed] of [
    ["subjective-complement", [
      withPredicate(isPart({ subjectiveComplement: adjective })),
      twoParts(isPart({ subjectiveComplement: attributes }))],
    [withPredicate(madePart({ objectiveComplement: adjective })),
      twoParts(verb("v"), { sharedComplement: adjective }),
      withPredicate(isPart({ subjectiveComplement: "x" })),
      { subject: noun("s", [{ adjective: "x" }]), predicate: verb("is") }]],
    ["objective-complement", [
      withPredicate(madePart({ objectiveComplement: noun("q") })),
      twoParts(madePart({ objectiveComplement: attributes }))],
    [withPredicate(isPart({ objectiveComplement: noun("q") })),
      withPredicate(madePart({ subjectiveComplement: noun("q") })),
      withPredicate(madePart({}))]],
    ["compound-complement", [
      withPredicate(isPart({ subjectiveComplement: attributes })),
      withPredicate(madePart({ objectiveComplement: attributes })),
      twoParts(verb("v"), { sharedComplement: attributes })],
    [withPredicate(isPart({ subjectiveComplement: adjective })),
      withPredicate(isPart({ subjectiveComplement: joined([adjective]) })),
      withPredicate(madePart({ directObject: attributes })),
      withPredicate(isPart({ sharedComplement: attributes }))]],
    ["shared-complement",
      [twoParts(verb("v"), { sharedComplement: adjective })],
      [withPredicate(isPart({ sharedComplement: adjective })),
        twoParts(isPart({ subjectiveComplement: adjective })),
        twoParts(verb("v"), { sharedObject: noun("o") })]],
  ]) {
    it(`sees ${name} where it is, and not in its near misses`, () =>
      assert.deepEqual([...seen, ...missed].map(clauseShown(name)),
        [...seen.map(() => true), ...missed.map(() => false)]))
  }
  // A broken example of each: the format refuses it, so the compiled
  // check names it; the sound one, for its own sentence, runs clean.
  const runFindings = (runner, name, sentence, found) => examples.runFindings(
    { path: "d.md", line: 1, name, json: JSON.stringify({ format: 2,
      sentence, alternatives: [found] }) }, runner).length
  const brokenAndSound = [
    ["subjective-complement", "s is in o.",
      withPredicate(isPart({ subjectiveComplement: inPhrase(noun("o")) })),
      "s is x.", withPredicate(isPart({ subjectiveComplement: adjective }))],
    ["objective-complement", "s made q.",
      withPredicate({ ...verb("made"), objectiveComplement: noun("q") }),
      "s made o q.", withPredicate(madePart({ objectiveComplement:
        noun("q") }))],
    ["compound-complement", "s is x.",
      withPredicate(isPart({ subjectiveComplement: joined([adjective]) })),
      "s is x and y.", withPredicate(isPart({ subjectiveComplement:
        attributes }))],
    ["shared-complement", "s is x.",
      withPredicate(isPart({ sharedComplement: adjective })),
      "s v and w x.", twoParts(verb("v"), { sharedComplement: adjective })],
  ]
  it("fails a broken example of each, and runs a sound one", () => {
    const runner = examples.programRunner(examples.garamondTables())
    assert.deepEqual(brokenAndSound.map(([name, brokenSentence, broken,
      soundSentence, sound]) => [
      runFindings(runner, name, brokenSentence, broken) > 0,
      runFindings(runner, name, soundSentence, sound)]),
    brokenAndSound.map(() => [true, 0]))
  })
  // Correction 2, F4: a complement stands after the verb, so a sound
  // "Soup is cold." named for the bare clause is reported, though it
  // renders clean, and the clause without its complement is not. A
  // complement of each kind counts; one written null is left out.
  it("does not count a clause with a complement as a bare clause", () => {
    const soup = { subject: noun("Soup"), predicate: verb("is") }
    const withFields = (fields) =>
      ({ ...soup, predicate: { ...soup.predicate, ...fields } })
    const cold = withFields({ subjectiveComplement: { adjective: "cold" } })
    assert.deepEqual([soup, cold,
      withFields({ objectiveComplement: noun("q") }),
      withFields({ sharedComplement: { adjective: "cold" } }),
      withFields({ subjectiveComplement: null })]
      .map(clauseShown("noun-subject")), [true, false, false, false, true])
    const runner = examples.programRunner(examples.garamondTables())
    assert.equal(runFindings(runner, "noun-subject", "Soup is cold.", cold),
      0)
  })
  // P3-T01 ruling 7's four names, pinned here apart from the gate's list.
  const complementNames = ["subjective-complement", "compound-complement",
    "shared-complement", "objective-complement"]
  it("requires P3-T01's four names, and reports a set missing one", () => {
    assert.deepEqual(complementNames.filter((name) =>
      !examples.requiredNames.includes(name)), [])
    for (const set of examples.documentSets().slice(0, 2)) {
      const found = markdown.scanSet(set.files).examples
      const without = (name) => examples.coverageFindings(set.name,
        found.filter((example) => example.name !== name))
      assert.deepEqual(complementNames.map(without),
        complementNames.map((name) => [`${set.name}: no example named ` +
          `"${name}"`]))
    }
  })
})
