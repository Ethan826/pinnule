// Tests for the constructs the examples gate requires
// (scripts/examples-constructs.mjs): each is seen where its JSON v2 shows
// it, at any depth, and not in its near miss (skill gate-integrity: every
// near miss is a must-fail case).

import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { describe, it } from "node:test"
import * as markdown from "./examples-markdown.mjs"
import * as examples from "./examples.mjs"

describe("examples gate, constructs", () => {
  const analysis = (subject, verb = []) => JSON.stringify({ format: 2,
    sentence: "x", alternatives: [{ subject: { head: { noun: "x" },
      modifiers: subject }, predicate: { verb: { words: ["x"],
      modifiers: verb } } }] })
  const shown = ([name, subject, verb]) => examples.coverageFindings("s",
    [{ path: "d.md", line: 1, name, json: analysis(subject, verb) }], [name])
    .length === 0
  it("sees an adverb of an adjective or of an adverb, at any depth", () => {
    const [x, ofAdj, ofAdv] = [{ word: "x" }, "adverb-of-adjective",
      "adverb-of-adverb"]
    const [adj, adv] = [(w) => [{ adjective: w }], (w) => [{ adverb: w }]]
    const modified = { ...x, modifiers: [{ adverb: "very" }] }
    assert.deepEqual([[ofAdj, adj(modified)], [ofAdv, [], adv(modified)],
      [ofAdv, adj({ ...x, modifiers: adv(modified) })], [ofAdj, adj("x")],
      [ofAdj, adj(x)], [ofAdj, adj({ ...x, modifiers: [x] })],
      [ofAdj, [], adv(modified)], [ofAdv, adj(modified)],
      [ofAdv, [], adv({ ...x, modifiers: [] })], [ofAdv, [], adv({ ...x,
        very: [] })]].map(shown), [true, true, true, ...Array(7).fill(false)])
  })
  const object = (modifiers = []) => ({ head: { noun: "x" }, modifiers })
  const phrase = ({ preposition = "of", inner = [], modifiers = [] } = {}) =>
    ({ phrase: { preposition, object: object(inner), modifiers } })
  const only = [{ adverb: "only" }]
  const just = { word: "below", modifiers: [{ adverb: "just" }] }
  const nested = phrase({ inner: [phrase()] })
  for (const [name, seen, missed] of [
    ["phrase-on-noun", [[[phrase()]], [[], [nested]]],
      [[[], [phrase()]], [[{ adjective: "x" }]]]],
    ["phrase-on-verb", [[[], [phrase()]]], [[[phrase()]], [[nested]]]],
    ["nested-phrase", [[[nested]], [[], [phrase({ inner: [nested] })]]],
      [[[phrase({ inner: [{ adjective: "x" }] })]], [[phrase(), phrase()]]]],
    ["adverb-of-phrase", [[[phrase({ modifiers: only })]],
      [[phrase({ inner: [phrase({ modifiers: only })] })]]],
    [[[phrase({ preposition: just })]], [[phrase({ inner: only })]]]],
    ["adverb-of-preposition", [[[], [phrase({ preposition: just })]],
      [[phrase({ inner: [phrase({ preposition: just })] })]]],
    [[[phrase({ modifiers: only })]], [[phrase({ preposition:
        { word: "below" } })]]]],
  ]) {
    it(`sees ${name} where it is, at depth, and not in its near misses`,
      () => assert.deepEqual([...seen, ...missed].map(([subject, verb]) =>
        shown([name, subject, verb])),
      [...seen.map(() => true), ...missed.map(() => false)]))
  }
  // P2-T03 ruling 7's five names, pinned here apart from the gate's own list.
  const phraseNames = ["phrase-on-noun", "phrase-on-verb", "nested-phrase",
    "adverb-of-phrase", "adverb-of-preposition"]
  it("reports a skill or primer missing any one of P2-T03's five", () => {
    for (const set of examples.documentSets().slice(0, 2)) {
      const found = markdown.scanSet(set.files).examples
      const without = (name) => examples.coverageFindings(set.name,
        found.filter((example) => example.name !== name))
      assert.deepEqual(phraseNames.map(without), phraseNames.map((name) =>
        [`${set.name}: no example named "${name}"`]))
    }
  })
  it("sees each construct in its gallery analysis, written in v2", () => {
    const fromGallery = examples.requiredNames.map((name) => ({ path: "d.md",
      line: 1, name, json: readFileSync(`docs/gallery/${name}.json`, "utf8") }))
    assert.deepEqual(examples.coverageFindings("s", fromGallery), [])
    const v1Word = /\{ "(noun|pronoun|article|adjective|adverb)": ("[^"]*") \}/g
    const asV1 = fromGallery.map((example) => ({ ...example, json: example
      .json.replace(v1Word, '{ "word": $2, "category": "$1" }') }))
    // A category read from a v1 word object counts for nothing.
    assert.deepEqual(examples.coverageFindings("s", asV1).map((finding) =>
      /example "([a-z-]+)"/.exec(finding)[1]), ["noun-subject",
      "pronoun-subject", "article", "adjective", "attributive-noun", "adverb",
      "adverb-of-adjective", "adverb-of-adverb", "adverb-of-phrase",
      "adverb-of-preposition"])
  })
})
