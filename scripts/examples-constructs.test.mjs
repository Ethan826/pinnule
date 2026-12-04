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
  // P2-T04 ruling 8: each compound construct where its JSON shows it, at
  // depth, and not in its near misses.
  const clauseShown = (name) => (clause) => examples.coverageFindings("s",
    [{ path: "d.md", line: 1, name, json: JSON.stringify({ format: 2,
      sentence: "x", alternatives: [clause] }) }], [name]).length === 0
  const noun = (word, modifiers = []) => ({ head: { noun: word }, modifiers })
  const joined = (items, extra = {}, joiner = { conjunction: "and" }) =>
    ({ conjuncts: items, joiners: items.slice(1).map(() => joiner), ...extra })
  const verb = (word, modifiers = []) =>
    ({ verb: { words: [word], modifiers } })
  const pair = joined([noun("a"), noun("b")])
  const parts = joined([verb("v"), verb("w")])
  const inPhrase = (object) =>
    ({ phrase: { preposition: "in", object, modifiers: [] } })
  const plain = { subject: noun("s"), predicate: verb("v") }
  const withObject = (directObject) =>
    ({ subject: noun("s"), predicate: { ...verb("v"), directObject } })
  const onVerb = (modifier) => ({ subject: noun("s"),
    predicate: verb("v", [modifier]) })
  for (const [name, seen, missed] of [
    ["compound-subject", [{ subject: pair, predicate: verb("v") }],
      [plain, withObject(pair), { subject: joined([noun("a")]),
        predicate: verb("v") }]],
    ["compound-predicate", [{ subject: noun("s"), predicate: parts }],
      [plain, { subject: pair, predicate: verb("v") }]],
    ["shared-object", [{ subject: noun("s"),
      predicate: { ...parts, sharedObject: noun("o") } }],
    [{ subject: noun("s"), predicate: parts }, withObject(noun("o"))]],
    ["compound-object", [withObject(pair), { subject: noun("s"),
      predicate: { ...parts, sharedObject: pair } }, { subject: noun("s"),
      predicate: joined([{ ...verb("v"), directObject: pair }, verb("w")]) }],
    [withObject(noun("o")), { subject: pair, predicate: verb("v") },
      onVerb(inPhrase(pair))]],
    ["compound-phrase-object", [onVerb(inPhrase(pair)),
      withObject(noun("o", [inPhrase(noun("p", [inPhrase(pair)]))]))],
    [onVerb(inPhrase(noun("o"))), withObject(pair)]],
    ["shared-modifier", [{ subject: joined([noun("a"), noun("b")],
      { shared: [{ adjective: "x" }] }), predicate: verb("v") },
    onVerb(inPhrase(joined([noun("a"), noun("b")],
      { shared: [{ article: "the" }] })))],
    [{ subject: pair, predicate: verb("v") }, { subject: noun("s",
      [{ adjective: "x" }]), predicate: verb("v") }]],
    ["understood-joiner", [{ subject: joined([noun("a"), noun("b")], {},
      { understood: "and" }), predicate: verb("v") }],
    [{ subject: pair, predicate: verb("v") }, { subject: noun("s",
      [{ coordinated: joined([{ adjective: "a" }, { adjective: "b" }], {},
        { understood: "and" }) }]), predicate: verb("v") }]],
    ["correlative", [{ subject: joined([noun("a"), noun("b")],
      { correlative: "Both" }), predicate: verb("v") }],
    [{ subject: pair, predicate: verb("v") }, { subject: noun("Both"),
      predicate: verb("v") }]],
  ]) {
    it(`sees ${name} where it is, at depth, and not in its near misses`,
      () => assert.deepEqual([...seen, ...missed].map(clauseShown(name)),
        [...seen.map(() => true), ...missed.map(() => false)]))
  }
  // P2-T04 ruling 8's eight names, pinned here apart from the gate's list.
  const compoundNames = ["compound-subject", "compound-predicate",
    "shared-object", "compound-object", "compound-phrase-object",
    "shared-modifier", "understood-joiner", "correlative"]
  it("requires P2-T04's eight names, and reports a set missing one", () => {
    assert.deepEqual(compoundNames.filter((name) =>
      !examples.requiredNames.includes(name)), [])
    for (const set of examples.documentSets().slice(0, 2)) {
      const found = markdown.scanSet(set.files).examples
      const without = (name) => examples.coverageFindings(set.name,
        found.filter((example) => example.name !== name))
      assert.deepEqual(compoundNames.map(without), compoundNames.map((name) =>
        [`${set.name}: no example named "${name}"`]))
    }
  })
  // P2-T04b ruling 6: each coordinated-modifier construct where its JSON
  // shows it, at depth, and not in its near misses.
  const coordinated = (items) => ({ coordinated: { conjuncts: items,
    joiners: items.slice(1).map(() => ({ conjunction: "and" })) } })
  const [adj, adv] = [(w) => ({ adjective: w }), (w) => ({ adverb: w })]
  const onObject = (modifier) => phrase({ inner: [modifier] })
  for (const [name, seen, missed] of [
    ["coordinated-adjectives", [[[coordinated([adj("a"), adj("b")])]],
      [[], [onObject(coordinated([adj("a"), adj("b"), phrase()]))]]],
    [[[adj("a"), adj("b")]], [[coordinated([adj("a"), { noun: "b" }])]],
      [[coordinated([adj("a")])]], [[{ coordinated: [adj("a"), adj("b")] }]],
      [[], [coordinated([adv("a"), adv("b")])]]]],
    ["coordinated-adverbs", [[[], [coordinated([adv("a"), adv("b")])]],
      [[onObject(coordinated([adj("a"), adj("b")]))], [coordinated([
        phrase({ inner: [coordinated([adj("c"), adj("d")])] }),
        adv("a"), adv("b")])]]],
    [[[], [adv("a"), adv("b")]], [[], [coordinated([adv("a"), phrase()])]],
      [[coordinated([adj("a"), adj("b")])]]]],
    ["coordinated-phrases", [[[], [coordinated([phrase(), phrase()])]],
      [[coordinated([phrase(), adj("a"), phrase()])]]],
    [[[], [phrase(), phrase()]], [[], [coordinated([phrase(), adv("a")])]],
      [[], [coordinated([adv("a"), adv("b")])]]]],
  ]) {
    it(`sees ${name} where it is, at depth, and not in its near misses`,
      () => assert.deepEqual([...seen, ...missed].map(([subject, verb]) =>
        shown([name, subject, verb])),
      [...seen.map(() => true), ...missed.map(() => false)]))
  }
  // Review round 1, F3 and F4: a coordination of modifiers is no compound,
  // and is seen inside a compound's conjuncts and shared modifiers.
  const galleryClause = (name) => JSON.parse(readFileSync(
    `docs/gallery/${name}.json`, "utf8")).alternatives[0]
  it("does not take the coordinated-adjectives analysis for a compound's",
    () => {
      const clause = galleryClause("coordinated-adjectives")
      assert.deepEqual(["understood-joiner", "compound-subject",
        "shared-modifier", "correlative"].map((name) =>
        clauseShown(name)(clause)), [false, false, false, false])
    })
  it("sees coordinated modifiers inside compounds, in every location", () => {
    const clause = galleryClause("coordinated-adjectives")
    const adjectives = coordinated([adj("a"), adj("b")])
    const adverbs = coordinated([adv("a"), adv("b")])
    const both = (subject, predicate) => ({ subject, predicate })
    assert.deepEqual([
      ["coordinated-adjectives", both(joined([clause.subject, noun("b")]),
        clause.predicate)],
      ["coordinated-adjectives", both(joined([noun("a"), noun("b")],
        { shared: [adjectives] }), verb("v"))],
      ["coordinated-adjectives", both(noun("s"), { ...parts,
        sharedObject: joined([noun("a", [adjectives]), noun("b")]) })],
      ["coordinated-adjectives", onVerb(inPhrase(joined([noun("a"),
        noun("b", [adjectives])])))],
      ["coordinated-adverbs", both(noun("s"), joined([verb("v", [adverbs]),
        verb("w")]))],
      ["coordinated-adverbs", both(noun("s"), { ...parts,
        shared: [adverbs] })],
      ["coordinated-adverbs", both(noun("s"), joined([{ ...verb("v"),
        directObject: noun("o", [inPhrase(noun("p"))]) }, verb("w")]))],
    ].map(([name, found]) => clauseShown(name)(found)),
    [true, true, true, true, true, true, false])
  })
  // P2-T04b ruling 6's three names, pinned here apart from the gate's list.
  const coordinatedNames = ["coordinated-adjectives", "coordinated-adverbs",
    "coordinated-phrases"]
  it("requires P2-T04b's three names, and reports a set missing one", () => {
    assert.deepEqual(coordinatedNames.filter((name) =>
      !examples.requiredNames.includes(name)), [])
    for (const set of examples.documentSets().slice(0, 2)) {
      const found = markdown.scanSet(set.files).examples
      const without = (name) => examples.coverageFindings(set.name,
        found.filter((example) => example.name !== name))
      assert.deepEqual(coordinatedNames.map(without),
        coordinatedNames.map((name) => [`${set.name}: no example named ` +
          `"${name}"`]))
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
      "adverb-of-preposition", "coordinated-adjectives",
      "coordinated-adverbs"])
  })
})
