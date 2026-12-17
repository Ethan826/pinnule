// The fidelity check's facts about shapes and how they meet
// (scripts/fidelity.mjs): F1 the angle of slants and connectors, F10 a
// fork's conjunction, each letter's ink clear of the fork's strokes' ink
// (G0-R40), F11 a connector's dashes, F12 and F13 where a
// connector to an object relative lands, F16 the figure under an adverb
// of a whole phrase (fidelity-figures.mjs), F20 an understood conjunction
// drawn "x".

import { distanceToLine, insideConvex, xAtHeight }
  from "./fidelity-geometry.mjs"
import { letterCorners, levelSpan } from "./fidelity-frames.mjs"
import { chainDegrees } from "./fidelity-strokes.mjs"
import { isKeysFigure } from "./fidelity-figures.mjs"
import { inTall, measured } from "./fidelity-measure.mjs"

/** How far a text's rotation may stand from upright and still read so. */
const uprightTolerance = 1

const regionOf = (fork) => {
  const [dashTop, dashBottom] = [fork.dashed.from, fork.dashed.to]
    .sort((a, b) => a.y - b.y)
  return fork.direction === "closes"
    ? [dashTop, fork.top, fork.point, fork.bottom, dashBottom]
    : [fork.point, fork.top, dashTop, dashBottom, fork.bottom]
}

/** Whether each letter's own ink box lies between the arms and the dashed
 * line, clear of their ink by each stroke's half width (G0-R40). */
const insideFork = (fork, frame) => {
  const region = regionOf(fork)
  const strokes = [...fork.arms.map(({ arm }) => arm), fork.dashed]
  return letterCorners(frame).every((corner) =>
    insideConvex(region, corner) && strokes.every((segment) =>
      distanceToLine(corner, segment) >= segment.stroke.width / 2))
}

const conjunctionFacts = (context, item) => {
  const reading = item.fork.direction === "opens" ? -90 : 90
  return [
    measured(context, "F10", "lies wholly between the arms and the dashed line",
      item, insideFork(item.fork, item.frame)),
    measured(context, "F10",
      "reads upward where the fork opens, downward where it closes", item,
      Math.abs(item.frame.angle - reading) < uprightTolerance),
  ]
}

const dashFacts = (context, item) => {
  const dash = item.chain.segments[0].stroke.dash
  return [
    measured(context, "F11", "dash", item,
      dash === null ? null : inTall(context, dash[0])),
    measured(context, "F11", "space", item,
      dash === null ? null : inTall(context, dash[1])),
  ]
}

const landingFacts = (context, item) => {
  const line = item.to
  const tick = context.objectTicks.find((one) => one.line === line)
  const segment = { from: item.chain.top, to: item.chain.bottom }
  const landing = xAtHeight(segment, line.y - line.width / 2)
  const relative = context.words.find((one) => one.line === line &&
    one.part.of === "object")
  const word = relative === undefined ? null
    : levelSpan(relative.frame).start
  const clear = tick === undefined ? null
    : xAtHeight(segment, tick.top.y) - (tick.x + tick.segment.stroke.width / 2)
  return [
    measured(context, "F12", "landing point after the tick", item,
      tick === undefined ? null : inTall(context, landing - tick.x),
      word === null ? { fails: "no object on the line it lands on" }
        : landing < word ? {} : { fails: "lands past the word's first ink" }),
    measured(context, "F13", "clearance level with the tick's top", item,
      clear === null ? null : inTall(context, clear)),
  ]
}

/** F16 as the owner redefined it (R26): the Key's figure, not a closed
 * triangle, under the corner of the phrase the adverb modifies. */
const hangsFromFigure = (context, item) => {
  const phrase = context.slants.find((one) => one.role === "preposition" &&
    one.part.word === item.part.on)
  return measured(context, "F16", "hangs from a triangle under the corner",
    item, isKeysFigure(item.chain.hang, item.chain.top, phrase?.chain))
}

const drawnAs = (context, item) => measured(context, "F20",
  "is the single letter x", item, item.frame.content ===
    (item.part.understood ? "x" : item.part.word))

/** Every measurement of these facts in a matched drawing. */
export const shapeFacts = (context) => [
  ...context.slants.map((slant) => measured(context, "F1",
    "angle of a modifier slant", slant, chainDegrees(slant.chain))),
  ...context.connectors.map((item) => measured(context, "F1",
    "angle of a connector", item, chainDegrees(item.chain))),
  ...context.forkConjunctions.flatMap((item) =>
    conjunctionFacts(context, item)),
  ...context.connectors.flatMap((item) => dashFacts(context, item)),
  ...context.connectors.filter((item) => item.part.to === "object relative")
    .flatMap((item) => landingFacts(context, item)),
  ...context.slants.filter((slant) =>
    slant.role === "adverb of a whole phrase")
    .map((item) => hangsFromFigure(context, item)),
  ...[...context.forkConjunctions, ...context.joinedConjunctions]
    .map((item) => drawnAs(context, item)),
]

/** Every target these facts read. */
export const shapeTargets = [
  ["F1", "angle of a modifier slant"], ["F1", "angle of a connector"],
  ["F10", "lies wholly between the arms and the dashed line"],
  ["F10", "reads upward where the fork opens, downward where it closes"],
  ["F11", "dash"], ["F11", "space"],
  ["F12", "landing point after the tick"],
  ["F13", "clearance level with the tick's top"],
  ["F16", "hangs from a triangle under the corner"],
  ["F20", "is the single letter x"],
]
