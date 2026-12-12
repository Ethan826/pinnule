// Tests for P3-T02c's two names (ruling 8) through the gate's whole
// document sets (scripts/examples.mjs, setFindings), in the skill and in
// the primer alike (correction 5, F5): the example of each name is
// replaced, in its own document, by a broken probe, which the compiled
// check refuses, or by a valid, runnable wrong-role probe, its "whose" or
// "where" only in a nested clause, which the gate reports as the wrong
// shape; with the example as written, the set has no finding under the
// name. An exemption of either document, or of either probe, fails.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import * as markdown from "./examples-markdown.mjs"
import * as examples from "./examples.mjs"
import { relativeConstructs } from "./examples-relatives.mjs"

const noun = (word, modifiers = []) => ({ head: { noun: word }, modifiers })
const verb = (word, modifiers = []) => ({ verb: { words: [word], modifiers } })
const clauseOf = (subject, predicate) => ({ subject, predicate })
const on = (clause) => ({ relativeClause: clause })
const holding = (clause) => clauseOf(noun("s", [on(clause)]), verb("v"))
const nestedInObject = (inner) => clauseOf({ head: { relative: "who" } },
  { ...verb("w"), directObject: noun("o", [on(inner)]) })
const whose = { relative: "whose" }
const where = { relative: "where" }
const whoseClause = clauseOf(noun("m", [whose]), verb("w"))
const whereClause = clauseOf(noun("i"), verb("w", [where]))

// Each name's broken probe and wrong-role probe, with their sentences.
const probes = {
  "relative-possessive": {
    broken: ["s i w whose o v.", holding(clauseOf(noun("i"),
      { ...verb("w"), directObject: noun("o", [whose]) }))],
    wrongRole: ["s who w o m whose w v.",
      holding(nestedInObject(whoseClause))],
  },
  "relative-adverb": {
    broken: ["s i w where and x v.", holding(clauseOf(noun("i"),
      { conjuncts: [verb("w", [where]), verb("x")],
        joiners: [{ conjunction: "and" }] }))],
    wrongRole: ["s who w o i w where v.",
      holding(nestedInObject(whereClause))],
  },
}

// The runner, each distinct run made once: the examples a probe leaves
// as written run the same in every set.
const memoized = (runner) => {
  const outcomes = new Map()
  return (args, files) => {
    const key = JSON.stringify([args, files])
    if (!outcomes.has(key)) outcomes.set(key, runner(args, files))
    return outcomes.get(key)
  }
}

// The set with the example named replaced, in its own document, by the
// analysis given, and where that example stands.
const withProbe = (set, name, [sentence, found]) => {
  const example = markdown.scanSet(set.files).examples
    .find((candidate) => candidate.name === name)
  const json = JSON.stringify({ format: 2, sentence, alternatives: [found] },
    null, 2)
  const replaced = (file) => {
    if (file.path !== example.path) return file
    const lines = file.text.split("\n")
    const close = lines.indexOf(markdown.fence, example.line + 1)
    return { ...file, text: [...lines.slice(0, example.line + 1), json,
      ...lines.slice(close)].join("\n") }
  }
  return { set: { ...set, files: set.files.map(replaced) },
    at: `${example.path}:${example.line}` }
}

const findingsNaming = (set, name, runner) => examples
  .setFindings(set, runner).filter((finding) =>
    finding.includes(`example "${name}"`))

describe("examples gate, P3-T02c's names in the skill and the primer", () => {
  const runner = memoized(examples.programRunner(examples.garamondTables()))
  const sets = examples.documentSets().slice(0, 2)
  it("covers the skill and the primer", () =>
    assert.deepEqual(sets.map((set) => set.name), ["skill", "primer"]))
  for (const name of Object.keys(probes)) {
    it(`finds nothing under ${name} as written`, () =>
      assert.deepEqual(sets.map((set) => findingsNaming(set, name, runner)),
        sets.map(() => [])))
    it(`fails a broken ${name} example in each set`, () =>
      assert.deepEqual(sets.map((set) => {
        const probe = withProbe(set, name, probes[name].broken)
        return findingsNaming(probe.set, name, runner).map((finding) =>
          finding.startsWith(`${probe.at}: example "${name}": check exited `))
      }), sets.map(() => [true])))
    it(`reports a wrong-role ${name} example in each set`, () =>
      assert.deepEqual(sets.map((set) => {
        const probe = withProbe(set, name, probes[name].wrongRole)
        return findingsNaming(probe.set, name, runner)
      }), sets.map((set) => [`${set.name}: example "${name}" at ` +
        `${withProbe(set, name, probes[name].wrongRole).at} does not show ` +
        relativeConstructs[name][0]])))
  }
})
