// The cases that kill the fidelity checker's mutants
// (scripts/fidelity-mutants.test.mjs): for each, a run of a hand-written
// drawing's twin through a checker, the fact, measure, part and place it
// asks about, and the outcome the checker gives. Each twin is the one the
// fact's own tests use.

import { drawingNamed, fixtureParts, glyphs, measureFork, measureTwin,
  slantedWord, targets, textAt, twin } from "./fidelity-fixtures.mjs"

const slantTo = (x1, x2, y2) =>
  `<line x1="${x1}" y1="0.00" x2="${x2}" y2="${y2}"`
const turned = (x, y) =>
  `x="${x}" y="${y}" transform="rotate(60.00 ${x} ${y})"`
const connectorFrom = '<line x1="146.84" y1="0.00" x2="181.48" y2="60.00"'
const relativeDash = ' stroke-dasharray="6.53 3.04"'
const forkDash = ' stroke-dasharray="4.00 2.00"'
const forkDashed = '<line x1="60.00" y1="-25.00" x2="60.00" y2="25.00"'
const subjectAnd = 'x="60.80" y="-11.74" ' +
  'transform="rotate(90.00 60.80 -11.74)"'
// The centered slant moved 41 right; the crossing twin stays in place.
const lateBig = [[slantTo("155.00", "173.14", "31.41"),
  slantTo("136.00", "154.14", "31.41")],
[turned("162.56", "9.35"), turned("149.19", "19.11")]]
const complementTop = 'x2="81.43" y2="-10.21"'
const swapped = [['x="12.35" y="-2.25"', 'x="57.35" y="-2.25"'],
  ['x="65.52" y="-2.25"', 'x="20.52" y="-2.25"']]

const twinOf = (name, edits, parts = name) => (measure) =>
  measureTwin(name, edits, parts, measure)
const sourceOf = (source, parts) => (measure) =>
  measure(source, parts, glyphs, targets)
const forkOf = (shape) => (measure) => measureFork(shape, measure)
const query = (fact, part, extra = {}) => ({ fact, part, ...extra })
const one = (run, asked, outcome) => ({ run, query: asked, outcome })

