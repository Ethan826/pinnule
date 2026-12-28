// The fidelity check reads a slant as joined to a level stroke by a joint
// on it or by the stroke's end on it, below its top (G4b ruling 3;
// scripts/fidelity-joins.mjs), on the hand-written joined modifiers
// (scripts/fixtures/fidelity/joined.svg) and twins of them: every slant
// split at the dashed line, as before; the last slant of each group one
// stroke through it, as the print draws it; and twins each wrong in one
// respect. A tall letter is 11.264 user units.

import assert from "node:assert/strict"
import { describe, it } from "node:test"
import * as checker from "./fidelity.mjs"
import * as joining from "./fidelity-joins.mjs"
import { joinedNames, nearAsRead, nearEnds } from
  "./fidelity-joins-cases.mjs"
import { splitKeys, unbrokenKeys, withoutF21 } from
  "./fidelity-joins-keys.mjs"
import { drawingOf } from "./fidelity-drawing.mjs"
import { sceneOf } from "./fidelity-scene.mjs"
import { matched } from "./fidelity-match.mjs"
import { drawingNamed, expectMeasure, fixtureParts, glyphs, mutantOf,
  targets, twin } from "./fidelity-fixtures.mjs"

const light = ' stroke="black" stroke-width="0.75"/>'
const line = (x1, y1, x2, y2) =>
  `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}"${light}`
const tallSplit = `${line("109.43", "0.00", "119.62", "17.65")}\n` +
  line("119.62", "17.65", "131.01", "37.38")
const farSplit = `${line("175.00", "0.00", "185.20", "17.66")}\n` +
  line("185.20", "17.66", "191.83", "29.15")
const fastSplit = `${line("150.00", "0.00", "160.20", "17.66")}\n` +
  line("160.20", "17.66", "179.09", "50.38")
const fastInThree = [line("150.00", "0.00", "160.20", "17.66"),
  line("160.20", "17.66", "160.40", "18.01"),
  line("160.40", "18.01", "179.09", "50.38")].join("\n")
const ranDashed = '<line x1="160.20" y1="17.66" x2="185.20" y2="17.66"'
const dash = ' stroke-dasharray="4.00 2.00"'

/** Each group's last slant drawn as one stroke through its dashed line. */
const split = drawingNamed("joined")
const unbroken = twin(split, [[tallSplit,
  line("109.43", "0.00", "131.01", "37.38")],
[farSplit, line("175.00", "0.00", "191.83", "29.15")]])
const unbrokenWith = (edits) => twin(unbroken, edits)
const endAt = (x) => unbrokenWith([[ranDashed,
  ranDashed.replace('x2="185.20"', `x2="${x}"`)]])
const inThree = twin(unbroken, [[fastSplit, fastInThree]])
const splitInThree = twin(split, [[fastSplit, fastInThree]])
/** A solid level stroke between two unbroken slants, as a leg might be,
 * the conjunction moved off it. */
const legLike = unbrokenWith([[fastSplit,
  line("150.00", "0.00", "179.09", "50.38")],
[`${ranDashed}${light.replace("/>", `${dash}/>`)}`, `${ranDashed}${light}`],
['<text x="165.00" y="15.79"', '<text x="165.00" y="35.79"']])
const parts = fixtureParts.joined

/** The matched scene of a drawing, through the checker given. */
const matchedOf = (source, listed = parts) =>
  matched(sceneOf(drawingOf(source), glyphs), listed)
/** What a run says: "no error", or the error it raises. */
const errorOf = (run) => {
  try {
    run()
    return "no error"
  } catch (error) {
    return error.message
  }
}
const measuring = (source) => (module) => errorOf(() =>
  module.measureDrawing(source, parts, glyphs, targets))
const groupsOf = (source) => matchedOf(source).joinedDashes.map((one) =>
  ({ on: one.on,
    members: one.members.map((slant) => slant.frame.content).sort() }))
/** Every measurement's key, sorted as text, each as often as measured. */
const keysOf = (source, module = checker) => module.measureDrawing(source,
  parts, glyphs, targets).map((one) =>
  `${one.fact} | ${one.measure} | ${one.part} | ${one.at}`).sort()
