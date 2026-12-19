// The fidelity check's facts on ticks, dividers, stretches, slants, tails,
// gaps and weights (F2 to F7, F17 to F19), on hand-written drawings with
// known answers (scripts/fixtures/fidelity/simple.svg, complement.svg),
// and twins each wrong in one respect. Lengths in tall letters: 11.264
// user units at 16 to the em.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { departuresOf, expectMeasure, measureTwin, pick }
  from "./fidelity-fixtures.mjs"

const tick = { fact: "F2", part: "4: object tick" }
const rise = { fact: "F3", measure: "rise above the line",
  part: "2: subject divider" }
const drop = { fact: "F3", measure: "drop below the line",
  part: "2: subject divider" }
const tickEnd = 'x2="120.00" y2="-9.42"'
const theSlant = '<line x1="30.00" y1="0.00" x2="50.84" y2="36.10"'
const theText = 'x="37.47" y="9.19" transform="rotate(60.00 37.47 9.19)"'
const theAt = (x, y) => `x="${x}" y="${y}" transform="rotate(60.00 ${x} ${y})"`
const slantTo = (x1, x2, y2) =>
  `<line x1="${x1}" y1="0.00" x2="${x2}" y2="${y2}"`
const the = { part: "1: modifier The" }
const mainLine = 'x2="200.00" y2="0.00" stroke="black" stroke-width="1.50"'
const slantWidth = 'y2="36.10" stroke="black" stroke-width="0.75"'

describe("fidelity: the drawings written to the print", () => {
  it("depart nowhere", () => {
    for (const name of ["simple", "complement"]) {
      assert.deepEqual(departuresOf(measureTwin(name)), [], name)
    }
  })
})

describe("fidelity F2: the object tick's rise", () => {
  it("passes at 0.77 and at each bound, and departs just outside", () => {
    expectMeasure(measureTwin("simple"), tick, "pass", 0.7697)
    const at = (y) =>
      measureTwin("simple", [[tickEnd, `x2="120.00" y2="${y}"`]])
    expectMeasure(at("-6.49"), tick, "departure", 0.5096)
    expectMeasure(at("-6.50"), tick, "pass", 0.5105)
    expectMeasure(at("-11.67"), tick, "pass", 0.9695)
    expectMeasure(at("-11.68"), tick, "departure", 0.9703)
  })
})

describe("fidelity F3: the subject divider's rise and drop", () => {
  const top = (y) => measureTwin("simple", [['y1="-8.07"', `y1="${y}"`]])
  const bottom = (y) => measureTwin("simple", [['y2="8.07"', `y2="${y}"`]])
  it("departs on a bad rise beside a good drop, at each bound", () => {
    for (const [y, verdict] of [["-6.60", "departure"], ["-6.61", "pass"],
      ["-9.42", "pass"], ["-9.43", "departure"]]) {
      expectMeasure(top(y), rise, verdict)
      expectMeasure(top(y), drop, "pass", 0.6499)
    }
  })
  it("departs on a bad drop beside a good rise, at each bound", () => {
    for (const [y, verdict] of [["6.60", "departure"], ["6.61", "pass"],
      ["9.42", "pass"], ["9.43", "departure"]]) {
      expectMeasure(bottom(y), drop, verdict)
      expectMeasure(bottom(y), rise, "pass", 0.6499)
    }
  })
})

describe("fidelity F4: a word centered on its stretch", () => {
  const chased = { fact: "F4", part: "3: level word chased" }
  const moved = ['x="69.42"', 'x="79.42"']
  it("passes on its stretch's center", () => {
    expectMeasure(measureTwin("simple"), chased, "pass", 0.0004)
  })
  it("departs centered on the whole line, right of its stretch", () => {
    const tickAt = ['x1="120.00" y1="0.00" x2="120.00"',
      'x1="125.00" y1="0.00" x2="125.00"']
    expectMeasure(measureTwin("simple", [moved, tickAt]), chased,
      "departure", 0.6662)
  })
  it("departs centered on the whole line, left of its stretch", () => {
    const tickAt = ['x1="120.00" y1="0.00" x2="120.00"',
      'x1="160.00" y1="0.00" x2="160.00"']
    expectMeasure(measureTwin("simple", [moved, tickAt]), chased,
      "departure", -0.8874)
  })
  it("takes each word's stretch from its role, not its place (R05)", () => {
    const measurements = measureTwin("complement", [
      ['x="12.35" y="-2.25"', 'x="57.35" y="-2.25"'],
      ['x="65.52" y="-2.25"', 'x="20.52" y="-2.25"']])
    const bob = expectMeasure(measurements,
      { fact: "F4", part: "0: level word Bob" }, "departure")
    const is = expectMeasure(measurements,
      { fact: "F4", part: "2: level word is" }, "departure")
    assert.ok(bob.value > 3.9 && is.value < -3.9, `${bob.value} ${is.value}`)
  })
})

describe("fidelity F5: where a modifier's word starts on its slant", () => {
  const start = { fact: "F5", ...the }
  it("passes at 1.0 tall letters", () => {
    expectMeasure(measureTwin("simple"), start, "pass", 0.9996)
  })
  it("passes late where the divider crosses the space before it", () => {
    const found = expectMeasure(measureTwin("simple", [
      [theSlant, slantTo("50.00", "76.47", "45.85")],
      [theText, theAt("63.10", "18.95")]]), start, "pass")
    assert.ok(found.value > 1.99 && found.value < 2.01, String(found.value))
    assert.equal(found.note, "past a crossing")
  })
  it("departs late where no line crosses", () => {
    const found = expectMeasure(measureTwin("simple", [
      [theSlant, slantTo("8.00", "34.47", "45.85")],
      [theText, theAt("21.10", "18.95")]]), start, "departure")
    assert.ok(found.value > 1.99 && found.value < 2.01, String(found.value))
  })
  it("departs early even where the divider crosses", () => {
    expectMeasure(measureTwin("simple", [
      [theSlant, slantTo("50.00", "68.02", "31.22")],
      [theText, theAt("54.66", "4.32")]]), start, "departure", 0.5005)
  })
})

