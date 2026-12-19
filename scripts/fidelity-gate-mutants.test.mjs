// Broken copies of the fidelity gate's reader, inventory and ledger
// (G0-R03): one mutant for each finding the ledger makes, and for each
// refusal the reviews' findings added (G0-R27, R28, R32, R33, R41). Each
// case gives the finding or
// error the gate makes; the mutant is killed when it no longer makes it,
// and the message names the finding.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import * as checker from "./fidelity.mjs"
import * as ledger from "./fidelity-ledger.mjs"
import { measureTwin, mutantOf, readJson, targets }
  from "./fidelity-fixtures.mjs"

const departure = { sentence: "S1", fact: "F2",
  measure: "rise above the line", part: "4: object tick", at: null }
const other = { ...departure, part: "5: level word x" }
const entry = { ...departure, reason: "too tall; G2" }
const known = { sentences: new Set(["S1"]),
  facts: new Map([["F2", new Set(["rise above the line"])]]),
  parts: new Map([["S1", new Set(["4: object tick", "5: level word x"])]]) }
const sentences = readJson(checker.paths.parts).sentences
const corpusKnown = checker.knownOf(targets, sentences)
const unapprovedInset = { sentence: "C22", fact: "A11", at: null,
  measure: "first attachment inset", part: "5: level word lay",
  reason: "moved right to clear a descender (G2c ruling 4)" }

/** What a run says: its findings, or the error it raises. */
const saidBy = (run) => {
  try {
    return run().join("; ")
  } catch (error) {
    return `error: ${error.message}`
  }
}
const findingsOf = (departures, entries, start = entries) => (module) =>
  module.ledgerFindings({ departures, ledger: entries, start, known })
const refusalOf = (edits, name = "simple", parts = name) => (module) => {
  measureTwin(name, edits, parts, module.measureDrawing)
  return []
}
const before = (markup) => [["</svg>", `${markup}\n</svg>`]]
const curve = (x, bulge) => `<path d="M ${x} -58.00 Q ${bulge} -5.00 ${x} ` +
  '55.00" fill="none" stroke="black" stroke-width="0.75"/>'
const odd = (field, value) => ({ ...entry, [field]: value })
const svg = "fidelity-svg.mjs"
const led = "fidelity-ledger.mjs"
const main = "fidelity.mjs"
const first = '"EB Garamond" style="font-kerning: none; ' +
  'font-variant-ligatures: none">dog'

