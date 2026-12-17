// The fidelity check's facts about words (scripts/fidelity.mjs): F4 a
// level word centered on its stretch, F5 and F21 where a word starts along
// its slant, F6 the slant left after it, F7 a preposition's tail, F14 the
// last modifier beside the subject divider, F17 the gap under the letters.

import { distanceToSegment, dot, minus, plus, segmentEnters, times }
  from "./fidelity-geometry.mjs"
import { firstInk, lastInk, levelSpan, turnBetween }
  from "./fidelity-frames.mjs"
import { chainDirection } from "./fidelity-strokes.mjs"
import { along, inTall, measured, slantStart } from "./fidelity-measure.mjs"

const isModifier = (slant) => slant.role !== "preposition"

const centered = (context, group) => {
  const spans = group.frames.map(levelSpan)
  const center = (spans[0].start + spans.at(-1).end) / 2
  const stretch = (group.stretch.from + group.stretch.to) / 2
  const head = context.words.find((word) => word.frame === group.frames[0])
  return measured(context, "F4", "word's center minus the stretch's center",
    head, inTall(context, center - stretch))
}

const upSide = (direction, up) => {
  const normal = { x: direction.y, y: -direction.x }
  return dot(normal, up) > 0 ? normal : times(normal, -1)
}

/** What may excuse a late word: a divider, or a line drawn dashed (G0-R07:
 * a connector or other line drawn solid excuses nothing). */
const crossers = (context) => [
  ...context.dividers.map((divider) => divider.segment),
  ...[...context.forks.map(({ fork }) => fork.dashed),
    ...context.joinedDashes.map(({ dashed }) => dashed.segment),
    ...context.connectors.flatMap(({ chain }) => chain.segments),
  ].filter((segment) => segment.stroke.dash !== null),
]

const crossed = (context, slant, start, length) => {
  const direction = chainDirection(slant.chain)
  const up = times(upSide(direction, slant.frame.up), context.units.tall)
  const end = plus(start, times(direction, length))
  const space = [start, end, plus(end, up), plus(start, up)]
  return length > 0 && crossers(context).some((segment) =>
    segmentEnters(space, segment))
}

const starts = (context, slant) => {
  const start = slantStart(slant.chain)
  const length = along(slant.chain, start, firstInk(slant.frame))
  return measured(context, "F5",
    "distance along the slant from the line to the word", slant,
    inTall(context, length),
    { excuse: crossed(context, slant, start, length) })
}

const tail = (context, slant) => {
  const start = slantStart(slant.chain)
  const length = along(slant.chain, start, slant.chain.bottom) -
    along(slant.chain, start, lastInk(slant.frame))
  return measured(context, "F6", "slant left past the word's end", slant,
    inTall(context, length))
}

const pastObject = (context, slant) => measured(context, "F7",
  "depth past the line", slant,
  inTall(context, slant.chain.bottom.y - slant.chain.objectLine.y))

const joinedStart = (context, slant) => measured(context, "F21",
  slant.part.joined === "last"
    ? "the last: distance from the main line to the word"
    : "each but the last: distance from the main line to the word",
  slant, inTall(context, along(slant.chain, slantStart(slant.chain),
    firstInk(slant.frame))))

/** Whether F14 applies to a word (R12): an upright line at x, carried down
 * across the word's body (from its base to its x-height), meets its first
 * letter or passes before it. Where it meets only a later letter, or
 * passes after the first, F14 makes no measurement. */
export const meetsFirstLetter = (frame, x, xHeight) => {
  const alongAt = (up) => (x - frame.origin.x - frame.up.x * up) /
    frame.direction.x
  const low = Math.min(alongAt(xHeight), alongAt(0))
  return frame.direction.x > 0 && low <= frame.ink.letters[0].end
}

/** How high a point stands over a word's base, square to the word (R13:
 * the divider's own lower end, not where its line meets the letter). */
export const heightOver = (frame, point) =>
  dot(minus(point, frame.origin), frame.up)

/** The last modifier of the main clause's simple subject: on the subject
 * divider's line, before it, on a level word listed as the subject (a
 * compound subject's shared modifier hangs from its fork, R12). */