const bothGroups = [{ on: "dogs", members: ["big", "fat", "tall"] },
  { on: "ran", members: ["far", "fast"] }]
const listedGaps = (gaps) => parts.map((part) =>
  part.role === "joined modifiers dashed line" && part.on === "dogs"
    ? { ...part, gaps } : part)
const ranMissing = "part 12: joined modifiers dashed line is not drawn"
const legRefused = "from (160.2, 17.66) to (185.2, 17.66) fits no role"

describe("fidelity: joined modifiers with an unbroken last slant", () => {
  it("finds a group of three and one of two, every slant split", () => {
    assert.deepEqual(groupsOf(split), bothGroups)
  })
  it("finds the same members when each last slant is unbroken", () => {
    assert.deepEqual(groupsOf(unbroken), bothGroups)
  })
  it("counts the gaps of an unbroken group: two listed for three slants " +
    "pass, one does not", () => {
    assert.equal(errorOf(() => matchedOf(unbroken, listedGaps(2))),
      "no error")
    assert.match(errorOf(() => matchedOf(unbroken, listedGaps(1))),
      /joined modifiers on dogs: gaps not as listed/)
  })
  it("measures every key of both twins, each as often as listed", () => {
    assert.deepEqual(keysOf(split), splitKeys)
    assert.deepEqual(keysOf(unbroken), unbrokenKeys)
  })
  it("catches a checker that drops every F21 measurement", async () => {
    const mutant = await mutantOf(withoutF21)
    assert.deepEqual(keysOf(unbroken), unbrokenKeys)
    assert.notDeepEqual(keysOf(unbroken, mutant), unbrokenKeys)
    assert.notDeepEqual(keysOf(split, mutant), splitKeys)
  })
  it("loses only the lower strokes of the unbroken slants' measurements",
    () => {
      const [before, after] = [keysOf(split), keysOf(unbroken)]
      assert.deepEqual(before.filter((key) => !after.includes(key)), [
        "F18 | light line | 10: modifier far | slant 2",
        "F18 | light line | 3: modifier tall | slant 2",
      ])
      assert.deepEqual(after.filter((key) => !before.includes(key)), [])
    })
  it("marks every member joined", () => {
    const marks = matchedOf(unbroken).slants.map((slant) =>
      `${slant.frame.content} ${slant.chain.joined}`).sort()
    assert.deepEqual(marks, ["big true", "far true", "fast true",
      "fat true", "tall true"])
  })
  it("counts a slant with three strokes, two joints on the line, once",
    () => {
      assert.deepEqual(groupsOf(inThree), bothGroups)
    })
})

describe("fidelity: where a dashed line's end may lie on the last slant",
  () => {
    it("reads an end 0.58 from the slant, inside the tolerance", () => {
      assert.equal(errorOf(() => matchedOf(endAt("185.87"))), "no error")
    })
    it("does not read an end 0.63 from it, outside", () => {
      assert.ok(errorOf(() => matchedOf(endAt("185.92")))
        .includes(ranMissing))
    })
  })

describe("fidelity: what a level stroke joining slants is", () => {
  it("is no dashed line between two unbroken slants, as a leg is not", () => {
    assert.ok(errorOf(() => matchedOf(legLike)).includes(legRefused))
  })
  it("still finds a join line drawn solid, which F15 reports", () => {
    const measurements = checker.measureDrawing(unbroken.replaceAll(dash, ""),
      parts, glyphs, targets)
    for (const part of ["6: joined modifiers dashed line",
      "12: joined modifiers dashed line"]) {
      const found = expectMeasure(measurements, { fact: "F15", part },
        "departure")
      assert.equal(found.note, "drawn solid, not dashed")
    }
  })
})

describe("fidelity: the slants a stroke joins", () => {
  it("returns each once, with whether a joint is on it, and neither a " +
    "slant whose top it meets nor one whose extension it meets", () => {
    assert.equal(joinedNames(joining), "broken true, through false")
  })
  it("reads an end on the slant just below its top, not one on its line " +
    "0.34 past its lower end, one 0.03 past it, and not one 0.06 past it",
  () => {
    assert.equal(nearEnds(joining), nearAsRead)
  })
})

const main = "fidelity.mjs"
const joins = "fidelity-joins.mjs"

