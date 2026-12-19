// The fidelity check's facts on slants, connectors and phrases (F1, the
// crossings that excuse F5, F11 to F13; F16 is in
// scripts/fidelity-figure.test.mjs), on hand-written drawings
// with known answers
// (scripts/fixtures/fidelity/relative.svg, phrase.svg), and twins each
// wrong in one respect.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { departuresOf, expectMeasure, measureTwin, pick }
  from "./fidelity-fixtures.mjs"

const big = "5: modifier big"
const connector = "6: connector"
const connectorFrom = '<line x1="146.84" y1="0.00" x2="181.48" y2="60.00"'
const dash = ' stroke-dasharray="6.53 3.04"'

describe("fidelity: the relative and the phrase written to the print", () => {
  it("departs nowhere on the relative", () => {
    // The dogs stretch is [110, 200], so the single slant belongs at
    // 155. Move the slant and its word 41 right, keeping the link fixed.
    assert.deepEqual(departuresOf(measureTwin("relative")), [])
  })
  it("departs nowhere on the phrase", () => {
    // The ran stretch is [50, 220], centered at 135. The first phrase
    // attaches at 60, so the second belongs at 210, 60 units farther
    // right than before. Both insets are 10 and the figure stays fixed.
    assert.deepEqual(departuresOf(measureTwin("phrase")), [])
  })
})

describe("fidelity F1: the angle of slants and connectors", () => {
  const slant = { fact: "F1", measure: "angle of a modifier slant",
    part: big }
  const link = { fact: "F1", measure: "angle of a connector",
    part: connector }
  it("passes at 60 degrees", () => {
    const measurements = measureTwin("relative")
    expectMeasure(measurements, slant, "pass")
    expectMeasure(measurements, link, "pass")
    assert.ok(Math.abs(pick(measurements, slant).value - 60) < 0.05)
  })
  it("departs on a bad slant beside a good connector", () => {
    const measurements = measureTwin("relative",
      [['x2="173.14" y2="31.41"', 'x2="169.75" y2="33.14"']])
    expectMeasure(measurements, slant, "departure")
    expectMeasure(measurements, link, "pass")
    assert.ok(Math.abs(pick(measurements, slant).value - 66) < 0.05)
  })
  it("departs on a bad connector beside a good slant", () => {
    const measurements = measureTwin("relative", [[connectorFrom,
      connectorFrom.replace("146.84", "136.48")]])
    expectMeasure(measurements, link, "departure")
    expectMeasure(measurements, slant, "pass")
  })
})

describe("fidelity F11: connectors are dashed", () => {
  const part = (measure) => ({ fact: "F11", measure, part: connector })
  it("passes at 0.58 on and 0.27 off", () => {
    const measurements = measureTwin("relative")
    expectMeasure(measurements, part("dash"), "pass", 0.5797)
    expectMeasure(measurements, part("space"), "pass", 0.2699)
  })
  it("departs on a wrong dash", () => {
    const measurements = measureTwin("relative",
      [[dash, ' stroke-dasharray="8.00 3.04"']])
    expectMeasure(measurements, part("dash"), "departure", 0.7102)
    expectMeasure(measurements, part("space"), "pass", 0.2699)
  })
  it("departs on a wrong space", () => {
    const measurements = measureTwin("relative",
      [[dash, ' stroke-dasharray="6.53 4.00"']])
    expectMeasure(measurements, part("space"), "departure", 0.3551)
    expectMeasure(measurements, part("dash"), "pass", 0.5797)
  })
  it("departs on a solid connector, still read as the connector", () => {
    const measurements = measureTwin("relative", [[dash, ""]])
    expectMeasure(measurements, part("dash"), "departure", null)
    expectMeasure(measurements, part("space"), "departure", null)
  })
})

describe("fidelity F12 and F13: where a connector lands", () => {
  const landing = { fact: "F12", part: connector }
  const clear = { fact: "F13", part: connector }
  it("passes landing 1.0 after the tick, 0.52 clear of its top", () => {
    const measurements = measureTwin("relative")
    expectMeasure(measurements, landing, "pass", 0.9999)
    expectMeasure(measurements, clear, "pass", 0.522)
  })
  it("departs in the band but past the word's start", () => {
    const found = expectMeasure(measureTwin("relative",
      [['x="187.45" y="58.13"', 'x="178.00" y="58.13"']]), landing,
    "departure", 0.9999)
    assert.equal(found.note, "lands past the word's first ink")
  })
  it("departs before the word but outside the band", () => {
    expectMeasure(measureTwin("relative", [[connectorFrom,
      '<line x1="149.09" y1="0.00" x2="183.73" y2="60.00"']]), landing,
    "departure", 1.1997)
  })
  it("departs where the relative starts before the tick (R04)", () => {
    const found = expectMeasure(measureTwin("relative",
      [['x="187.45" y="58.13"', 'x="169.25" y="58.13"']]), landing,
    "departure", 0.9999)
    assert.equal(found.note, "lands past the word's first ink")
  })
  it("departs 0.1 from the tick's top while the landing passes", () => {
    const measurements = measureTwin("relative",
      [['x2="170.00" y2="50.95"', 'x2="170.00" y2="42.72"']])
    expectMeasure(measurements, clear, "departure", 0.1002)
    expectMeasure(measurements, landing, "pass", 0.9999)
  })
})

describe("fidelity F5: only a dashed line excuses a late word", () => {
  const start = { fact: "F5", part: big }
  const late = [['<line x1="155.00" y1="0.00" x2="173.14" y2="31.41"',
    '<line x1="136.00" y1="0.00" x2="154.14" y2="31.41"'],
  ['x="162.56" y="9.35" transform="rotate(60.00 162.56 9.35)"',
    'x="149.19" y="19.11" transform="rotate(60.00 149.19 19.11)"']]
  it("passes 2.0 along beside the dashed connector", () => {
    const found = expectMeasure(measureTwin("relative", late), start, "pass")
    assert.ok(Math.abs(found.value - 2) < 0.05, String(found.value))
    assert.equal(found.note, "past a crossing")
  })
  it("departs beside the connector drawn solid (R07)", () => {
    expectMeasure(measureTwin("relative", [...late, [dash, ""]]), start,
      "departure")
  })
})