/** [name, module, from, to, entry module, run, what the gate says]. */
const mutants = [
  ["an attribute given twice accepted (R11)", svg,
    "if (Object.keys(found).length !== pairs.length) {", "if (false) {",
    main, refusalOf([['<line x1="0.00"', '<line x1="0.00" x1="5.00"']]),
    "error: <line> repeats an attribute"],
  ["a second </svg> accepted (R11)", svg,
    'end === "svg" && open === null && root && !closed',
    'end === "svg" && open === null && root', main,
    refusalOf([["</svg>", "</svg>\n</svg>"]]), "error: unexpected </svg>"],
  ["any paint accepted (R12)", svg,
    "if (key in attributes && attributes[key] !== value) {", "if (false) {",
    main, refusalOf([['x2="200.00" y2="0.00" stroke="black"',
      'x2="200.00" y2="0.00" stroke="none"']]),
    'error: <line> has stroke="none", not "black"'],
  ["any font family accepted (R12)", "fidelity-glyphs.mjs",
    "if (firstFamily(font.family) !== family) {", "if (false) {", main,
    refusalOf([[first, first.replace('"EB Garamond"', '"monospace"')]]),
    'error: text "dog" selects font-family monospace, not EB Garamond'],
  ["any shaping accepted (R12)", "fidelity-glyphs.mjs",
    "if (!(name in shaping) || !shaping[name].includes(value)) {",
    "if (false) {", main, refusalOf([[first, first.replace(
      "kerning: none", "kerning: normal")]]), 'error: text "dog" has style ' +
      '"font-kerning: normal", which changes its ink'],
  ["a stroke drawn twice accepted (G0-R27)", "fidelity-scene.mjs",
    'if (overlaps.length > 0) fail(overlaps.join("; "))', "", main,
    refusalOf(before('<line x1="30.00" y1="0.00" x2="50.84" y2="36.10" ' +
      'stroke="black" stroke-width="0.75"/>')), "error: line 2 from (30, 0) " +
      "to (50.84, 36.1) lies along line 12"],
  ["a parenthesis anywhere beside its fork (G0-R28)",
    "fidelity-appositives.mjs", "off <= tall &&", "", main,
    refusalOf(before([curve("170.00", "154.00"), curve("294.00", "310.00")]
      .join("\n")), "forks", "apposed"),
    "has 0 curves on its left, not one"],
  ["a comment XML forbids accepted (G0-R32)", svg,
    'if (comment !== undefined && (comment.includes("--") ||',
    'if (false && (comment.includes("--") ||', main,
    refusalOf(before("<!-- bad -- comment -->")), "malformed comment"],
  ["a character XML forbids accepted (G0-R41)", svg,
    "checkCharacters(source)\n", "\n", main,
    refusalOf(before("<!-- a \u0000 b -->")), "which XML forbids"],
  ["a root outside the SVG namespace accepted (G0-R41)",
    "fidelity-drawing.mjs", "if (space !== svgNamespace) {", "if (false) {",
    main, refusalOf([['xmlns="http://www.w3.org/2000/svg"',
      'xmlns="urn:wrong"']]), "not SVG's"],
  ["a viewBox with no area accepted (G0-R32)", "fidelity-drawing.mjs",
    "if (!(width > 0 && height > 0)) {", "if (false) {", main,
    refusalOf([['viewBox="-20 -30 260 100"',
      'viewBox="0.00 0.00 0.00 0.00"']]), "has no area"],
  ["a word outside the viewBox accepted (G0-R32)", "fidelity-scene.mjs",
    "if (outside.length > 0) fail(outside.join", "if (false) fail(outside" +
      ".join", main, refusalOf([['viewBox="-20 -30 260 100"',
      'viewBox="-20 -10 260 80"']]), 'text "dog" at (18.18, -2.25) lies ' +
      "outside the viewBox"],
  ["a sentence listed twice accepted (R13)", main,
    "ids.indexOf(one) !== index))) {", "false))) {", main,
    (module) => module.inputErrors(targets, [...sentences, sentences[0]]),
    "parts.json lists sentence C02 more than once"],
  ["a measurement made twice accepted (R13)", main,
    "keys.indexOf(key) !== index))]", "false))]", main,
    (module) => module.verdictOf({ errors: [], measurements: [{ ...departure,
      verdict: "departure" }, { ...departure, verdict: "departure" }],
    ledger: [entry], start: [entry], known, raw: false }).findings,
    "measured twice: S1 | F2 | rise above the line | 4: object tick | "],
  ["raw mode reads the ledger", main, "const findings = raw ?",
    "const findings = false ?", main, (module) => module.verdictOf({
      errors: [], measurements: [{ ...departure, verdict: "departure" }],
      ledger: [entry], start: [entry], known, raw: true }).findings,
    "departure: S1 | F2 | rise above the line | 4: object tick | "],
  ["a missing ledger passes", led,
    'if (ledger === null) return ["departures.json is missing"]',
    "if (ledger === null) return []", led, findingsOf([departure], null,
      [entry]), "departures.json is missing"],
  ["a missing start list passes", led,
    'if (start === null) return ["departures-start.json is missing"]',
    "if (start === null) return []", led, findingsOf([departure], [entry],
      null), "departures-start.json is missing"],
  ["a departure the ledger lacks passes", led,
    "...departures.filter((entry) => !ledgerKeys.has(keyOf(entry)))",
    "...departures.filter((entry) => false)", led,
    findingsOf([departure, other], [entry]), "departure not in the ledger: " +
      ledger.shown(other)],
  ["an entry no longer a departure stays", led,
    "...ledger.filter((entry) => !departureKeys.has(keyOf(entry)))",
    "...ledger.filter((entry) => false)", led, findingsOf([], [entry]),
    `no longer a departure, remove it: ${ledger.shown(entry)}`],
  ["an entry listed twice passes", led,
    "return twice ? [`${name} lists twice: ${key}`] : []", "return []", led,
    findingsOf([departure], [entry, entry], [entry]),
    "departures.json lists twice: S1 | F2 | rise above the line | " +
      "4: object tick | "],
  ["an unknown sentence passes", led,
    ": !known.sentences.has(entry.sentence) ? [", ": false ? [", led,
    findingsOf([odd("sentence", "S9")], [odd("sentence", "S9")]),
    `unknown sentence: ${ledger.shown(odd("sentence", "S9"))}`],
  ["an unknown fact passes", led, ": measures === undefined ? [",
    ": false ? [", led, findingsOf([odd("fact", "F99")],
      [odd("fact", "F99")]), `unknown fact: ${ledger.shown(odd("fact",
      "F99"))}`],
  ["an unknown measure passes", led, ": !measures.has(entry.measure) ? [",
    ": false ? [", led, findingsOf([odd("measure", "m")],
      [odd("measure", "m")]), `unknown measure: ${ledger.shown(odd(
      "measure", "m"))}`],
  ["an unknown part passes", led,
    ": !known.parts.get(entry.sentence).has(entry.part)", ": false", led,
    findingsOf([odd("part", "9: tick")], [odd("part", "9: tick")]),
    `unknown part: ${ledger.shown(odd("part", "9: tick"))}`],
  ["a reason naming no task passes", led,
    "export const reasonPattern = /\\bG[2-5]\\b/",
    "export const reasonPattern = /|/", led,
    findingsOf([departure], [odd("reason", "too tall")]),
    `reason names no task G2 to G5: ${ledger.shown(entry)}`],
  ["a swap that keeps the count passes", led,
    "const startKeys = new Set(start.map(wholeKeyOf))",
    "const startKeys = new Set(ledger.map(wholeKeyOf))", led,
    findingsOf([other], [{ ...other, reason: "G2" }], [entry]),
    `not in departures-start.json, reason included: ${ledger.shown(other)}`],
  ["a reason or task changed passes (R14)", led,
    "export const wholeKeyOf = (entry) => " +
      "`${keyOf(entry)} | ${entry.reason}`",
    "export const wholeKeyOf = (entry) => keyOf(entry)", led,
    findingsOf([departure], [odd("reason", "G5 unrelated")], [entry]),
    `not in departures-start.json, reason included: ${ledger.shown(entry)}`],
  ["an unapproved A11 inset passes", led,
    "approvedA11.has(wholeKeyOf(entry))", 'entry.fact === "A11"', led,
    (module) => module.ledgerFindings({ departures: [unapprovedInset],
      ledger: [unapprovedInset], start: [], known: corpusKnown }),
    "not in departures-start.json, reason included: " +
      ledger.shown(unapprovedInset)],
]

describe("fidelity gate: a broken checker, each finding", () => {
  for (const [name, module, from, to, entry, run, finding] of mutants) {
    it(`is caught: ${name}`, async () => {
      const real = entry === led ? ledger : checker
      assert.ok(saidBy(() => run(real)).includes(finding),
        `the gate: ${finding}`)
      const mutant = await mutantOf({ module, from, to }, entry)
      assert.ok(!saidBy(() => run(mutant)).includes(finding),
        `mutant "${name}" not caught: the gate still says ${finding}`)
    })
  }
})