const fineForks = drawingNamed("forks").replace(/(\d\.\d\d)(?=[" ,)\s])/g,
  "$10")
const fineLine = '<line x1="60.000" y1="-25.000" x2="60.000" y2="25.000"'
const compound = twin(drawingNamed("forks"), [["</svg>",
  '<line x1="120.00" y1="0.00" x2="140.84" y2="36.10" stroke="black" ' +
  `stroke-width="0.75"/>\n${textAt("127.47", "9.19", "the", "60.00")}` +
  "\n</svg>"]])
const side = (x1, y1, x2, y2) => `<line x1="${x1}" y1="${y1}" x2="${x2}" ` +
  `y2="${y2}" stroke="black" stroke-width="0.75"/>`
const strayTriangle = [["</svg>", [side("190.00", "80.00", "194.00",
  "83.00"), side("194.00", "83.00", "195.00", "90.00"), side("195.00",
  "90.00", "190.00", "80.00"), "</svg>"].join("\n")]]
const joinedMoved = [["17.65", "15.39"], ["40.19", "38.89"],
  ["75.19", "73.89"], ["119.62", "118.32"], ["15.78", "13.52"]]
  .reduce((text, [from, to]) => text.replaceAll(`"${from}"`, `"${to}"`),
    drawingNamed("joined"))

const figureLeft = side("72.12", "20.99", "73.94", "53.09")
const figureRight = side("95.34", "30.00", "73.94", "53.09")
const adverb = `${side("73.94", "53.09", "95.53", "90.49")}\n` +
  textAt("80.92", "61.42", "only", "60.00")
const oldTriangle = [side("77.32", "30.00", "72.32", "35.00"),
  side("72.32", "35.00", "75.32", "40.00"),
  side("75.32", "40.00", "77.32", "30.00")].join("\n")
const only = "5: adverb of a whole phrase only"

const height = "height up the letter, from its base (0) to its x-height (1)"
const past = "start of the word past the divider's lower end, along the slant"
const gentle = "angle of an arm, fork up to 7.4 tall letters high"
const steep = "angle of an arm, fork above 7.4 tall letters high"
const reads = "reads upward where the fork opens, downward where it closes"
const inside = "lies wholly between the arms and the dashed line"
const threeDashed = '<line x1="225.98" y1="-45.00" x2="225.98" y2="45.00"'
const big = "5: modifier big"
const the = "1: modifier The"
const fork = "0: fork"
const subjectConjunction = "1: fork conjunction and"
const tall = "3: modifier tall"

/** Each case by the label the mutants name it by. */
export const cases = {
  "F1 slant": one(twinOf("relative", [['x2="173.14" y2="31.41"',
    'x2="169.75" y2="33.14"']]), query("F1", big), "departure"),
  "F1 connector": one(twinOf("relative", [[connectorFrom,
    connectorFrom.replace("146.84", "136.48")]]), query("F1", "6: connector"),
  "departure"),
  F2: one(twinOf("simple", [['x2="120.00" y2="-9.42"',
    'x2="120.00" y2="-11.67"']]), query("F2", "4: object tick"), "pass"),
  "F3 rise": one(twinOf("simple", [['y1="-8.07"', 'y1="-6.60"']]),
    query("F3", "2: subject divider", { measure: "rise above the line" }),
    "departure"),
  "F3 drop": one(twinOf("simple", [['y2="8.07"', 'y2="9.42"']]),
    query("F3", "2: subject divider", { measure: "drop below the line" }),
    "pass"),
  F4: one(twinOf("simple", [['x="69.42"', 'x="79.42"'],
    ['x1="120.00" y1="0.00" x2="120.00"', 'x1="125.00" y1="0.00" ' +
      'x2="125.00"']]), query("F4", "3: level word chased"), "departure"),
  "F4 role": one(twinOf("complement", swapped),
    query("F4", "2: level word is"), "departure"),
  F5: one(twinOf("simple", [[slantTo("30.00", "50.84", "36.10"),
    slantTo("8.00", "34.47", "45.85")], [turned("37.47", "9.19"),
    turned("21.10", "18.95")]]), query("F5", the), "departure"),
  "F5 solid": one(twinOf("relative", [...lateBig, [relativeDash, ""]]),
    query("F5", big), "departure"),
  F6: one(twinOf("simple", []), query("F6", the), "pass"),
  F7: one(twinOf("simple", [['x2="111.55" y2="37.32"',
    'x2="110.05" y2="34.73"']]), query("F7", "6: preposition in"),
  "departure"),
  F8: one(twinOf("forks", [[forkDashed, forkDashed.replace('y1="-25.00"',
    'y1="-24.97"')]]), query("F8", fork, { at: "top end" }), "departure"),
  "F8 solid": one(sourceOf(drawingNamed("forks").replaceAll(forkDash, ""),
    fixtureParts.forks), query("F8", fork, { at: "top end" }), "departure"),
  "F8 off": one(twinOf("forks", [[forkDashed, forkDashed.replace(
    'y1="-25.00"', 'y1="-24.25"')]]), query("F8", fork, { at: "top end" }),
  "departure"),
  "F8 fine": one(sourceOf(twin(fineForks, [[fineLine, fineLine.replace(
    'y1="-25.000"', 'y1="-24.997"')]]), fixtureParts.forks),
  query("F8", fork, { at: "top end" }), "departure"),
  "F9 gentle": one(forkOf({ up: 40.55, down: 40.55, top: 60, bottom: 60 }),
    query("F9", fork, { measure: gentle, at: "arm 1" }), "departure"),
  "F9 steep": one(forkOf({ up: 42.80, down: 42.80, top: 47, bottom: 47 }),
    query("F9", fork, { measure: steep, at: "arm 1" }), "departure"),
  "F9 cutoff": one(forkOf({ up: 41.68, down: 41.69, top: 47, bottom: 47 }),
    query("F9", fork, { measure: steep, at: "arm 1" }), "departure"),
  "F10 inside": one(twinOf("forks", [[subjectAnd,
    'x="62.00" y="-11.74" transform="rotate(90.00 62.00 -11.74)"']]),
  query("F10", subjectConjunction, { measure:
    "lies wholly between the arms and the dashed line" }), "departure"),
  "F10 reads": one(twinOf("forks", []), query("F10",
    "8: fork conjunction and", { measure: reads }), "pass"),
  "F10 turned": one(twinOf("forks", [[subjectAnd,
    subjectAnd.replace("rotate(90.00", "rotate(80.00")]]),
  query("F10", subjectConjunction, { measure: reads }), "departure"),
  "F10 outside": one(twinOf("forks", [[subjectAnd,
    'x="59.80" y="-11.74" transform="rotate(90.00 59.80 -11.74)"']]),
  query("F10", subjectConjunction, { measure:
    "lies wholly between the arms and the dashed line" }), "departure"),
  "F11 dash": one(twinOf("relative", [[relativeDash,
    ' stroke-dasharray="8.00 3.04"']]), query("F11", "6: connector",
    { measure: "dash" }), "departure"),
  "F11 space": one(twinOf("relative", [[relativeDash,
    ' stroke-dasharray="6.53 4.00"']]), query("F11", "6: connector",
    { measure: "space" }), "departure"),
  F12: one(twinOf("relative", [['x="187.45" y="58.13"',
    'x="169.25" y="58.13"']]), query("F12", "6: connector"), "departure"),
  F13: one(twinOf("relative", [['x2="170.00" y2="50.95"',
    'x2="170.00" y2="42.72"']]), query("F13", "6: connector"), "departure"),
  "F14 height": one(twinOf("joined", []), query("F14", tall,
    { measure: height }), "pass"),
  "F14 past": one(twinOf("joined", []), query("F14", tall,
    { measure: past }), "pass"),
  "F14 second letter": one(twinOf("joined", [[
    'x1="120.00" y1="-8.07" x2="120.00"',
    'x1="130.00" y1="-8.07" x2="130.00"']]), query("F14", tall,
    { measure: height }), "no measurement"),
  "F14 compound": one(sourceOf(compound, [...fixtureParts.forks,
    { role: "modifier", word: "the", on: "subject fork" }]),
  query("F14", "13: modifier the", { measure: height }), "no measurement"),
  F15: one(sourceOf(joinedMoved, fixtureParts.joined),
    query("F15", "6: joined modifiers dashed line"), "departure"),
  "F15 solid": one(sourceOf(drawingNamed("joined").replaceAll(forkDash, ""),
    fixtureParts.joined), query("F15", "6: joined modifiers dashed line"),
  "departure"),
  F16: one(twinOf("phrase", [[figureRight, figureRight.replace("/>",
    ' stroke-dasharray="4.00 2.00"/>')]]), query("F16", only), "departure"),
  "F16 triangle": one(twinOf("phrase", [[`${figureLeft}\n${figureRight}`,
    oldTriangle], [adverb, slantedWord("75.32", "40.00", 60, "only")]]),
  query("F16", only), "departure"),
  "F8 sideways": one(twinOf("forks", [[forkDashed, forkDashed.replace(
    'x1="60.00"', 'x1="61.00"')]]), query("F8", fork, { at: "top end" }),
  "departure"),
  "F8 zero gap": one(sourceOf(drawingNamed("forks").replaceAll(forkDash,
    ' stroke-dasharray="4.00 0.00"'), fixtureParts.forks),
  query("F8", fork, { at: "top end" }), "departure"),
  "F17 on the line": one(twinOf("simple", [['x="18.18" y="-2.25"',
    'x="18.18" y="0.00"']]), query("F17", "0: level word dog"), "departure"),
  "F16 stray": one(twinOf("phrase", strayTriangle),
    query("F16", "5: adverb of a whole phrase only"), "error: triangle " +
      "with corners (194, 83), (195, 90), (190, 80) carries no word"),
  F17: one(twinOf("simple", []), query("F17", "0: level word dog"), "pass"),
  "F17 joined": one(twinOf("joined", [['x="55.00" y="15.78"',
    'x="55.00" y="14.78"']]), query("F17",
    "4: joined modifiers conjunction and"), "departure"),
  "F18 heavy": one(twinOf("simple", []), query("F18", "0: level word dog",
    { at: "line" }), "pass"),
  "F18 light": one(twinOf("simple", [['y2="36.10" stroke="black" ' +
    'stroke-width="0.75"', 'y2="36.10" stroke="black" ' +
    'stroke-width="0.80"']]), query("F18", the, { at: "slant" }),
  "departure"),
  "F19 angle": one(twinOf("complement", [[complementTop,
    'x2="84.87" y2="-10.21"']]), query("F19", "3: complement tick",
    { measure: "angle from the horizontal" }), "departure"),
  "F19 rise": one(twinOf("complement", [[complementTop,
    'x2="83.70" y2="-7.51"']]), query("F19", "3: complement tick",
    { measure: "rise above the line" }), "departure"),
  F20: one(twinOf("forks", [[">x</text>", ">(and)</text>"]]),
    query("F20", "8: fork conjunction and"), "departure"),
  "F21 before the last": one(twinOf("joined", [[turned("82.35", "26.31"),
    turned("72.50", "9.23")]]), query("F21", "2: modifier fat"),
  "departure"),
  "F21 last": one(twinOf("joined", [[turned("120.65", "15.68"),
    turned("126.69", "26.15")]]), query("F21", tall), "departure"),
  "F10 letters": one(twinOf("forks", [[subjectAnd, 'x="61.10" y="-16.50" ' +
    'transform="rotate(90.00 61.10 -16.50)"']]), query("F10",
    subjectConjunction, { measure: inside }), "pass"),
  "F10 ink": one(twinOf("forks", [[subjectAnd, 'x="60.60" y="-11.74" ' +
    'transform="rotate(90.00 60.60 -11.74)"']]), query("F10",
    subjectConjunction, { measure: inside }), "departure"),
  "F16 upright": one(twinOf("phrase", [[figureLeft, side("73.94", "24.15",
    "73.94", "53.09")]]), query("F16", only), "pass"),
  "F17 under the slant": one(twinOf("simple", [[turned("37.47", "9.19"),
    turned("34.48", "9.77")]]), query("F17", the), "departure"),
  "F8 first dash": one(sourceOf(drawingNamed("forks").replaceAll(forkDash,
    ' stroke-dasharray="1000.00 2.00"'), fixtureParts.forks),
  query("F8", fork, { at: "top end" }), "departure"),
  "F8 three lines sideways": one(twinOf("forks", [[threeDashed,
    threeDashed.replaceAll("225.98", "226.98")]]),
  query("F8", "7: fork", { at: "top end" }), "departure"),
}
