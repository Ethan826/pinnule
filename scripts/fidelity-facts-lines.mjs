// The fidelity check's facts about lines (scripts/fidelity.mjs): F2 the
// object tick, F3 the subject divider, F8 and F9 forks, F15 the joined
// modifiers' dashed line, F18 line weights by role, F19 the complement
// tick. Rises and drops are vertical, from the line's nearer edge.

import { degreesFromLevel, distance, minus } from "./fidelity-geometry.mjs"
import { inTall, measured } from "./fidelity-measure.mjs"

/** The tallest fork, in tall letters, whose arms are the gentle kind. A
 * fork may exceed it by one unit of the last decimal printed, half a unit
 * for each of the two heights its own height is the difference of (R19):
 * at 16 units per em and two decimals, 83.36 is gentle and 83.37 steep. */
export const gentleForkHeight = 7.4

const upperEdge = (line) => line.y - line.width / 2
const lowerEdge = (line) => line.y + line.width / 2
const riseOf = (context, marker) =>
  inTall(context, upperEdge(marker.line) - marker.top.y)

/** A dashed line drawn solid departs from its fact, whatever it measures. */
export const solidNote = (stroke) =>
  stroke.dash === null ? { fails: "drawn solid, not dashed" } : {}

const forkFacts = (context, item) => {
  const { fork } = item
  const [top, bottom] = [fork.dashed.from, fork.dashed.to]
    .sort((a, b) => a.y - b.y)
  const height = fork.tines.at(-1).y - fork.tines[0].y
  const gentle = height <= gentleForkHeight * context.units.tall +
    context.units.lastUnit
  const kind = gentle ? "angle of an arm, fork up to 7.4 tall letters high"
    : "angle of an arm, fork above 7.4 tall letters high"
  const solid = solidNote(fork.dashed.stroke)
  return [
    measured(context, "F8", "distance from each end to its corner", item,
      inTall(context, distance(top, fork.top)), { at: "top end", ...solid }),
    measured(context, "F8", "distance from each end to its corner", item,
      inTall(context, distance(bottom, fork.bottom)),
      { at: "bottom end", ...solid }),
    ...fork.arms.map((arm, index) => measured(context, "F9", kind, item,
      degreesFromLevel(minus(arm.corner, fork.point)),
      { at: `arm ${index + 1}` })),
  ]
}

const weighed = (context, item, width, heavy, at) => measured(context, "F18",
  heavy ? "heavy line" : "light line", item,
  width / context.units.sixteenth, { at })

const lineWeights = (context) => {
  const lines = new Map()
  for (const word of context.words) {
    if (!lines.has(word.line)) lines.set(word.line, word)
  }
  return [...lines].map(([line, word]) => weighed(context, word, line.width,
    !line.dependent && line.objectOf === undefined, "line"))
}

const markerWeights = (context) => [
  ...context.dividers, ...context.objectTicks,
].map((marker) => weighed(context, marker, marker.segment.stroke.width,
  !marker.line.dependent, null)).concat(context.complementTicks.map(
  (tick) => weighed(context, tick, tick.chain.segments[0].stroke.width,
    !tick.line.dependent, null)))

const slantWeights = (context) => context.slants.flatMap((slant) => [
  ...slant.chain.segments.map((segment, index) => weighed(context, slant,
    segment.stroke.width, false, index === 0 ? "slant" : `slant ${index + 1}`)),
  ...(slant.chain.hang.kind === "leg" ? [weighed(context, slant,
    slant.chain.hang.leg.segment.stroke.width, false, "leg")] : []),
  ...(slant.chain.hang.kind === "triangle"
    ? slant.chain.hang.triangle.sides.map((side, index) => weighed(context,
      slant, side.stroke.width, false, `triangle side ${index + 1}`)) : []),
  ...(slant.chain.hang.kind === "figure"
    ? slant.chain.hang.sides.map((side, index) => weighed(context, slant,
      side.stroke.width, false, `figure side ${index + 1}`)) : []),
])

const shapeWeights = (context) => [
  ...context.forks.flatMap((item) => [
    ...item.fork.arms.map((arm, index) => weighed(context, item,
      arm.arm.stroke.width, false, `arm ${index + 1}`)),
    weighed(context, item, item.fork.dashed.stroke.width, false,
      "dashed line"),
  ]),
  ...context.joinedDashes.map((item) => weighed(context, item,
    item.dashed.segment.stroke.width, false, null)),
  ...context.connectors.flatMap((item) => item.chain.segments.map(
    (segment, index) => weighed(context, item, segment.stroke.width, false,
      index === 0 ? null : `segment ${index + 1}`))),
]

/** Every measurement of these facts in a matched drawing. */
export const lineFacts = (context) => [
  ...context.objectTicks.map((tick) =>
    measured(context, "F2", "rise above the line", tick,
      riseOf(context, tick))),
  ...context.dividers.flatMap((divider) => [
    measured(context, "F3", "rise above the line", divider,
      riseOf(context, divider)),
    measured(context, "F3", "drop below the line", divider,
      inTall(context, divider.bottom.y - lowerEdge(divider.line))),
  ]),
  ...context.forks.flatMap((item) => forkFacts(context, item)),
  ...context.joinedDashes.map((item) => measured(context, "F15",
    "depth below the main line's lower edge", item,
    inTall(context, item.dashed.y - lowerEdge(item.line)),
    solidNote(item.dashed.segment.stroke))),
  ...lineWeights(context), ...markerWeights(context),
  ...slantWeights(context), ...shapeWeights(context),
  ...context.complementTicks.flatMap((tick) => [
    measured(context, "F19", "angle from the horizontal", tick,
      degreesFromLevel(minus(tick.top, tick.bottom))),
    measured(context, "F19", "rise above the line", tick,
      riseOf(context, tick)),
  ]),
]

/** Every target these facts read. */
export const lineTargets = [
  ["F2", "rise above the line"], ["F3", "rise above the line"],
  ["F3", "drop below the line"],
  ["F8", "distance from each end to its corner"],
  ["F9", "angle of an arm, fork up to 7.4 tall letters high"],
  ["F9", "angle of an arm, fork above 7.4 tall letters high"],
  ["F15", "depth below the main line's lower edge"],
  ["F18", "heavy line"], ["F18", "light line"],
  ["F19", "angle from the horizontal"], ["F19", "rise above the line"],
]
