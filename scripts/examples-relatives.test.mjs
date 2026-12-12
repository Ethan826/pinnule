// Tests for the examples gate's relative-clause constructs (P3-T02b
// ruling 7, scripts/examples-relatives.mjs): each is seen where its JSON
// v2 shows it, and not in its near misses, among them an example whose
// relative stands in another role (an ordinary object beside a subject
// relative) or only in a clause nested deeper, in a valid analysis whose
// outer clause has a relative of its own in another role (correction 5,
// F5), which the compiled check runs clean; a broken example of each
// fails the compiled check and a sound one runs clean; and the skill and
// the primer each fail without any one of the four.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import * as markdown from "./examples-markdown.mjs"
import * as examples from "./examples.mjs"
import { relativeConstructs } from "./examples-relatives.mjs"

const noun = (word, modifiers = []) => ({ head: { noun: word }, modifiers })
const relative = (word) => ({ head: { relative: word } })
const understood = (word) => ({ head: { understood: { relative: word } } })
const verb = (word, modifiers = []) => ({ verb: { words: [word], modifiers } })
const inPhrase = (object) =>
  ({ phrase: { preposition: "to", object, modifiers: [] } })
const clauseOf = (subject, predicate) => ({ subject, predicate })
const on = (clause) => ({ relativeClause: clause })
// A sentence whose subject "s" carries the relative clause given.
const holding = (clause) => clauseOf(noun("s", [on(clause)]), verb("v"))
const clauseShown = (name) => (clause) => examples.coverageFindings("s",
  [{ path: "d.md", line: 1, name, json: JSON.stringify({ format: 2,
    sentence: "x", alternatives: [clause] }) }], [name]).length === 0

const subjectRelative = clauseOf(relative("who"), verb("w"))
const objectRelative = clauseOf(noun("i"),
  { ...verb("w"), directObject: relative("whom") })
const phraseRelative =
  clauseOf(noun("i"), verb("w", [inPhrase(relative("which"))]))
const understoodRelative = clauseOf(noun("i"),
  { ...verb("w"), directObject: understood("that") })
// A valid relative clause whose own relative is a subject "who", its
// object "o" holding the inner clause given: the inner clause's relative
// counts for the inner clause only (correction 5, F5).
const nestedInObject = (inner) => clauseOf(relative("who"),
  { ...verb("w"), directObject: noun("o", [on(inner)]) })
// "The woman whom the man who sings saw left.": the outer clause's own
// relative is its object; a subject relative stands only in the clause
// nested in its subject.
const womanWhom = clauseOf(
  { head: { noun: "woman" }, modifiers: [{ article: "The" },
    on(clauseOf({ head: { noun: "man" }, modifiers: [{ article: "the" },
      on(clauseOf(relative("who"), verb("sings")))] },
    { ...verb("saw"), directObject: relative("whom") }))] },
  verb("left"))
// Each name's valid nested probe, with the sentence it checks against.
const nestedProbes = {
  "relative-clause": ["The woman whom the man who sings saw left.", womanWhom],
  "relative-object": ["s who w o i w whom v.",
    holding(nestedInObject(objectRelative))],
  "relative-phrase-object": ["s who w o i w to which v.",
    holding(nestedInObject(phraseRelative))],
  "understood-relative": ["s who w o i w v.",
    holding(nestedInObject(understoodRelative))],
}
const nestedProbe = (name) => nestedProbes[name][1]

