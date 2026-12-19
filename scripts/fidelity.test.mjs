// The fidelity gate's own tests (skill gate-integrity's standard block):
// unreadable input, missing parts, inventory and the pinned ledger. Mutants
// are in scripts/fidelity-mutants.test.mjs.

import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
import { describe, it } from "node:test"
import { drawingOf } from "./fidelity-drawing.mjs"
import { checkFontBytes, sha256Of } from "./fidelity-glyphs.mjs"
import { inputErrors, knownOf, measureDrawing, paths, sentenceIds, verdictOf }
  from "./fidelity.mjs"
import { entriesOf, keyOf, ledgerFindings } from "./fidelity-ledger.mjs"
import { departuresOf, drawingNamed, fixtureParts, fontAttributes, glyphs,
  measureTwin, readJson, targets, textAt, twin }
  from "./fidelity-fixtures.mjs"

/** departures-start.json, pinned: raising its size, or changing any entry
 * at the same size, needs the owner's word (G0 task file, "Failing today,
 * on purpose"; G0-R14). */
const startSize = 414
const startHash =
  "e14985e2095b50f07e1c6b9206845c99d7009e6cf716eb287be8e777c74489be"

const divider = '<line x1="60.00" y1="-8.07" x2="60.00" y2="8.07" ' +
  'stroke="black" stroke-width="1.50"/>'
const mainLine = 'x2="200.00" y2="0.00" stroke="black"'
const simpleWith = (edits) => () => measureTwin("simple", edits)
const before = (markup) => [["</svg>", `${markup}\n</svg>`]]

describe("fidelity gate: input it refuses", () => {
  it("errs on an element it does not know", () => {
    assert.throws(simpleWith(before('<circle cx="1" cy="1" r="1"/>')),
      /unknown element <circle>/)
  })
  it("errs on a known element that fits no role", () => {
    assert.throws(simpleWith(before('<line x1="210.00" y1="50.00" ' +
      'x2="220.00" y2="50.00" stroke="black" stroke-width="0.75"/>')),
    /line 12 from \(210, 50\) to \(220, 50\) fits no role/)
  })
  it("errs on a slant or connector 1 unit off its line (R24)", () => {
    assert.throws(simpleWith([['<line x1="30.00" y1="0.00"',
      '<line x1="30.00" y1="1.00"']]),
    /text "[^"]+" at \([^)]+\) hangs from nothing/)
    assert.throws(() => measureTwin("relative", [['x1="146.84" y1="0.00"',
      'x1="146.84" y1="1.00"']]), /part 6: connector is not drawn/)
  })
  it("errs on an empty drawing and on no document", () => {
    const empty = '<svg xmlns="http://www.w3.org/2000/svg">\n</svg>\n'
    assert.throws(() => drawingOf(empty), /the drawing is empty/)
    assert.throws(() => drawingOf(""), /the document is not closed/)
  })
  it("errs on malformed markup", () => {
    assert.throws(simpleWith([['y1="-8.07"', "y1=-8.07"]]),
      /malformed markup/)
    assert.throws(simpleWith([["</svg>", ""]]), /not closed/)
  })
  it("errs on an attribute given twice and a second </svg> (R11)", () => {
    assert.throws(simpleWith([['<line x1="0.00"',
      '<line x1="0.00" x1="5.00"']]), /<line> repeats an attribute/)
    assert.throws(simpleWith([["</svg>", "</svg>\n</svg>"]]),
      /unexpected <\/svg>/)
  })
  it("errs on paint that hides or fills a stroke (R12)", () => {
    assert.throws(simpleWith([[mainLine, mainLine.replace("black",
      "none")]]), /<line> has stroke="none", not "black"/)
    assert.throws(simpleWith([[mainLine, 'x2="200.00" y2="0.00"']]),
      /<line> lacks stroke/)
    assert.throws(simpleWith([['stroke-width="0.75"/>\n<text x="96.43"',
      'stroke-width="0.00"/>\n<text x="96.43"']]), /draws nothing/)
  })
  it("errs on a text in another font or shaped otherwise (R12)", () => {
    const first = '"EB Garamond" style="font-kerning: none; ' +
      'font-variant-ligatures: none">dog'
    assert.throws(simpleWith([[first, first.replace('"EB Garamond"',
      '"monospace"')]]), /text "dog" selects font-family monospace/)
    assert.throws(simpleWith([[first, first.replace("kerning: none",
      "kerning: normal")]]), /"font-kerning: normal", which changes its ink/)
    assert.throws(simpleWith([[first, first.replace(
      "; font-variant-ligatures: none", "")]]),
    /lacks "font-variant-ligatures: none"/)
    assert.throws(simpleWith([[first, first.replace('" style',
      '" font-weight="700" style')]]), /font-weight 700/)
  })
  it("neither counts nor misses a shape inside a comment", () => {
    assert.deepEqual(departuresOf(measureTwin("simple",
      before(`<!-- <circle r="1"/> ${divider} -->`))), [])
    assert.throws(simpleWith([[divider, `<!-- ${divider} -->`]]),
      /part 2: subject divider is not drawn/)
  })
  it("reads a shape written as a text's words as words", () => {
    const written = textAt("300.00", "-2.25", "&lt;line/&gt;")
    const source = twin(drawingNamed("simple"), [[divider, written]])
    const drawing = drawingOf(source)
    assert.equal(drawing.strokes.length, 5)
    assert.ok(drawing.texts.some((text) => text.content === "<line/>"))
    assert.throws(() => measureDrawing(source, fixtureParts.simple, glyphs,
      targets), /no glyph for "<"/)
  })
  it("errs on a part left out of the drawing", () => {
    assert.throws(simpleWith([[">cats<", "><"]]), /has no ink/)
    assert.throws(simpleWith([['<text x="148.43" y="-2.25"' +
      `${fontAttributes}>cats</text>`, ""]]),
    /part 5: level word cats is not drawn/)
  })
  it("errs on a drawn part the list lacks", () => {
    const parts = fixtureParts.simple.filter((part) => part.word !== "cats")
    assert.throws(() => measureDrawing(drawingNamed("simple"), parts,
      glyphs, targets), /text "cats" at \(148.43, -2.25\) matches no part/)
  })
  it("errs on a font other than the one the glyphs were read from", () => {
    assert.throws(() => checkFontBytes(glyphs, Buffer.from("x"), "font"),
      /font has SHA-256 [0-9a-f]{64}; glyphs.json was read from/)
  })
})