/** [name, module, from, to, entry module, run, what the real check says,
 * which the mutant must not say]. A run through the checker is an error
 * text, read for the words given; a run of slantsJoinedTo is the whole
 * list of names, which a mutant that adds a slant to it changes, so it is
 * compared whole. */
const mutants = [
  ["every reader on joints alone, the reading of today", joins,
    "return joint || endOn(chain, segment) ?", "return joint ?", main,
    measuring(unbroken), "no error"],
  ["finding the line on joints alone", "fidelity-scene.mjs",
    "joinsAGroup(slantsJoinedTo(segment, chains))",
    "joinsAGroup(slantsJoinedTo(segment, chains).filter((one) => one.joint))",
    main, measuring(unbroken), "no error"],
  ["marking the slants on joints alone", "fidelity-attach.mjs",
    "slantsJoinedTo(dashed.segment, [chain]).length > 0",
    "slantsJoinedTo(dashed.segment, [chain]).some((one) => one.joint)",
    main, measuring(unbroken), "no error"],
  ["counting the gaps on joints alone", "fidelity-match.mjs",
    "const joined = slantsJoinedTo(dashed.segment, chains)",
    "const joined = slantsJoinedTo(dashed.segment, chains).filter((one) => " +
      "one.joint)", main, measuring(unbroken), "no error"],
  ["a slant with a joint and an end on the line counted twice", joins,
    "return joint || endOn(chain, segment) ? [{ chain, joint }] : []",
    "return [...(joint ? [{ chain, joint }] : []), ...(endOn(chain, " +
      "segment) ? [{ chain, joint: false }] : [])]", main,
    measuring(split), "no error"],
  ["a slant counted once for each joint on the line", joins,
    "return joint || endOn(chain, segment) ? [{ chain, joint }] : []",
    "return chain.joints.filter((point) => meets(point, segment))" +
      ".map(() => ({ chain, joint: true }))", main,
    measuring(splitInThree), "no error"],
  ["a wider tolerance", joins,
    "distanceToLine(point, line) <= touchTolerance",
    "distanceToLine(point, line) <= 2 * touchTolerance", main,
    measuring(endAt("185.92")), ranMissing],
  ["an end read near the slant's endless line", joins,
    "foot <= reach + joinTolerance", "true", joins,
    joinedNames, "broken true, through false"],
  ["an end at the slant's top read as a join", joins,
    "foot > joinTolerance &&", "true &&", joins, joinedNames,
    "broken true, through false"],
  ["an end past the lower end read within the touch tolerance", joins,
    "foot <= reach + joinTolerance", "foot <= reach + touchTolerance", joins,
    nearEnds, nearAsRead],
  ["no end past the lower end read at all", joins,
    "foot <= reach + joinTolerance", "foot <= reach", joins,
    nearEnds, nearAsRead],
  ["an end below the top read by its height past the touch tolerance",
    joins, "foot > joinTolerance &&",
    "point.y > chain.top.y + touchTolerance &&", joins, nearEnds, nearAsRead],
  ["the reading the review found: nearness to the strokes, height past the " +
    "top", joins,
    "[segment.from, segment.to].some((end) => onSlant(end, chain))",
    "[segment.from, segment.to].some((end) => chain.segments.some((part) " +
      "=> meets(end, part)) && end.y > chain.top.y + touchTolerance)", joins,
    nearEnds, nearAsRead],
  ["a stroke between unbroken slants read as a dashed line", joins,
    "joined.length >= 2 && joined.some((one) => one.joint)",
    "joined.length >= 2", main, measuring(legLike), legRefused],
]

describe("fidelity: a broken reading of joins, each caught", () => {
  for (const [name, module, from, to, entry, run, said] of mutants) {
    it(`is caught: ${name}`, async () => {
      const whole = entry !== main
      const says = (text) => whole ? text === said : text.includes(said)
      const real = whole ? joining : checker
      assert.ok(says(run(real)), `the check: ${run(real)}`)
      const mutant = await mutantOf({ module, from, to }, entry)
      const mutantSays = run(mutant)
      assert.ok(!says(mutantSays),
        `mutant "${name}" not caught: it says ${mutantSays}`)
    })
  }
})
