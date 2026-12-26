// The fidelity check's facts on forks (F8 to F10, F20), on hand-written
// drawings with known answers (scripts/fixtures/fidelity/forks.svg and the
// fork drawn by `forkDrawing` below), and twins each wrong in one respect;
// with how far the check still finds a fork drawn wrong (R20), and F10
// judged letter by letter, clear of the strokes' ink (G0-R40).

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { measureDrawing } from "./fidelity.mjs"
import { forkPointsOf, segmentsOf } from "./fidelity-strokes.mjs"
import { departuresOf, drawingNamed, expectMeasure, fixtureParts, glyphs,
  measureFork, measureTwin, measurementsOf, mutantOf, targets, twin }
  from "./fidelity-fixtures.mjs"

const dashed = '<line x1="60.00" y1="-25.00" x2="60.00" y2="25.00"'
const subjectAnd = 'x="60.80" y="-11.74" ' +
  'transform="rotate(90.00 60.80 -11.74)"'
const fork = "0: fork"
const conjunction = "1: fork conjunction and"
const inside = "lies wholly between the arms and the dashed line"
const reads = "reads upward where the fork opens, downward where it closes"
const dash = ' stroke-dasharray="4.00 2.00"'
const gentle = "angle of an arm, fork up to 7.4 tall letters high"
const steep = "angle of an arm, fork above 7.4 tall letters high"
const arm = (measure, at) => ({ fact: "F9", measure, part: fork, at })
const end = (at) => ({ fact: "F8", part: fork, at })

describe("fidelity: closing arms that start behind the line end", () => {
  const point = (x, y) => ({ x, y })
  const corner = point(10, 0)
  const apex = point(20, 10)
  const forkWith = (start, read = forkPointsOf) => read(segmentsOf([
    { width: 2, segments: [{ from: point(0, 0), to: corner }] },
    { width: 2, segments: [{ from: point(0, 20), to: point(10, 20) }] },
    { width: 1, segments: [{ from: start, to: apex }] },
    { width: 1, segments: [{ from: point(10, 20), to: apex }] },
  ].map((stroke, index) => ({ ...stroke, index }))))
  const corners = (start, read) => forkWith(start, read).map((group) =>
    group.arms.map((joint) => joint.corner))
  const cases = [
    ["measures the tine ends for an arm through its corner",
      point(9.5, -0.5), [[corner, point(10, 20)]],
      "joined(end, start) || startsInside(arm, start, tine, end)",
      "joined(end, start)"],
    ["rejects a start more than half the tine width from its center",
      point(8.9, -1.1), [],
      "distanceToSegment(start, line) <= line.stroke.width / 2", "true"],
    ["rejects an arm inside the stroke that misses the end by over 0.25",
      point(9.5, -0.1), [],
      "distanceToSegment(end, arm) <= joinTolerance", "true"],
  ]
  for (const [name, start, expected, from, to] of cases) {
    const check = (read) => assert.deepEqual(corners(start, read), expected)
    it(name, () => check(forkPointsOf))
    it(`detects a broken reader that no longer ${name}`, async () => {
      const module = "fidelity-strokes.mjs"
      const mutant = await mutantOf({ module, from, to }, module)
      assert.throws(() => check(mutant.forkPointsOf),
        { code: "ERR_ASSERTION" })
    })
  }
})

describe("fidelity: the forks drawn as printed", () => {
  it("depart nowhere", () => {
    assert.deepEqual(departuresOf(measureTwin("forks")), [])
  })
})

