// Parts drawn off in what a fact measures, which the fidelity check must
// still find and measure as departures (R23): a fork's dashed line with an
// end moved sideways (F8, G0-R26), with its middle lines kept (G0-R36, on
// fresh C19 and C23 too), a word standing at or below its line or slant
// (F17, G0-R30, G0-R38), and a dashed line whose pattern paints it solid
// (F5, F8, F11, F15, G0-R31, G0-R37). On the hand-written drawings in
// scripts/fixtures/fidelity/ and twins each wrong in one respect.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { drawingNamed, expectMeasure, fixtureParts, glyphs, measureTwin,
  readJson, targets } from "./fidelity-fixtures.mjs"
import { measureDrawing, paths, render } from "./fidelity.mjs"

const forkDashed = '<line x1="60.00" y1="-25.00" x2="60.00" y2="25.00" ' +
  'stroke="black" stroke-width="0.75" stroke-dasharray="4.00 2.00"'
const ends = (at) => ({ fact: "F8", part: "0: fork", at })

describe("fidelity F8: a dashed line with an end moved sideways", () => {
  it("departs at that end and passes at the other (G0-R26)", () => {
    const measurements = measureTwin("forks", [[forkDashed,
      forkDashed.replace('x1="60.00"', 'x1="61.00"')]])
    expectMeasure(measurements, ends("top end"), "departure", 1 / 11.264)
    expectMeasure(measurements, ends("bottom end"), "pass", 0)
  })
  it("departs with both ends a tall letter to the right", () => {
    const measurements = measureTwin("forks", [[forkDashed, forkDashed
      .replace('x1="60.00"', 'x1="71.26"')
      .replace('x2="60.00"', 'x2="71.26"')]])
    expectMeasure(measurements, ends("top end"), "departure")
    expectMeasure(measurements, ends("bottom end"), "departure")
  })
})

const keysOf = (measurements) => measurements.map((one) =>
  [one.fact, one.measure, one.part, one.at].join(" | ")).sort()
const shifted = (number, by) => (Number(number) + by)
  .toFixed(number.split(".")[1]?.length ?? 0)

/** The drawing with every upright dashed line moved `by` to the right. */
const forkDashesMoved = (source, by) => source.replace(new RegExp(
  '<line x1="([-\\d.]+)" y1="([-\\d.]+)" x2="([-\\d.]+)" ' +
  '(y2="[-\\d.]+"[^>]*stroke-dasharray)', "g"), (whole, x1, y1, x2, rest) =>
  x1 !== x2 ? whole : `<line x1="${shifted(x1, by)}" y1="${y1}" ` +
    `x2="${shifted(x2, by)}" ${rest}`)

describe("fidelity F8: a fork of three or four lines, its dashed line " +
  "moved sideways (G0-R36)", () => {
  const ofThree = (at) => ({ fact: "F8", part: "7: fork", at })
  for (const by of [1, 11.26]) {
    it(`departs at both ends, ${by} to the right, the middle line kept`,
      () => {
        const moved = forkDashesMoved(drawingNamed("forks"), by)
        assert.notEqual(moved, drawingNamed("forks"))
        const measurements = measureDrawing(moved, fixtureParts.forks, glyphs,
          targets)
        expectMeasure(measurements, ofThree("top end"), "departure",
          by / 11.264)
        expectMeasure(measurements, ofThree("bottom end"), "departure",
          by / 11.264)
        assert.deepEqual(keysOf(measurements), keysOf(measureTwin("forks")))
      })
  }
  const sentences = readJson(paths.parts).sentences
  for (const id of ["C19", "C23"]) {
    it(`measures every fork of fresh ${id} with its dashed lines moved`,
      () => {
        const { analysis, parts } = sentences.find((one) => one.id === id)
        const fresh = render(analysis)
        const moved = forkDashesMoved(fresh, 1)
        assert.notEqual(moved, fresh)
        const measurements = measureDrawing(moved, parts, glyphs, targets)
        assert.deepEqual(keysOf(measurements),
          keysOf(measureDrawing(fresh, parts, glyphs, targets)))
        const ends = measurements.filter((one) => one.fact === "F8")
        assert.ok(ends.length >= 2 && ends.every((one) =>
          one.verdict === "departure"), `${id}: ${ends.length} F8 ends`)
      })
  }
})

describe("fidelity F17: a slanted word at or below its slant (G0-R38)",
  () => {
    const gap = { fact: "F17", part: "1: modifier The" }
    const theAt = (x, y) => [['x="37.47" y="9.19" transform="rotate(60.00 ' +
      '37.47 9.19)"', `x="${x}" y="${y}" transform="rotate(60.00 ${x} ${y})"`]]
    it("departs with its base under the slant's center", () => {
      expectMeasure(measureTwin("simple", theAt("34.48", "9.77")), gap,
        "departure", -0.0862)
    })
    it("departs with its base on the slant's center", () => {
      expectMeasure(measureTwin("simple", theAt("35.35", "9.27")), gap,
        "departure", -0.375 / 16)
    })
    it("errs on a word more than a tall letter under its slant", () => {
      assert.throws(() => measureTwin("simple", theAt("24.96", "15.27")),
        /text "The" at \(24.96, 15.27\) on no slant/)
    })
  })

