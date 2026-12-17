// A drawing as a scene of shapes, for the fidelity check
// (scripts/fidelity.mjs). It reads only the drawn texts and strokes: each
// text is put on the line it stands on, and each stroke is sorted by how
// it stands to the texts and to the other strokes, each fork's dashed line
// first. A stroke or text that fits no shape, a stroke drawn twice or
// along another, and a text the viewBox leaves out are errors that name
// them.

import { FidelityError } from "./fidelity-svg.mjs"
import { inView } from "./fidelity-drawing.mjs"
import { frameOf, inkCorners, nameOfText, nearLevel, nearUpright, pointIn,
  turnBetween, turnReach } from "./fidelity-frames.mjs"
import { distanceToSegment, minus, touchTolerance }
  from "./fidelity-geometry.mjs"
import { unitsAt } from "./fidelity-glyphs.mjs"
import { chainsOf, forkPointsOf, lineOf, overlapsOf, segmentsOf,
  trianglesOf } from "./fidelity-strokes.mjs"
import { attached, forkReach, withDashedLines }
  from "./fidelity-attach.mjs"

/** How far a slanted text's baseline may stand from its slant, above or
 * below, in tall letters: a word at or under its slant is still on it, and
 * F17 measures the gap as a departure (G0-R38), as for level words. */
export const standingReach = 1

/** How far a level text's baseline may stand from the line it stands on,
 * above or below, in tall letters: a word at or under its line is still
 * on it, and F17 measures the gap as a departure (G0-R30). */
export const levelReach = 1

const fail = (message) => { throw new FidelityError(message) }

/** An error naming each text whose ink the viewBox leaves out (G0-R32). */
const checkTextsInView = (view, frames, slack) => {
  const outside = frames.filter((frame) => !inkCorners(frame).every(
    (corner) => inView(view, corner, slack)))
    .map((frame) => `${nameOfText(frame)} lies outside the viewBox`)
  if (outside.length > 0) fail(outside.join("; "))
}

const sizeOf = (texts) => {
  const sizes = [...new Set(texts.map((text) => text.size))]
  if (sizes.length !== 1) fail(`font sizes ${sizes.join(", ")}, not one`)
  return sizes[0]
}

const nearest = (candidates, measure) => candidates
  .map((candidate) => ({ candidate, value: measure(candidate) }))
  .filter(({ value }) => value !== null)
  .sort((a, b) => a.value - b.value)[0]?.candidate

const standOn = (frame, lines, units) => nearest(lines, (line) => {
  const center = frame.origin.x + (frame.ink.start + frame.ink.end) / 2
  const gap = Math.abs(line.y - frame.origin.y)
  const within = center >= line.left - touchTolerance &&
    center <= line.right + touchTolerance
  return within && gap <= levelReach * units.tall ? gap : null
})

/** Whether a text runs along a segment, either way, within the turn reach:
 * a word is carried only by a slant it runs along, never by a stroke its
 * ink happens to cross. */
const runsAlong = (frame, segment) => {
  const along = minus(segment.to, segment.from)
  const degrees = Math.atan2(along.y, along.x) * 180 / Math.PI
  return turnBetween(frame.angle, degrees) <= turnReach ||
    turnBetween(frame.angle, degrees + 180) <= turnReach
}

/** The nearest slant a text runs along, on either side of it, within the
 * standing reach (G0-R38). */
const carrierOf = (frame, segments, units) => nearest(segments.filter(
  (segment) => runsAlong(frame, segment)), (segment) => {
  const middle = pointIn(frame, (frame.ink.start + frame.ink.end) / 2, 0)
  const reach = distanceToSegment(middle, segment)
  return reach <= standingReach * units.tall ? reach : null
})

const jointsOn = (segment, chains) => chains.flatMap((chain) => chain.joints)
  .filter((joint) => distanceToSegment(joint, segment) <= touchTolerance)

/** The box between a fork's point and its corners, `reach` wider on every
 * side, as its dashed line may stand that far off (forkReach, R20). */
const forkBox = ({ point, arms }, reach) => {
  const xs = [point.x, ...arms.map((arm) => arm.corner.x)]
  const ys = arms.map((arm) => arm.corner.y)
  return { left: Math.min(...xs) - reach, right: Math.max(...xs) + reach,
    top: Math.min(...ys) - reach, bottom: Math.max(...ys) + reach }
}
const inBox = (box, point) => point.x >= box.left && point.x <= box.right &&
  point.y >= box.top && point.y <= box.bottom