describe("fidelity F6: the slant left after a modifier's word", () => {
  const left = { fact: "F6", ...the }
  it("passes at 0.46 tall letters", () => {
    expectMeasure(measureTwin("simple"), left, "pass", 0.4608)
  })
  it("departs on a slant ending too far past the word", () => {
    const found = expectMeasure(measureTwin("simple", [[theSlant,
      slantTo("30.00", "53.88", "41.36")]]), left, "departure")
    assert.ok(found.value > 0.95 && found.value < 1.05, String(found.value))
  })
  it("departs on a slant ending before the word ends", () => {
    const found = expectMeasure(measureTwin("simple", [[theSlant,
      slantTo("30.00", "47.12", "29.66")]]), left, "departure")
    assert.ok(found.value < -0.15 && found.value > -0.25, String(found.value))
  })
})

describe("fidelity F7: a preposition's tail past its object's line", () => {
  const tail = { fact: "F7", part: "6: preposition in" }
  const end = 'x2="111.55" y2="37.32"'
  const to = (x, y) => measureTwin("simple", [[end, `x2="${x}" y2="${y}"`]])
  it("passes at 0.65 tall letters", () => {
    expectMeasure(measureTwin("simple"), tail, "pass", 0.6499)
  })
  it("departs with no tail", () => {
    expectMeasure(to("107.32", "30.00"), tail, "departure", 0)
  })
  it("departs with too long a tail", () => {
    expectMeasure(to("113.82", "41.26"), tail, "departure", 0.9996)
  })
  it("departs 0.42 deep, though 0.485 along the slant (G0-R17)", () => {
    const found = expectMeasure(to("110.05", "34.73"), tail, "departure",
      0.4199)
    const along = found.value / Math.sin(Math.PI / 3)
    assert.ok(along > 0.48 && along < 0.49, String(along))
  })
})

describe("fidelity F17: the gap from the line's edge to the letters", () => {
  const dog = { fact: "F17", part: "0: level word dog" }
  it("passes at 3/32 em on a heavy line and on a slant", () => {
    const measurements = measureTwin("simple")
    expectMeasure(measurements, dog, "pass", 0.09375)
    expectMeasure(measurements, { fact: "F17", ...the }, "pass", 0.0937)
  })
  it("departs when the line is heavier and the word stays put", () => {
    expectMeasure(measureTwin("simple", [[mainLine,
      mainLine.replace("1.50", "2.00")]]), dog, "departure", 0.078125)
  })
  it("departs when a slanted word stands too near its slant", () => {
    expectMeasure(measureTwin("simple", [[theText, theAt("37.04", "9.44")]]),
      { fact: "F17", ...the }, "departure", 0.0625)
  })
})

describe("fidelity F18: line weights by role", () => {
  const heavy = { fact: "F18", part: "0: level word dog", at: "line" }
  const light = { fact: "F18", ...the, at: "slant" }
  const divider = { fact: "F18", part: "2: subject divider" }
  it("passes at 1.5 and 0.75 sixteenths of an em", () => {
    const measurements = measureTwin("simple")
    expectMeasure(measurements, heavy, "pass", 1.5)
    expectMeasure(measurements, light, "pass", 0.75)
    expectMeasure(measurements, divider, "pass", 1.5)
  })
  it("departs on each weight wrong", () => {
    expectMeasure(measureTwin("simple", [[mainLine,
      mainLine.replace("1.50", "1.40")]]), heavy, "departure", 1.4)
    expectMeasure(measureTwin("simple", [[slantWidth,
      slantWidth.replace("0.75", "0.80")]]), light, "departure", 0.8)
    expectMeasure(measureTwin("simple", [['y2="8.07" stroke="black" ' +
      'stroke-width="1.50"', 'y2="8.07" stroke="black" stroke-width="1.00"']]),
    divider, "departure", 1)
  })
  it("departs on both when the two weights are swapped", () => {
    const measurements = measureTwin("simple", [
      [mainLine, mainLine.replace("1.50", "0.75")],
      [slantWidth, slantWidth.replace("0.75", "1.50")]])
    expectMeasure(measurements, heavy, "departure", 0.75)
    expectMeasure(measurements, light, "departure", 1.5)
  })
})

describe("fidelity F19: the complement tick", () => {
  const angle = { fact: "F19", measure: "angle from the horizontal",
    part: "3: complement tick" }
  const height = { fact: "F19", measure: "rise above the line",
    part: "3: complement tick" }
  const top = 'x2="81.43" y2="-10.21"'
  it("passes at 50 degrees and 0.84 tall letters", () => {
    const measurements = measureTwin("complement")
    expectMeasure(measurements, angle, "pass")
    expectMeasure(measurements, height, "pass", 0.8398)
    assert.ok(Math.abs(pick(measurements, angle).value - 50) < 0.05)
  })
  it("departs on the angle alone", () => {
    const measurements = measureTwin("complement",
      [[top, 'x2="84.87" y2="-10.21"']])
    expectMeasure(measurements, angle, "departure")
    expectMeasure(measurements, height, "pass", 0.8398)
  })
  it("departs on the rise alone", () => {
    const measurements = measureTwin("complement",
      [[top, 'x2="83.70" y2="-7.51"']])
    expectMeasure(measurements, angle, "pass")
    expectMeasure(measurements, height, "departure", 0.6001)
  })
})