describe("fidelity F17: a word at or below its line (G0-R30)", () => {
  const gap = { fact: "F17", part: "0: level word dog" }
  const dogAt = (y) => [['x="18.18" y="-2.25"', `x="18.18" y="${y}"`]]
  it("departs with its base on the line's center", () => {
    expectMeasure(measureTwin("simple", dogAt("0.00")), gap, "departure",
      -0.75 / 16)
  })
  it("departs with its base below the line, within a tall letter", () => {
    expectMeasure(measureTwin("simple", dogAt("10.00")), gap, "departure",
      -10.75 / 16)
  })
  it("errs on a word more than a tall letter above any line", () => {
    assert.throws(() => measureTwin("simple", dogAt("-12.50")),
      /text "dog" at \(18.18, -12.5\) on no line/)
  })
})

describe("fidelity: a dash pattern that paints a solid line (G0-R31)", () => {
  const zeroGap = (source, pattern) => source.replaceAll(
    `stroke-dasharray="${pattern}"`, `stroke-dasharray="${pattern
      .split(" ")[0]} 0.00"`)
  const measured = (name, pattern) => measureDrawing(zeroGap(
    drawingNamed(name), pattern), fixtureParts[name], glyphs, targets)
  it("departs on a fork's dashed line (F8)", () => {
    const found = expectMeasure(measured("forks", "4.00 2.00"),
      ends("top end"), "departure", 0)
    assert.equal(found.note, "drawn solid, not dashed")
  })
  it("departs on the joined modifiers' dashed line (F15)", () => {
    const found = expectMeasure(measured("joined", "4.00 2.00"),
      { fact: "F15", part: "6: joined modifiers dashed line" }, "departure")
    assert.equal(found.note, "drawn solid, not dashed")
  })
  it("departs on a connector (F11), which excuses no late word (F5)", () => {
    expectMeasure(measured("relative", "6.53 3.04"), { fact: "F11",
      measure: "dash", part: "6: connector" }, "departure", null)
    const late = [['<line x1="155.00" y1="0.00" x2="173.14" y2="31.41"',
      '<line x1="136.00" y1="0.00" x2="154.14" y2="31.41"'],
    ['x="162.56" y="9.35" transform="rotate(60.00 162.56 9.35)"',
      'x="149.19" y="19.11" transform="rotate(60.00 149.19 19.11)"'],
    ['stroke-dasharray="6.53 3.04"', 'stroke-dasharray="6.53 0.00"']]
    const found = expectMeasure(measureTwin("relative", late),
      { fact: "F5", part: "5: modifier big" }, "departure")
    assert.equal(found.note, null)
  })
  const firstDash = (name, pattern, to) => measureDrawing(drawingNamed(name)
    .replaceAll(`stroke-dasharray="${pattern}"`, `stroke-dasharray="${to}"`),
  fixtureParts[name], glyphs, targets)
  it("departs where the first dash outruns the stroke (G0-R37)", () => {
    const fork = expectMeasure(firstDash("forks", "4.00 2.00",
      "1000.00 2.00"), ends("top end"), "departure", 0)
    assert.equal(fork.note, "drawn solid, not dashed")
    const joined = expectMeasure(firstDash("joined", "4.00 2.00",
      "1000.00 2.00"), { fact: "F15", part: "6: joined modifiers dashed line" },
    "departure")
    assert.equal(joined.note, "drawn solid, not dashed")
    expectMeasure(firstDash("relative", "6.53 3.04", "1000.00 3.04"),
      { fact: "F11", measure: "dash", part: "6: connector" }, "departure",
      null)
  })
  it("reads a gap that shows only just before the stroke's end", () => {
    const at = (pattern) => measureTwin("forks", [[forkDashed,
      forkDashed.replace("4.00 2.00", pattern)]])
    expectMeasure(at("49.99 2.00"), ends("top end"), "pass", 0)
    assert.equal(expectMeasure(at("50.00 2.00"), ends("top end"),
      "departure", 0).note, "drawn solid, not dashed")
  })
  it("errs on a pattern that paints nothing or a negative length", () => {
    for (const [pattern, message] of [["0.00 2.00", /paints nothing/],
      ["4.00 -2.00", /is not two lengths|negative/]]) {
      assert.throws(() => measureTwin("forks", [[forkDashed,
        forkDashed.replace("4.00 2.00", pattern)]]), message)
    }
  })
})