const lastOfSubject = (context, divider) => {
  const subjects = new Set(context.words.filter((word) =>
    word.line === divider.line && word.part.of === "subject")
    .map((word) => word.part.word))
  return context.slants.filter((slant) => slant.role === "modifier" &&
    slant.chain.hang.line === divider.line && subjects.has(slant.part.on) &&
    slant.chain.hang.x < divider.x)
    .sort((a, b) => b.chain.hang.x - a.chain.hang.x)[0]
}

const besideDivider = (context) => {
  const divider = context.dividers.find((one) =>
    one.part.clause === "main")
  const last = divider === undefined ? undefined
    : lastOfSubject(context, divider)
  if (last === undefined ||
    !meetsFirstLetter(last.frame, divider.x, context.units.xHeight)) return []
  const height = heightOver(last.frame, divider.bottom)
  const past = along(last.chain, divider.bottom, firstInk(last.frame))
  return [
    measured(context, "F14",
      "height up the letter, from its base (0) to its x-height (1)", last,
      height / context.units.xHeight),
    measured(context, "F14",
      "start of the word past the divider's lower end, along the slant",
      last, inTall(context, past)),
  ]
}

const carrier = (slant) => [...slant.chain.segments].sort((a, b) =>
  distanceToSegment(firstInk(slant.frame), a) -
  distanceToSegment(firstInk(slant.frame), b))[0]

const gapOfSlant = (context, slant) => {
  const segment = carrier(slant)
  const direction = chainDirection({ top: segment.from, bottom: segment.to })
  const normal = upSide(direction, slant.frame.up)
  const reach = dot(minus(firstInk(slant.frame), segment.from), normal)
  return (reach - segment.stroke.width / 2) / context.units.em
}

/** The gap under a level text, from the edge of the line it stands on,
 * the dashed line too for a joined modifiers' conjunction (R18). */
const gapOver = (context, line, frame) =>
  (line.y - line.width / 2 - frame.origin.y) / context.units.em

const gap = "gap from the line's edge to the letters' base"

/** A text turned off the line it stands on departs, whatever its gap. */
const turnedOff = (frame, angle) => turnBetween(frame.angle, angle) < 1 ? {}
  : { fails: `turned ${frame.angle} degrees, its line ${angle.toFixed(2)}` }

const slantAngle = (slant) => {
  const direction = chainDirection(slant.chain)
  return Math.atan2(direction.y, direction.x) * 180 / Math.PI
}

/** Every measurement of these facts in a matched drawing. */
export const wordFacts = (context) => [
  ...context.groups.map((group) => centered(context, group)),
  ...context.slants.filter((slant) => isModifier(slant) &&
    !slant.part.joined).map((slant) => starts(context, slant)),
  ...context.slants.filter(isModifier).map((slant) => tail(context, slant)),
  ...context.slants.filter((slant) => slant.role === "preposition")
    .map((slant) => pastObject(context, slant)),
  ...context.slants.filter((slant) => slant.role === "modifier" &&
    slant.part.joined).map((slant) => joinedStart(context, slant)),
  ...besideDivider(context),
  ...context.words.map((word) => measured(context, "F17", gap, word,
    gapOver(context, word.line, word.frame), turnedOff(word.frame, 0))),
  ...context.joinedConjunctions.map((item) => measured(context, "F17", gap,
    item, gapOver(context, item.dash.dashed, item.frame),
    turnedOff(item.frame, 0))),
  ...context.slants.map((slant) => measured(context, "F17", gap, slant,
    gapOfSlant(context, slant), turnedOff(slant.frame, slantAngle(slant)))),
]

/** Every target these facts read, so a missing one fails before any run. */
export const wordTargets = [
  ["F4", "word's center minus the stretch's center"],
  ["F5", "distance along the slant from the line to the word"],
  ["F6", "slant left past the word's end"],
  ["F7", "depth past the line"],
  ["F14", "height up the letter, from its base (0) to its x-height (1)"],
  ["F14", "start of the word past the divider's lower end, along the slant"],
  ["F17", gap],
  ["F21", "each but the last: distance from the main line to the word"],
  ["F21", "the last: distance from the main line to the word"],
]
