// Broken copies of the fidelity checker (G0-R03, R16), each killed by a
// named case: one mutant for every measure of F1 to F21, and for each fix
// of the reviews' findings that changes what a fact sees (F16 redefined,
// G0-R26, R30, R31, R36 to R40; the refusals of G0-R27, R28, R32, R33 and
// R41 are in scripts/fidelity-gate-mutants.test.mjs). A case names the
// fact, its measure where it has two, the part and the verdict the checker
// gives; the mutant is killed when it gives that part another outcome (a
// verdict, no measurement, or an error), and the message names all three.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { measureDrawing } from "./fidelity.mjs"
import { cases } from "./fidelity-mutant-cases.mjs"
import { mutantOf, outcomeOf } from "./fidelity-fixtures.mjs"

const lines = "fidelity-facts-lines.mjs"
const shapes = "fidelity-facts-shapes.mjs"
const words = "fidelity-facts-words.mjs"

/** [name, module, from, to, case]. */
const mutants = [
  ["a slant's angle not measured", shapes,
    '"angle of a modifier slant", slant, chainDegrees(slant.chain)',
    '"angle of a modifier slant", slant, 60', "F1 slant"],
  ["a connector's angle not measured", shapes,
    '"angle of a connector", item, chainDegrees(item.chain)',
    '"angle of a connector", item, 60', "F1 connector"],
  ["a rise measured from the line's center", lines,
    "upperEdge(marker.line) - marker.top.y", "marker.line.y - marker.top.y",
    "F2"],
  ["a divider's rise not measured", lines,
    '"F3", "rise above the line", divider,',
    '"F3", "rise above the line", divider, 0.6 ||', "F3 rise"],
  ["a drop measured from the line's center", lines,
    "divider.bottom.y - lowerEdge(divider.line)",
    "divider.bottom.y - divider.line.y", "F3 drop"],
  ["a word centered on its whole line", words,
    "(group.stretch.from + group.stretch.to) / 2",
    "(group.line.left + group.line.right) / 2", "F4"],
  ["every late word excused", words,
    "excuse: crossed(context, slant, start, length)", "excuse: true", "F5"],
  ["a solid line excuses a late word (R07)", words,
    "].filter((segment) => segment.stroke.dash !== null),", "],",
    "F5 solid"],
  ["the slant left measured from the word's start", words,
    "along(slant.chain, start, lastInk(slant.frame))",
    "along(slant.chain, start, firstInk(slant.frame))", "F6"],
  ["a tail measured along the slant (R17)", words,
    "inTall(context, slant.chain.bottom.y - slant.chain.objectLine.y)",
    "inTall(context, (slant.chain.bottom.y - slant.chain.objectLine.y) / " +
      "Math.sin(Math.PI / 3))", "F7"],
  ["a dashed line's top end not measured", lines,
    "distance(top, fork.top)", "distance(top, top)", "F8"],
  ["a solid dashed line passes (R06)", lines,
    "const solid = solidNote(fork.dashed.stroke)", "const solid = {}",
    "F8 solid"],
  ["a dashed line found only near its corners (R09)",
    "fidelity-attach.mjs", "off <= reach &&", "off <= 0.6 &&", "F8 off"],
  ["exactly allows 0.02 at any precision (R16)", "fidelity-measure.mjs",
    "units.rounding / scale", "0.02 / scale", "F8 fine"],
  ["arms not measured", lines,
    "degreesFromLevel(minus(arm.corner, fork.point)),", "47,", "F9 gentle"],
  ["the fork's kinds swapped", lines, "const kind = gentle ?",
    "const kind = !gentle ?", "F9 steep"],
  ["the 7.0 cutoff allows 0.04 (R15, R19)", lines,
    "context.units.lastUnit", "context.units.rounding * 2", "F9 cutoff"],
  ["a conjunction inside wherever it stands", shapes,
    "item, insideFork(item.fork, item.frame)),", "item, true),",
    "F10 inside"],
  ["opening forks read downward", shapes, '"opens" ? -90 : 90',
    '"opens" ? 90 : 90', "F10 reads"],
  ["a turned text read only at its own angle (R09)", "fidelity-frames.mjs",
    "export const turnReach = 30", "export const turnReach = 1",
    "F10 turned"],
  ["a conjunction found only inside its fork (R23)", "fidelity-attach.mjs",
    "export const conjunctionReach = 1", "export const conjunctionReach = 0",
    "F10 outside"],
  ["the dash not measured", shapes, "inTall(context, dash[0])", "0.58",
    "F11 dash"],
  ["the space not measured", shapes, "inTall(context, dash[1])", "0.27",
    "F11 space"],
  ["a landing past the relative passes (R04)", shapes,
    ': landing < word ? {} : { fails: "lands past the word\'s first ink" }',
    ": {}", "F12"],
  ["the clearance not measured", shapes,
    "clear === null ? null : inTall(context, clear)",
    "clear === null ? null : 0.5", "F13"],
  ["the height taken at the divider's top (R13)", words,
    "heightOver(last.frame, divider.bottom)",
    "heightOver(last.frame, divider.top)", "F14 height"],
  ["the start measured from the divider's top", words,
    "along(last.chain, divider.bottom, firstInk(last.frame))",
    "along(last.chain, divider.top, firstInk(last.frame))", "F14 past"],
  ["F14 on any letter (R12)", words,
    "frame.direction.x > 0 && low <= frame.ink.letters[0].end",
    "frame.direction.x > 0", "F14 second letter"],
  ["F14 on a compound subject (R12)", words,
    "slant.chain.hang.line === divider.line && subjects.has(slant.part.on)",
    "slant.chain.hang.line === divider.line", "F14 compound"],
  ["the dashed line's depth not measured", lines,
    "inTall(context, item.dashed.y - lowerEdge(item.line)),", "1.5,", "F15"],
  ["a solid joined dashed line passes (R06)", lines,
    "solidNote(item.dashed.segment.stroke))),", "{})),", "F15 solid"],
  ["a figure drawn dashed passes (R26)", "fidelity-figures.mjs",
    "hang.sides.every((side) => side.stroke.dash === null) &&", "", "F16"],
  ["a closed triangle passes, the old reading (R26)", "fidelity-figures.mjs",
    'if (hang.kind !== "figure" ||',
    'if (hang.kind === "triangle") return true\n  if (hang.kind !== ' +
      '"figure" ||', "F16 triangle"],
  ["a dashed line found only upright (G0-R26)", "fidelity-attach.mjs",
    "segment.from)) <= dashedLean).map(", "segment.from)) <= 0).map(",
    "F8 sideways"],
  ["a zero-gap pattern read as dashed (G0-R31)", "fidelity-drawing.mjs",
    "stroke.dash[1] > 0 && ", "", "F8 zero gap"],
  ["a first dash as long as the stroke read as dashed (G0-R37)",
    "fidelity-drawing.mjs",
    "stroke.dash[1] > 0 && stroke.dash[0] < paintedLength(stroke)",
    "stroke.dash[1] > 0", "F8 first dash"],
  ["a fork's middle lines found at its dashed line, the old reading " +
    "(G0-R36)", "fidelity-attach.mjs",
  "const middle = lines.filter((line) => isMiddle(line,",
  "const middle = lines.filter((line) => [line.left, line.right].some(" +
    "(x) => distanceToSegment({ x, y: line.y }, dashed) <= " +
    "touchTolerance) && isMiddle(line,", "F8 three lines sideways"],
  ["a slanted word read only above its slant, the old reading (G0-R38)",
    "fidelity-scene.mjs",
    "return reach <= standingReach * units.tall ? reach : null",
    "return reach <= standingReach * units.tall && middle.y < " +
      "segment.from.y + (segment.to.y - segment.from.y) * (middle.x - " +
      "segment.from.x) / (segment.to.x - segment.from.x) ? reach : null",
    "F17 under the slant"],
  ["an upright side of a figure fits no role (G0-R39)",
    "fidelity-figures.mjs",
    "export const uprightSides = (uprights, wordChains) => uprights",
    "export const uprightSides = (uprights, wordChains) => []",
    "F16 upright"],
  ["a conjunction judged by its whole ink box (G0-R40)",
    "fidelity-frames.mjs", "frame.ink.letters.flatMap((letter) =>",
    "[frame.ink].flatMap((letter) =>", "F10 letters"],
  ["a conjunction's ink may touch the strokes' ink (G0-R40)", shapes,
    "distanceToLine(corner, segment) >= segment.stroke.width / 2))",
    "distanceToLine(corner, segment) >= 0))", "F10 ink"],
  ["a word at its line's center on no line (G0-R30)", "fidelity-scene.mjs",
    "return within && gap <= levelReach",
    "return within && gap > 0 && gap <= levelReach", "F17 on the line"],
  ["a triangle that carries nothing is ignored (R08)",
    "fidelity-attach.mjs", "scene.triangles.filter((one) => !wordChains",
    "scene.triangles.filter((one) => false && !wordChains", "F16 stray"],
  ["the gap measured from the line's center", words,
    "(line.y - line.width / 2 - frame.origin.y)", "(line.y - frame.origin.y)",
    "F17"],
  ["the dashed line's conjunctions unmeasured (R10)", words,
    "...context.joinedConjunctions.map(", "...[].map(", "F17 joined"],
  ["heavy lines held to the light weight", lines,
    'heavy ? "heavy line" : "light line"', '"light line"', "F18 heavy"],
  ["a slant's weight not measured", lines,
    'segment.stroke.width, false, index === 0 ? "slant"',
    '0.75, false, index === 0 ? "slant"', "F18 light"],
  ["the complement tick's angle not measured", lines,
    "degreesFromLevel(minus(tick.top, tick.bottom))", "50", "F19 angle"],
  ["the complement tick's rise not measured", lines,
    '"F19", "rise above the line", tick,',
    '"F19", "rise above the line", tick, 0.8 ||', "F19 rise"],
  ["any conjunction drawn as listed", shapes,
    '(item.part.understood ? "x" : item.part.word)', "item.frame.content",
    "F20"],
  ["the joined words' kinds swapped", words,
    'slant.part.joined === "last"', 'slant.part.joined !== "last"',
    "F21 before the last"],
  ["the last joined word not measured", words,
    "slant, inTall(context, along(slant.chain, slantStart(slant.chain),",
    "slant, 1.0 || inTall(context, along(slant.chain, " +
      "slantStart(slant.chain),", "F21 last"],
  ["a level word's role ignored (R05)", "fidelity-match.mjs",
    "(markersBefore[of] ?? []).includes(one.kind)).length",
    "(markersBefore[of] ?? []).includes(one.kind)).length * 0", "F4 role"],
]

describe("fidelity gate: a broken checker, each fact", () => {
  for (const [name, module, from, to, label] of mutants) {
    it(`is caught: ${name} (${label})`, async () => {
      const { run, query, outcome } = cases[label]
      const named = `${query.fact} ${query.measure ?? ""} on ${query.part}` +
        `${query.at ? ` at ${query.at}` : ""}`
      assert.equal(outcomeOf(() => run(measureDrawing), query), outcome,
        `the checker: ${named}`)
      const mutant = (await mutantOf({ module, from, to })).measureDrawing
      assert.notEqual(outcomeOf(() => run(mutant), query), outcome,
        `mutant "${name}" not caught: ${named} still ${outcome}`)
    })
  }
})
