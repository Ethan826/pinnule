// An appositive's parentheses, for the fidelity check (scripts/fidelity.mjs,
// G0-R28, R15). An appositive written on a fork has two curves, one each
// side of its fork, each bowed outward and spanning the fork's height. One
// written on its noun's line has its parentheses in text (C22): one "("
// before it and one ")" after it, in its word's group. A curve or a
// parenthesis that belongs to no appositive, or one missing, is an error.

import { nameOfText } from "./fidelity-frames.mjs"
import { touchTolerance } from "./fidelity-geometry.mjs"

const edgesOf = (fork) => {
  const xs = [fork.point.x, ...fork.tines.flatMap((tine) =>
    [tine.left, tine.right])]
  return { left: Math.min(...xs), right: Math.max(...xs),
    top: fork.tines[0].y, bottom: fork.tines.at(-1).y }
}

/** Whether a curve is the fork's parenthesis on a side: beside it, within
 * a tall letter, bowed away from it, and spanning its height. */
const besides = ({ from, control, to }, edges, side, tall) => {
  const [inner, outer] = side === "left"
    ? [Math.max(from.x, to.x), Math.min(from.x, to.x)]
    : [Math.min(from.x, to.x), Math.max(from.x, to.x)]
  const sign = side === "left" ? -1 : 1
  const off = sign * (inner - edges[side])
  return off >= -touchTolerance && off <= tall &&
    sign * (control.x - outer) > 0 &&
    Math.min(from.y, to.y) <= edges.top + touchTolerance &&
    Math.max(from.y, to.y) >= edges.bottom - touchTolerance
}

const curveErrors = (scene) => {
  const errors = []
  const used = new Set()
  for (const fork of scene.forks.filter((one) => one.of === "appositive")) {
    const edges = edgesOf(fork)
    for (const side of ["left", "right"]) {
      const found = scene.curves.filter((stroke) => !used.has(stroke) &&
        besides(stroke.curve, edges, side, scene.units.tall))
      if (found.length !== 1) {
        errors.push(`appositive fork at (${fork.point.x}, ${fork.point.y}) ` +
          `has ${found.length} curves on its ${side}, not one`)
      }
      for (const stroke of found) used.add(stroke)
    }
  }
  return [...errors, ...scene.curves.filter((stroke) => !used.has(stroke))
    .map(({ curve: { from, to } }) => `curve from (${from.x}, ${from.y}) ` +
      `to (${to.x}, ${to.y}) stands by no appositive fork`)]
}

/** Each parenthesis of a group, as [frame's place, character's place]. */
const parenthesesOf = (group, character) => group.frames.flatMap(
  (frame, index) => [...frame.content].flatMap((one, at) =>
    one === character ? [[index, at]] : []))
const before = ([frame, at], [otherFrame, otherAt]) =>
  frame < otherFrame || (frame === otherFrame && at < otherAt)

const textErrors = (scene, groups, words) => {
  const onForks = new Set(scene.forks.filter((fork) =>
    fork.of === "appositive").flatMap((fork) => fork.tines))
  return groups.flatMap((group) => {
    const [opens, closes] = ["(", ")"].map((one) =>
      parenthesesOf(group, one))
    const appositive = words.find((word) => word.group === group &&
      word.part?.of === "appositive" && !onForks.has(word.line))
    if (appositive === undefined) {
      const head = group.frames[0]
      return opens.length + closes.length === 0 ? []
        : [`${nameOfText(head)}: parentheses round "${head.word}", ` +
          "no appositive"]
    }
    const { frame } = appositive
    const index = group.frames.indexOf(frame)
    const start = [index, frame.content.indexOf(frame.word)]
    const end = [index, start[1] + frame.word.length - 1]
    const placed = opens.length === 1 && closes.length === 1 &&
      before(opens[0], start) && before(end, closes[0])
    return placed ? [] : [`${nameOfText(frame)}: appositive "${frame.word}"` +
      ' needs one "(" before it and one ")" after it']
  })
}

/** An error for each appositive's parenthesis missing or misplaced, and
 * each curve or parenthesis that belongs to no appositive. */
export const parenthesisErrors = (scene, groups, words) =>
  [...curveErrors(scene), ...textErrors(scene, groups, words)]