describe("fidelity gate: its inventory", () => {
  const sentences = readJson(paths.parts).sentences
  it("draws fourteen named sentences, and parts.json has each", () => {
    assert.equal(sentenceIds.length, 14)
    assert.ok(sentenceIds.includes("D09"))
    assert.deepEqual(inputErrors(targets, sentences), [])
  })
  it("errs on a missing sentence and on one it does not draw", () => {
    const fewer = sentences.filter((sentence) => sentence.id !== "C02")
    assert.deepEqual(inputErrors(targets, fewer),
      ["parts.json has no sentence C02"])
    assert.deepEqual(inputErrors(targets, [...sentences,
      { id: "Z99", parts: [] }]),
    ["parts.json has a sentence the check does not draw: Z99"])
  })
  it("errs on a sentence listed twice (R13)", () => {
    assert.deepEqual(inputErrors(targets, [...sentences, sentences[0]]),
      ["parts.json lists sentence C02 more than once"])
  })
  it("errs on a missing target", () => {
    const fewer = { ...targets, facts: targets.facts.filter((fact) =>
      fact.id !== "F13") }
    assert.deepEqual(inputErrors(fewer, sentences),
      ["targets.json has no fact F13"])
  })
})

describe("fidelity gate: the ledger", () => {
  const departure = { sentence: "S1", fact: "F2",
    measure: "rise above the line", part: "4: object tick", at: null }
  const other = { ...departure, part: "5: level word x" }
  const entry = { ...departure, reason: "too tall; G2" }
  const known = { sentences: new Set(["S1"]),
    facts: new Map([["F2", new Set(["rise above the line"])]]),
    parts: new Map([["S1", new Set(["4: object tick", "5: level word x"])]]) }
  const findings = (departures, ledger, start = ledger) =>
    ledgerFindings({ departures, ledger, start, known })
  const shownOther = JSON.stringify({ sentence: "S1", fact: "F2",
    measure: "rise above the line", part: "5: level word x" })
  it("passes when ledger and departures agree", () => {
    assert.deepEqual(findings([departure], [entry]), [])
  })
  it("fails on a missing ledger and a missing start list", () => {
    assert.deepEqual(findings([departure], null, [entry]),
      ["departures.json is missing"])
    assert.deepEqual(findings([departure], [entry], null),
      ["departures-start.json is missing"])
  })
  it("fails on a departure the ledger lacks, under a listed fact too", () => {
    assert.deepEqual(findings([departure, other], [entry]),
      [`departure not in the ledger: ${shownOther}`])
  })
  it("fails on an entry that is no longer a departure", () => {
    assert.match(findings([], [entry]).join(), /no longer a departure/)
  })
  it("fails on an entry listed twice, in either file", () => {
    assert.match(findings([departure], [entry, entry], [entry]).join(),
      /departures.json lists twice/)
    assert.match(findings([departure], [entry], [entry, entry]).join(),
      /departures-start.json lists twice/)
  })
  it("fails on an unknown sentence, fact, measure or part", () => {
    for (const [field, value, message] of [["sentence", "S9", "sentence"],
      ["fact", "F99", "fact"], ["measure", "height", "measure"],
      ["part", "9: tick", "part"]]) {
      const odd = { ...entry, [field]: value }
      assert.match(findings([odd], [odd]).join(),
        new RegExp(`unknown ${message}`))
    }
  })
  it("fails on a reason that names no task", () => {
    const vague = { ...entry, reason: "too tall" }
    assert.match(findings([departure], [vague]).join(), /names no task/)
  })
  it("fails on a swap that keeps the count", () => {
    const swapped = { ...other, reason: "G2" }
    assert.deepEqual(findings([other], [swapped], [entry]),
      [`not in departures-start.json, reason included: ${shownOther}`])
  })
  it("fails on an entry whose reason or task changed (R14)", () => {
    const moved = { ...entry, reason: "G5 unrelated" }
    assert.match(findings([departure], [moved], [entry]).join(),
      /not in departures-start.json, reason included/)
  })
  it("allows precisely the A11 departures approved for G2d", () => {
    const allowed = { sentence: "C22", fact: "A11", at: null,
      measure: "modifier group center minus the stretch center",
      part: "5: level word lay",
      reason: "moved right to clear a descender (G2c ruling 4)" }
    const actual = knownOf(targets, readJson(paths.parts).sentences)
    const findingsFor = (entry) => ledgerFindings({ departures: [entry],
      ledger: [entry], start: [], known: actual })
    const apposition = { ...allowed, part: "0: level word John",
      reason: "an appositive's modifiers hang under it (Key p. 57 s. 14)" }
    assert.deepEqual([allowed, apposition].flatMap(findingsFor), [])
    for (const entry of [{ ...apposition, part: allowed.part },
      { ...allowed, part: apposition.part },
      { ...allowed, reason: "lengthened after the solve: G2e" }])
      assert.match(findingsFor(entry).join(), /not in departures-start.json/)
  })
  it("fails on a measurement made twice (R13)", () => {
    const run = verdictOf({ errors: [], measurements: [{ ...departure,
      verdict: "departure" }, { ...departure, verdict: "departure" }],
    ledger: [entry], start: [entry], known, raw: false }).findings
    assert.deepEqual(run, ["measured twice: S1 | F2 | rise above the line" +
      " | 4: object tick | "])
  })
  it("in raw mode fails on every departure, ledger or not", () => {
    const run = (raw) => verdictOf({ errors: [], measurements:
      [{ ...departure, verdict: "departure" }], ledger: [entry],
    start: [entry], known, raw }).findings
    assert.deepEqual(run(false), [])
    assert.deepEqual(run(true),
      ["departure: S1 | F2 | rise above the line | 4: object tick | "])
  })
  it("reads a group as one entry per part, each with its place", () => {
    const group = { sentence: "S1", fact: "F2", measure: "m", reason: "G3",
      parts: ["4: object tick", { part: "0: fork", at: "arm 1" }] }
    assert.deepEqual(entriesOf([group]).map(keyOf),
      ["S1 | F2 | m | 4: object tick | ", "S1 | F2 | m | 0: fork | arm 1"])
    assert.match(findings([], entriesOf([{ ...group, parts: [] }])).join(),
      /entry lacks part/)
  })
  it("keeps departures-start.json at its pinned size and bytes", () => {
    assert.equal(entriesOf(readJson(paths.start).entries).length, startSize)
    assert.equal(sha256Of(readFileSync(paths.start)), startHash)
  })
  it("tells a same-size change to departures-start.json (R14)", () => {
    const text = readFileSync(paths.start, "utf8")
    const changed = text.replace("; G2", "; G3")
    assert.notEqual(changed, text)
    assert.equal(entriesOf(JSON.parse(changed).entries).length, startSize)
    assert.notEqual(sha256Of(changed), startHash)
  })
})
