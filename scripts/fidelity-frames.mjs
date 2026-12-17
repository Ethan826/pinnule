// A drawn text's frame for the fidelity check (scripts/fidelity.mjs): its
// reading direction, its upward direction, and its ink, from its origin,
// rotation and the glyphs. A text reads along `direction`; `up` points
// from its baseline toward the tops of its letters.

import { directionOf, plus, times } from "./fidelity-geometry.mjs"
import { inkOf } from "./fidelity-glyphs.mjs"

/** The words of a text without its parentheses, as parts.json names them. */
export const wordOf = (content) => content.replace(/[()]/g, "").trim()

/** The point `along` the baseline and `up` from it. */
export const pointIn = (frame, along, up) =>
  plus(frame.origin, plus(times(frame.direction, along), times(frame.up, up)))

/** A text's frame. */
export const frameOf = (glyphs, text) => {
  const direction = directionOf(text.angle)
  const ink = inkOf(glyphs, text.content, text.size)
  return {
    index: text.index,
    content: text.content,
    word: wordOf(text.content),
    origin: text.origin,
    angle: text.angle,
    direction,
    up: { x: direction.y, y: -direction.x },
    ink,
  }
}

/** Where the ink begins and ends on the baseline. */
export const firstInk = (frame) => pointIn(frame, frame.ink.start, 0)
export const lastInk = (frame) => pointIn(frame, frame.ink.end, 0)

/** The four corners of the ink's box, in order around it. */
export const inkCorners = (frame) => [
  pointIn(frame, frame.ink.start, frame.ink.bottom),
  pointIn(frame, frame.ink.end, frame.ink.bottom),
  pointIn(frame, frame.ink.end, frame.ink.top),
  pointIn(frame, frame.ink.start, frame.ink.top),
]

/** The corners of each letter's own ink box (G0-R40). */
export const letterCorners = (frame) => frame.ink.letters.flatMap((letter) =>
  [[letter.start, letter.bottom], [letter.end, letter.bottom],
    [letter.end, letter.top], [letter.start, letter.top]]
    .map(([along, up]) => pointIn(frame, along, up)))

/** A level text's ink, left to right. */
export const levelSpan = (frame) => ({
  start: frame.origin.x + frame.ink.start,
  end: frame.origin.x + frame.ink.end,
})

/** How far, in degrees, a text may be turned from its kind's rotation and
 * still be read as that kind (R20): its kind is then found by where it
 * stands, and the turn measured as a departure. */
export const turnReach = 30

/** The angle between two rotations, 0 to 180 degrees. */
export const turnBetween = (angle, wanted) =>
  Math.abs((((angle - wanted) % 360) + 540) % 360 - 180)

/** Whether a text is turned no more than the reach from level. */
export const nearLevel = (frame) => turnBetween(frame.angle, 0) <= turnReach

/** Whether a text is turned no more than the reach from upright. */
export const nearUpright = (frame) => Math.min(turnBetween(frame.angle, 90),
  turnBetween(frame.angle, -90)) <= turnReach

/** A short name for an error message. */
export const nameOfText = (frame) =>
  `text "${frame.content}" at (${frame.origin.x}, ${frame.origin.y})`