describe("fidelity F8: a fork's dashed line ends on its corners", () => {
  it("passes on the corners exactly", () => {
    expectMeasure(measureTwin("forks"), end("top end"), "pass", 0)
  })
  it("departs with either end three units of the last decimal off", () => {
    const top = measureTwin("forks", [[dashed, dashed.replace('y1="-25.00"',
      'y1="-24.97"')]])
    expectMeasure(top, end("top end"), "departure")
    expectMeasure(top, end("bottom end"), "pass")
    const bottom = measureTwin("forks", [[dashed, dashed.replace(
      'y2="25.00"', 'y2="25.03"')]])
    expectMeasure(bottom, end("bottom end"), "departure")
    expectMeasure(bottom, end("top end"), "pass")
  })
  it("allows two units of the last decimal printed, at three (R16)", () => {
    const fine = drawingNamed("forks").replace(/(\d\.\d\d)(?=[" ,)\s])/g,
      "$10")
    const line = '<line x1="60.000" y1="-25.000" x2="60.000" y2="25.000"'
    const moved = (y) => measureDrawing(twin(fine, [[line,
      line.replace('y1="-25.000"', `y1="${y}"`)]]), fixtureParts.forks,
    glyphs, targets)
    expectMeasure(moved("-25.001"), end("top end"), "pass")
    expectMeasure(moved("-24.997"), end("top end"), "departure")
  })
  it("finds a dashed line an end of which is 0.75 off (R09)", () => {
    expectMeasure(measureTwin("forks", [[dashed, dashed.replace(
      'y1="-25.00"', 'y1="-24.25"')]]), end("top end"), "departure", 0.0666)
  })
  it("departs on a dashed line drawn solid, still found (R06)", () => {
    const solid = drawingNamed("forks").replaceAll(dash, "")
    const measurements = measureDrawing(solid, fixtureParts.forks, glyphs,
      targets)
    for (const [part, at] of [[fork, "top end"], [fork, "bottom end"],
      ["7: fork", "top end"]]) {
      const found = expectMeasure(measurements, { fact: "F8", part, at },
        "departure", 0)
      assert.equal(found.note, "drawn solid, not dashed")
    }
  })
})

describe("fidelity F9: fork arms by the fork's height", () => {
  // At 25 units per em, d is 17.60 high. The cutoff is 130.24
  // and two-decimal coordinates allow one more hundredth.
  const boundary = (read) => {
    const measure = (drawing, parts, outlines, limits) => read(
      drawing.replaceAll('font-size="16.00"', 'font-size="25.00"')
        .replace('viewBox="-20 -70 260 140"', 'viewBox="-20 -100 260 200"'),
      parts, outlines, limits)
    const verdicts = (down) => measurementsOf(
      measureFork({ up: 65.12, down, top: 47, bottom: 47 }, measure),
      "F9", fork).map(({ verdict }) => verdict)
    assert.deepEqual(verdicts(65.12), ["pass", "pass"], "exact cutoff")
    assert.deepEqual(verdicts(65.13), ["pass", "pass"], "one printed unit")
    assert.deepEqual(verdicts(65.14), ["departure", "departure"],
      "two printed units")
  }
  it("includes exactly 7.4 tall letters and one printed unit",
    () => boundary(measureDrawing))
  const defects = [
    ["the old cutoff", "gentleForkHeight = 7.4", "gentleForkHeight = 7.0",
      /exact cutoff/],
    ["a strict cutoff", "height <=", "height <", /one printed unit/],
    ["no printed-unit tolerance", "context.units.lastUnit", "0",
      /one printed unit/],
  ]
  for (const [name, from, to, message] of defects) {
    it(`detects ${name}`, async () => {
      const mutant = await mutantOf({ module: "fidelity-facts-lines.mjs",
        from, to })
      assert.throws(() => boundary(mutant.measureDrawing), message)
    })
  }
  it("departs at 47 degrees on a fork 7.6 high", () => {
    expectMeasure(measureFork({ up: 42.80, down: 42.80, top: 47,
      bottom: 47 }), arm(steep, "arm 1"), "departure")
  })
  it("departs at 60 degrees on a fork 7.2 high", () => {
    expectMeasure(measureFork({ up: 40.55, down: 40.55, top: 60,
      bottom: 60 }), arm(gentle, "arm 1"), "departure")
  })
  it("passes at 47 degrees at the printed cutoff, 83.36", () => {
    const measurements = measureFork({ up: 41.68, down: 41.68, top: 47,
      bottom: 47 })
    expectMeasure(measurements, arm(gentle, "arm 1"), "pass")
    expectMeasure(measurements, arm(gentle, "arm 2"), "pass")
  })
  it("departs at 47 degrees on a fork 83.37 high, just above (R19)", () => {
    const measurements = measureFork({ up: 41.68, down: 41.69, top: 47,
      bottom: 47 })
    expectMeasure(measurements, arm(steep, "arm 1"), "departure")
    expectMeasure(measurements, arm(steep, "arm 2"), "departure")
  })
  it("departs on one bad arm of two", () => {
    const measurements = measureFork({ up: 25, down: 25, top: 47,
      bottom: 40 })
    expectMeasure(measurements, arm(gentle, "arm 1"), "pass")
    expectMeasure(measurements, arm(gentle, "arm 2"), "departure")
  })
})

describe("fidelity F10: a fork's conjunction", () => {
  const query = (measure, part = conjunction) =>
    ({ fact: "F10", measure, part })
  it("passes inside each kind of fork, reading its way", () => {
    const measurements = measureTwin("forks")
    for (const part of [conjunction, "8: fork conjunction and",
      "9: fork conjunction and"]) {
      expectMeasure(measurements, query(inside, part), "pass", true)
      expectMeasure(measurements, query(reads, part), "pass", true)
    }
  })
  it("departs reversed though inside", () => {
    const measurements = measureTwin("forks", [[subjectAnd,
      'x="71.80" y="11.74" transform="rotate(-90.00 71.80 11.74)"']])
    expectMeasure(measurements, query(reads), "departure", false)
    expectMeasure(measurements, query(inside), "pass", true)
  })
  it("departs partly outside the arms with its origin inside", () => {
    const measurements = measureTwin("forks", [[subjectAnd,
      'x="62.00" y="-11.74" transform="rotate(90.00 62.00 -11.74)"']])
    expectMeasure(measurements, query(inside), "departure", false)
    expectMeasure(measurements, query(reads), "pass", true)
  })
  it("passes with each letter inside, its whole box across an arm (G0-R40)",
    () => {
      const measurements = measureTwin("forks", [[subjectAnd,
        'x="61.10" y="-16.50" transform="rotate(90.00 61.10 -16.50)"']])
      expectMeasure(measurements, query(inside), "pass", true)
      expectMeasure(measurements, query(reads), "pass", true)
    })
  it("departs with a letter's ink on the dashed line's (G0-R40)", () => {
    const measurements = measureTwin("forks", [[subjectAnd,
      'x="60.60" y="-11.74" transform="rotate(90.00 60.60 -11.74)"']])
    expectMeasure(measurements, query(inside), "departure", false)
  })
  it("still finds a conjunction turned to 80 degrees (R09)", () => {
    const measurements = measureTwin("forks", [[subjectAnd,
      subjectAnd.replace("rotate(90.00", "rotate(80.00")]])
    expectMeasure(measurements, query(reads), "departure", false)
    assert.equal(measurementsOf(measurements, "F10", conjunction).length, 2)
  })
  it("departs just outside its fork, still found (R23)", () => {
    const measurements = measureTwin("forks", [[subjectAnd,
      'x="59.80" y="-11.74" transform="rotate(90.00 59.80 -11.74)"']])
    expectMeasure(measurements, query(inside), "departure", false)
    expectMeasure(measurements, query(reads), "pass", true)
  })
  it("errs more than a tall letter outside every fork (R23)", () => {
    assert.throws(() => measureTwin("forks", [[subjectAnd,
      'x="45.00" y="-11.74" transform="rotate(90.00 45.00 -11.74)"']]),
    /text "and" at \(45, -11\.74\) in no fork/)
  })
})

describe("fidelity F20: an understood conjunction is drawn x", () => {
  const drawn = (part) => ({ fact: "F20", part })
  it("departs on an understood one drawn (and)", () => {
    expectMeasure(measureTwin("forks", [[">x</text>", ">(and)</text>"]]),
      drawn("8: fork conjunction and"), "departure", false)
    expectMeasure(measureTwin("joined", [[">x</text>", ">(and)</text>"]]),
      drawn("4: joined modifiers conjunction and"), "departure", false)
  })
  it("departs on a spoken one drawn x", () => {
    const spoken = 'ligatures: none">and</text>\n</svg>'
    expectMeasure(measureTwin("forks", [[spoken,
      spoken.replace(">and<", ">x<")]]), drawn("9: fork conjunction and"),
    "departure", false)
  })
})
