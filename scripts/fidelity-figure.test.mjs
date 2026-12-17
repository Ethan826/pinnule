// The fidelity check's F16, as the owner redefined it (R26): an adverb of
// a whole phrase hangs from the figure the Key prints under the corner of
// its phrase (p. 43 s. 8, p. 49 s. 12), two light solid lines meeting
// below the object's line, one from the preposition's slant above the
// corner, one from the object's line right of it; the adverb's slant
// starts where they meet. On scripts/fixtures/fidelity/phrase.svg, drawn
// in the proportions of p. 43 s. 8, and twins each wrong in one respect;
// a side may stand upright (G0-R39).

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { expectMeasure, measureTwin, slantedWord, textAt }
  from "./fidelity-fixtures.mjs"

const hangs = { fact: "F16", part: "5: adverb of a whole phrase only" }
const side = (x1, y1, x2, y2) => `<line x1="${x1}" y1="${y1}" x2="${x2}" ` +
  `y2="${y2}" stroke="black" stroke-width="0.75"/>`
const left = side("72.12", "20.99", "73.94", "53.09")
const right = side("95.34", "30.00", "73.94", "53.09")
const adverb = `${side("73.94", "53.09", "95.53", "90.49")}\n` +
  textAt("80.92", "61.42", "only", "60.00")
const adverbAt = (x, y, degrees) => [adverb, slantedWord(x, y, degrees,
  "only")]
const oldTriangle = [side("77.32", "30.00", "72.32", "35.00"),
  side("72.32", "35.00", "75.32", "40.00"),
  side("75.32", "40.00", "77.32", "30.00")].join("\n")
const figureAs = (markup) => [`${left}\n${right}`, markup]

describe("fidelity F16: an adverb of a phrase hangs from its figure", () => {
  it("passes on the Key's figure (p. 43 s. 8)", () => {
    expectMeasure(measureTwin("phrase"), hangs, "pass", true)
  })
  it("passes with the left line upright, a divider still one (G0-R39)",
    () => {
      const measurements = measureTwin("phrase", [[left,
        side("73.94", "24.15", "73.94", "53.09")]])
      expectMeasure(measurements, hangs, "pass", true)
      expectMeasure(measurements, { fact: "F3", part: "1: subject divider",
        measure: "rise above the line" }, "pass")
    })
  it("errs on an upright line from the slant ending short of the adverb",
    () => {
      assert.throws(() => measureTwin("phrase", [[left,
        side("73.94", "24.15", "73.94", "45.00")]]),
      /line 8 from \(73.94, 24.15\) to \(73.94, 45\) fits no role/)
    })
  it("departs with the slant at the top of the left line", () => {
    expectMeasure(measureTwin("phrase", [adverbAt("72.12", "20.99", 70)]),
      hangs, "departure", false)
  })
  it("departs with the slant at the top of the right line (G0-R29)", () => {
    expectMeasure(measureTwin("phrase", [adverbAt("95.34", "30.00", 60)]),
      hangs, "departure", false)
  })
  it("departs with the left line starting at the corner", () => {
    expectMeasure(measureTwin("phrase", [[left,
      side("77.32", "30.00", "73.94", "53.09")]]), hangs, "departure", false)
  })
  it("departs with the right line missing", () => {
    expectMeasure(measureTwin("phrase", [[`${right}\n`, ""]]), hangs,
      "departure", false)
  })
  it("departs on today's plain slant from the corner", () => {
    expectMeasure(measureTwin("phrase", [[`${left}\n${right}\n`, ""],
      adverbAt("77.32", "30.00", 70)]), hangs, "departure", false)
  })
  it("departs on a closed triangle, its point on the corner", () => {
    expectMeasure(measureTwin("phrase", [figureAs(oldTriangle),
      adverbAt("75.32", "40.00", 60)]), hangs, "departure", false)
  })
  it("departs on the slant at a side corner of a triangle (G0-R29)", () => {
    expectMeasure(measureTwin("phrase", [figureAs(oldTriangle),
      adverbAt("72.32", "35.00", 60)]), hangs, "departure", false)
  })
  it("departs on a figure drawn with a dashed line", () => {
    expectMeasure(measureTwin("phrase", [[right, right.replace("/>",
      ' stroke-dasharray="4.00 2.00"/>')]]), hangs, "departure", false)
  })
  it("errs on a triangle that carries no word (R08)", () => {
    assert.throws(() => measureTwin("phrase", [["</svg>", [
      side("190.00", "80.00", "194.00", "83.00"),
      side("194.00", "83.00", "195.00", "90.00"),
      side("195.00", "90.00", "190.00", "80.00"), "</svg>"].join("\n")]]),
    /triangle with corners \(194, 83\), \(195, 90\), \(190, 80\) carries/)
  })
  it("errs on the figure's lines with no adverb on them", () => {
    assert.throws(() => measureTwin("phrase", [[`\n${adverb}`, ""]]),
      /line 8 from \(72.12, 20.99\) to \(73.94, 53.09\) fits no role/)
  })
})