/** Whether a text is carried by a slant it runs along, within the reach. */
const carried = (frame, slants, units) =>
  carrierOf(frame, slants, units) !== undefined

/** How a text stands, read from its rotation and where it stands, so that
 * a text turned up to `turnReach` from its kind is still found (R20):
 * level on a line; slanted along a slant that carries it; upright in a
 * fork (its conjunction); otherwise slanted, on no slant. */
const postureIn = (frame, { lines, slants, boxes }, units) =>
  nearLevel(frame) && (frame.angle === 0 ||
    standOn(frame, lines, units) !== undefined) ? "level"
    : carried(frame, slants, units) ? "slanted"
      : nearUpright(frame) && boxes.some((box) => inBox(box, frame.origin))
        ? "upright" : "slanted"

/** The scene: units, lines with their texts, word chains, the other shapes
 * by kind, and the errors for anything left over. */
export const sceneOf = (drawing, glyphs) => {
  const errors = []
  const units = unitsAt(glyphs, sizeOf(drawing.texts), drawing.decimals)
  const frames = drawing.texts.map((text) => frameOf(glyphs, text))
  checkTextsInView(drawing.view, frames, units.rounding)
  const segments = segmentsOf(drawing.strokes)
  const overlaps = overlapsOf(segments)
  if (overlaps.length > 0) fail(overlaps.join("; "))
  const found = forkPointsOf(segments)
  const armIds = new Set(found.flatMap((group) =>
    group.arms.map(({ arm }) => arm.id)))
  const notArm = segments.filter((segment) => !armIds.has(segment.id))
  const forkPoints = withDashedLines(found, notArm, units)
  const forkDashIds = new Set(forkPoints.flatMap((group) =>
    group.dashed === undefined ? [] : [group.dashed.id]))
  const unforked = notArm.filter((segment) => !forkDashIds.has(segment.id))
  const triangles = trianglesOf(unforked.filter((segment) =>
    segment.orientation !== "upright"))
  const sideIds = new Set(triangles.flatMap((triangle) =>
    triangle.sides.map((side) => side.id)))
  const free = unforked.filter((segment) => !sideIds.has(segment.id))
  const byOrientation = (orientation) =>
    free.filter((segment) => segment.orientation === orientation)
  const level = byOrientation("level")
  const candidates = level.map(lineOf)
  const shapes = { lines: candidates, slants: byOrientation("slanted"),
    boxes: forkPoints.map((group) => forkBox(group,
      forkReach * units.tall)) }
  for (const frame of frames) frame.posture = postureIn(frame, shapes, units)
  const slantedWords = frames.filter((frame) =>
    frame.posture === "slanted").map((frame) => ({ frame,
    segment: carrierOf(frame, byOrientation("slanted"), units) }))
  for (const { frame, segment } of slantedWords) {
    if (segment === undefined) errors.push(`${nameOfText(frame)} on no slant`)
  }
  const carriers = new Set(slantedWords.map(({ segment }) => segment?.id))
  const chains = chainsOf(byOrientation("slanted"),
    (segment) => carriers.has(segment.id)).map((chain) => ({ ...chain,
    words: slantedWords.filter(({ segment }) =>
      chain.segments.includes(segment)).map(({ frame }) => frame) }))
  const dashedIds = new Set(level.filter((segment) =>
    jointsOn(segment, chains).length >= 2).map((segment) => segment.id))
  for (const frame of frames.filter((one) => one.posture === "level")) {
    const line = standOn(frame, candidates, units)
    if (line === undefined) errors.push(`${nameOfText(frame)} on no line`)
    else line.texts.push(frame)
  }
  const joinedDashed = candidates.filter((line) =>
    dashedIds.has(line.segment.id)).map((line) => ({ ...line,
    joints: jointsOn(line.segment, chains) }))
  const lines = candidates.filter((line) => !dashedIds.has(line.segment.id) &&
    line.texts.length > 0)
  const rest = candidates.filter((line) => !dashedIds.has(line.segment.id) &&
    line.texts.length === 0).map((line) => line.segment)
  const scene = attached({ units, frames, lines, chains, joinedDashed,
    forkPoints, triangles, rest, uprights: byOrientation("upright"),
    curves: drawing.strokes.filter((stroke) => stroke.curve !== null),
    errors })
  if (errors.length > 0) fail(errors.join("; "))
  return scene
}
