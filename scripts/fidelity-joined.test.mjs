// The fidelity check's facts on joined modifiers and the subject divider
// (F14, F15, F17 on the dashed line, F21), on hand-written drawings with
// known answers (scripts/fixtures/fidelity/joined.svg, forks.svg), and twins
// each wrong in one respect. A tall letter is 11.264 user units, an
// x-height 6.48.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { measureDrawing } from "./fidelity.mjs"
import { departuresOf, drawingNamed, expectMeasure, fixtureParts, glyphs,
  measureTwin, measurementsOf, targets, textAt, twin }
  from "./fidelity-fixtures.mjs"

const tall = "3: modifier tall"
const height = { fact: "F14", part: tall,
  measure: "height up the letter, from its base (0) to its x-height (1)" }
const past = { fact: "F14", part: tall, measure:
  "start of the word past the divider's lower end, along the slant" }
const lowerEnd = (y) => measureTwin("joined", [['x2="120.00" y2="8.07"',
  `x2="120.00" y2="${y}"`]])
const tallText =
  'x="120.65" y="15.68" transform="rotate(60.00 120.65 15.68)"'

describe("fidelity: the joined modifiers drawn as printed", () => {
  // Keep F14's last slant at 109.43 beside the divider at 120.
  // With the first at 30, start the line at 30 - (120 - 109.43)
  // = 19.43. Both insets are 10.57, and the word moves right by
  // half of 19.43 (9.715), from 45.90 to 55.62 at two decimal places.
  it("departs nowhere", () => {
    assert.deepEqual(departuresOf(measureTwin("joined")), [])
  })
})

describe("fidelity F14: the last modifier beside the subject divider", () => {
  it("passes with the lower end half an x-height up, 0.66 past", () => {
    const measurements = measureTwin("joined")
    expectMeasure(measurements, height, "pass", 0.5003)
    expectMeasure(measurements, past, "pass", 0.6637)
  })
  it("measures the lower end itself: moving it alone moves the height " +
    "(R13), just above the x-height", () => {
    expectMeasure(lowerEnd("0.94"), height, "departure", 1.0504)
  })
  it("departs with the lower end just below the base", () => {
    expectMeasure(lowerEnd("15.20"), height, "departure", -0.0499)
  })
  it("makes no measurement where the divider meets the second letter " +
    "(R12)", () => {
    const measurements = measureTwin("joined", [[
      'x1="120.00" y1="-8.07" x2="120.00"', 'x1="130.00" y1="-8.07" ' +
        'x2="130.00"']])
    assert.deepEqual(measurementsOf(measurements, "F14", tall), [])
  })
  it("makes no measurement on a compound subject's modifier (R12)", () => {
    const source = twin(drawingNamed("forks"), [["</svg>",
      '<line x1="120.00" y1="0.00" x2="140.84" y2="36.10" stroke="black" ' +
      `stroke-width="0.75"/>\n${textAt("127.47", "9.19", "the", "60.00")}` +
      "\n</svg>"]])
    const measurements = measureDrawing(source, [...fixtureParts.forks,
      { role: "modifier", word: "the", on: "subject fork" }], glyphs, targets)
    assert.deepEqual(measurementsOf(measurements, "F14", "13: modifier the"),
      [])
    assert.equal(measurementsOf(measurements, "F5", "13: modifier the")
      .length, 1)
  })
  it("departs at the right height when the word starts too far past", () => {
    const measurements = measureTwin("joined", [[tallText,
      'x="121.70" y="17.50" transform="rotate(60.00 121.70 17.50)"']])
    expectMeasure(measurements, height, "pass", 0.5004)
    expectMeasure(measurements, past, "departure", 0.8502)
  })
})

describe("fidelity F15: the joined modifiers' dashed line", () => {
  const depth = (part) => ({ fact: "F15", part })
  const subject = depth("6: joined modifiers dashed line")
  const verb = depth("12: joined modifiers dashed line")
  const moved = (pairs) => pairs.reduce((text, [from, to]) =>
    text.replaceAll(`"${from}"`, `"${to}"`), drawingNamed("joined"))
  const measureMoved = (pairs) => measureDrawing(moved(pairs),
    fixtureParts.joined, glyphs, targets)
  it("passes at 1.5 tall letters", () => {
    expectMeasure(measureTwin("joined"), subject, "pass", 1.5004)
  })
  it("departs above the band beside one at the right depth", () => {
    const measurements = measureMoved([["17.65", "15.39"],
      ["40.19", "38.89"], ["75.19", "73.89"], ["119.62", "118.32"],
      ["15.78", "13.52"]])
    expectMeasure(measurements, subject, "departure", 1.2997)
    expectMeasure(measurements, verb, "pass", 1.5012)
  })
  it("departs below the band beside one at the right depth", () => {
    const measurements = measureMoved([["17.65", "21.03"],
      ["40.19", "42.14"], ["75.19", "77.14"], ["119.62", "121.57"],
      ["15.78", "19.16"]])
    expectMeasure(measurements, subject, "departure", 1.8004)
    expectMeasure(measurements, verb, "pass", 1.5012)
  })
  it("departs on a dashed line drawn solid, still found (R06)", () => {
    const solid = drawingNamed("joined").replaceAll(
      ' stroke-dasharray="4.00 2.00"', "")
    const measurements = measureDrawing(solid, fixtureParts.joined, glyphs,
      targets)
    for (const part of [subject, verb]) {
      const found = expectMeasure(measurements, part, "departure")
      assert.equal(found.note, "drawn solid, not dashed")
    }
  })
})

describe("fidelity F17: a conjunction on the dashed line (R18)", () => {
  const x = { fact: "F17", part: "4: joined modifiers conjunction and" }
  it("passes 3/32 em above the dashed line's edge", () => {
    expectMeasure(measureTwin("joined"), x, "pass", 0.0934)
  })
  it("departs a unit higher", () => {
    expectMeasure(measureTwin("joined", [['x="55.00" y="15.78"',
      'x="55.00" y="14.78"']]), x, "departure", 0.1559)
  })
})

describe("fidelity F21: where joined modifiers' words start", () => {
  const start = (part) => ({ fact: "F21", part })
  const fat = start("2: modifier fat")
  it("passes at 2.75 before the last and 1.68 for the last", () => {
    const measurements = measureTwin("joined")
    expectMeasure(measurements, fat, "pass")
    expectMeasure(measurements, start(tall), "pass")
  })
  it("departs on a last word placed where the others belong", () => {
    expectMeasure(measureTwin("joined", [[tallText,
      'x="126.69" y="26.15" transform="rotate(60.00 126.69 26.15)"']]),
    start(tall), "departure")
  })
  it("departs on an earlier word placed where the last belongs", () => {
    expectMeasure(measureTwin("joined", [[
      'x="82.35" y="26.31" transform="rotate(60.00 82.35 26.31)"',
      'x="72.50" y="9.23" transform="rotate(60.00 72.50 9.23)"']]),
    fat, "departure")
  })
})