describe("examples gate, relative clauses", () => {
  for (const [name, seen, missed] of [
    ["relative-clause", [holding(subjectRelative)],
      [holding(objectRelative), nestedProbe("relative-clause"),
        clauseOf(relative("who"), verb("v"))]],
    ["relative-object", [holding(objectRelative)],
      [holding(clauseOf(relative("who"),
        { ...verb("w"), directObject: noun("o") })),
      nestedProbe("relative-object"), holding(phraseRelative)]],
    ["relative-phrase-object", [holding(phraseRelative)],
      [holding(clauseOf(relative("who"), verb("w", [inPhrase(noun("o"))]))),
        nestedProbe("relative-phrase-object"), holding(objectRelative)]],
    ["understood-relative", [holding(understoodRelative)],
      [holding(objectRelative), nestedProbe("understood-relative"),
        clauseOf(noun("s"), { ...verb("v"), directObject:
          { head: { understood: { noun: "thing" } } } })]],
  ]) {
    it(`sees ${name} where it is, and not in its near misses`, () =>
      assert.deepEqual([...seen, ...missed].map(clauseShown(name)),
        [...seen.map(() => true), ...missed.map(() => false)]))
  }
  // Each nested probe is a valid analysis: the compiled check runs it
  // clean, and the gate reports it under its name only as the wrong
  // shape, the relative of that role standing in a nested clause alone.
  it("runs each nested probe clean and reports it as the wrong shape", () => {
    const runner = examples.programRunner(examples.garamondTables())
    const exampleOf = (name, sentence, found) => ({ path: "d.md", line: 1,
      name, json: JSON.stringify({ format: 2, sentence,
        alternatives: [found] }) })
    const description = (name) => relativeConstructs[name][0]
    assert.deepEqual(Object.entries(nestedProbes).map(([name,
      [sentence, found]]) => {
      const example = exampleOf(name, sentence, found)
      return [examples.runFindings(example, runner).length,
        examples.coverageFindings("s", [example], [name])]
    }), Object.keys(nestedProbes).map((name) => [0,
      [`s: example "${name}" at d.md:1 does not show ${description(name)}`]]))
  })
  // A broken example of each: the format refuses it, so the compiled
  // check names it; the sound one, for its own sentence, runs clean.
  const runFindings = (runner, name, sentence, found) => examples.runFindings(
    { path: "d.md", line: 1, name, json: JSON.stringify({ format: 2,
      sentence, alternatives: [found] }) }, runner).length
  const twoRelatives = clauseOf(relative("who"),
    { ...verb("w"), directObject: relative("whom") })
  const brokenAndSound = [
    ["relative-clause", "s who w who v.",
      holding(clauseOf(relative("who"), verb("w", [on(clauseOf(noun("i"),
        verb("w")))]))),
      "s who w v.", holding(subjectRelative)],
    ["relative-object", "s who w whom v.", holding(twoRelatives),
      "s i w whom v.", holding(objectRelative)],
    ["relative-phrase-object", "s i w to which v.",
      clauseOf(noun("s"), verb("v", [inPhrase(relative("which"))])),
      "s i w to which v.", holding(phraseRelative)],
    ["understood-relative", "s i w v.",
      clauseOf(noun("s", [on(understoodRelative)]),
        { ...verb("v"), directObject: { head: { understood:
          { pronoun: "you" } } } }),
      "s i w v.", holding(understoodRelative)],
  ]
  it("fails a broken example of each, and runs a sound one", () => {
    const runner = examples.programRunner(examples.garamondTables())
    assert.deepEqual(brokenAndSound.map(([name, brokenSentence, broken,
      soundSentence, sound]) => [
      runFindings(runner, name, brokenSentence, broken) > 0,
      runFindings(runner, name, soundSentence, sound)]),
    brokenAndSound.map(() => [true, 0]))
  })
  // P3-T02c ruling 8: "whose" on its clause's own subject, "where" on its
  // clause's own single verb; each wrong role a near miss, and each only
  // in a nested clause a valid probe the gate reports as the wrong shape.
  const whose = { relative: "whose" }
  const where = { relative: "where" }
  const whoseClause = clauseOf(noun("m", [whose]), verb("w"))
  const whereClause = clauseOf(noun("i"), verb("w", [where]))
  const whoseOnObject = clauseOf(noun("i"),
    { ...verb("w"), directObject: noun("o", [whose]) })
  const whereOnPart = clauseOf(noun("i"), { conjuncts: [verb("w", [where]),
    verb("x")], joiners: [{ conjunction: "and" }] })
  const p3t02cProbes = {
    "relative-possessive": ["s who w o m whose w v.",
      holding(nestedInObject(whoseClause))],
    "relative-adverb": ["s who w o i w where v.",
      holding(nestedInObject(whereClause))],
  }
  for (const [name, seen, missed] of [
    ["relative-possessive", [holding(whoseClause)],
      [holding(whoseOnObject), p3t02cProbes["relative-possessive"][1],
        holding(whereClause)]],
    ["relative-adverb", [holding(whereClause)],
      [holding(whereOnPart), p3t02cProbes["relative-adverb"][1],
        holding(whoseClause)]],
  ]) {
    it(`sees ${name} where it is, and not in its near misses`, () =>
      assert.deepEqual([...seen, ...missed].map(clauseShown(name)),
        [...seen.map(() => true), ...missed.map(() => false)]))
  }
  it("runs P3-T02c's nested probes clean, reporting the wrong shape", () => {
    const runner = examples.programRunner(examples.garamondTables())
    const description = (name) => relativeConstructs[name][0]
    assert.deepEqual(Object.entries(p3t02cProbes).map(([name,
      [sentence, found]]) => {
      const example = { path: "d.md", line: 1, name, json: JSON.stringify({
        format: 2, sentence, alternatives: [found] }) }
      return [examples.runFindings(example, runner).length,
        examples.coverageFindings("s", [example], [name])]
    }), Object.keys(p3t02cProbes).map((name) => [0,
      [`s: example "${name}" at d.md:1 does not show ${description(name)}`]]))
  })
  it("fails a broken \"whose\" and \"where\" example, and runs sound ones",
    () => {
      const runner = examples.programRunner(examples.garamondTables())
      assert.deepEqual([
        runFindings(runner, "relative-possessive", "s i w whose o v.",
          holding(whoseOnObject)) > 0,
        runFindings(runner, "relative-possessive", "s m whose w v.",
          holding(whoseClause)),
        runFindings(runner, "relative-adverb", "s i w where and x v.",
          holding(whereOnPart)) > 0,
        runFindings(runner, "relative-adverb", "s i w where v.",
          holding(whereClause)),
      ], [true, 0, true, 0])
    })
  it("requires P3-T02c's two names, and reports a set missing one", () => {
    const names = ["relative-possessive", "relative-adverb"]
    assert.deepEqual(names.filter((name) =>
      !examples.requiredNames.includes(name)), [])
    for (const set of examples.documentSets().slice(0, 2)) {
      const found = markdown.scanSet(set.files).examples
      const without = (name) => examples.coverageFindings(set.name,
        found.filter((example) => example.name !== name))
      assert.deepEqual(names.map(without), names.map((name) =>
        [`${set.name}: no example named "${name}"`]))
    }
  })
  // P3-T02b ruling 7's four names, pinned here apart from the gate's list.
  const relativeNames = ["relative-clause", "relative-object",
    "relative-phrase-object", "understood-relative"]
  it("requires P3-T02b's four names, and reports a set missing one", () => {
    assert.deepEqual(relativeNames.filter((name) =>
      !examples.requiredNames.includes(name)), [])
    for (const set of examples.documentSets().slice(0, 2)) {
      const found = markdown.scanSet(set.files).examples
      const without = (name) => examples.coverageFindings(set.name,
        found.filter((example) => example.name !== name))
      assert.deepEqual(relativeNames.map(without),
        relativeNames.map((name) => [`${set.name}: no example named ` +
          `"${name}"`]))
    }
  })
})
