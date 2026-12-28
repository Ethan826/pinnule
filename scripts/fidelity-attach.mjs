// How the shapes of a scene stand to each other, for the fidelity check
// (scripts/fidelity.mjs): which line a preposition's slant leads to, the
// legs of modifiers of modifiers, connectors and complement ticks, forks
// with their dashed lines, dividers and ticks, where each word's slant
// hangs from, and the stretches of every line. Anything left over is
// added to the scene's errors by name.

import { degreesFromLevel, distance, distanceToSegment, isNear,
  joinTolerance, minus, ordered, touchTolerance }
  from "./fidelity-geometry.mjs"
import { nameOfText } from "./fidelity-frames.mjs"
import { nameOfSegment, onChain, onLine } from "./fidelity-strokes.mjs"
import { figuresOf, uprightSides } from "./fidelity-figures.mjs"
import { slantsJoinedTo } from "./fidelity-joins.mjs"

const near = (a, b) => isNear(a, b, touchTolerance)
const leftEnd = (line) => ({ x: line.left, y: line.y })

const linkObjectLines = (lines, chains) => {
  for (const chain of chains.filter((one) => one.words.length > 0)) {
    const line = lines.find((candidate) =>
      onChain(leftEnd(candidate), chain) &&
      distance(leftEnd(candidate), chain.top) > touchTolerance)
    if (line !== undefined) {
      chain.objectLine = line
      line.objectOf = chain
    }
  }
}

const legsOf = (rest, chains, errors) => rest.flatMap((segment) => {
  const ends = [segment.from, segment.to]
  const leg = ends.map((corner, at) => ({ corner, other: ends[1 - at] }))
    .map(({ corner, other }) => ({ segment, corner,
      child: chains.find((chain) => near(chain.top, corner)),
      parent: chains.find((chain) => chain.words.length > 0 &&
        onChain(other, chain)) }))
    .find(({ child, parent }) => child !== undefined && parent !== undefined &&
      child !== parent)
  if (leg === undefined) errors.push(`${nameOfSegment(segment)} fits no role`)
  return leg === undefined ? [] : [leg]
})

/** Connectors, complement ticks, and the loose chains that are neither,
 * which may be the figure an adverb hangs from (fidelity-figures.mjs). */
const bareShapes = (chains, lines) => {
  const connectors = []
  const complementTicks = []
  const loose = []
  for (const chain of chains) {
    const from = lines.find((line) => onLine(chain.top, line))
    const to = lines.find((line) => line !== from &&
      onLine(chain.bottom, line))
    const base = lines.find((line) => onLine(chain.bottom, line) &&
      chain.top.y < line.y - touchTolerance)
    if (from !== undefined && to !== undefined && to.y > from.y) {
      connectors.push({ chain, from, to })
    } else if (base !== undefined && chain.segments.length === 1) {
      complementTicks.push({ chain, line: base })
    } else loose.push(chain)
  }
  return { connectors, complementTicks, loose }
}

/** How far, in tall letters, a fork's dashed line and conjunctions may
 * stand from its corners and still be found: R20 asks for one; today's
 * drawings end the dashed line up to 2.06 past the corners (C19, C23),
 * which F8 must measure, not refuse. */
export const forkReach = 3

/** How far, in degrees, a fork's dashed line may lean from upright and
 * still be found (G0-R26): an end moved sideways is F8's to measure. A
 * slant or a connector, near 60 degrees from the level, leans about 30. */
export const dashedLean = 20

/** A fork's dashed line: the stroke within `dashedLean` of upright and
 * within the fork's reach whose ends stand nearest its outer corners'
 * heights, each within the reach, dashed strokes first. Where its ends
 * lie, and whether it is dashed, are measured by F8, not used to decide
 * that it is there. */
const dashedLineOf = (segments, { low, high, top, bottom }, reach) =>
  segments.filter((segment) => 90 - degreesFromLevel(minus(segment.to,
    segment.from)) <= dashedLean).map((segment) => {
    const ends = ordered(segment)
    const off = Math.max(Math.abs(ends.top.y - top.y),
      Math.abs(ends.bottom.y - bottom.y))
    return { segment, off, xs: [ends.top.x, ends.bottom.x] }
  }).filter(({ off, xs }) => off <= reach && xs.every((x) =>
    x >= low - reach && x <= high + reach))
    .sort((a, b) => (a.segment.stroke.dash === null) -
      (b.segment.stroke.dash === null) || a.off - b.off)[0]?.segment

const sortedArms = (arms) => [...arms].sort((a, b) =>
  a.corner.y - b.corner.y)

/** Each fork point with its dashed line, found among the segments before
 * any is read as a slant, divider or tick. */
export const withDashedLines = (forkPoints, segments, units) =>
  forkPoints.map((group) => {
    const arms = sortedArms(group.arms)
    const xs = [group.point.x, ...arms.flatMap(({ tine }) =>
      [tine.from.x, tine.to.x])]
    return { ...group, dashed: dashedLineOf(segments, { low: Math.min(...xs),
      high: Math.max(...xs), top: arms[0].corner,
      bottom: arms.at(-1).corner }, forkReach * units.tall) }
  })

/** Whether a worded line is a fork's middle line (G0-R36): between its
 * outer lines' heights, no object's line, its near end between the outer
 * lines' far ends and the point. It is found by the fork's own extent, not
 * by the dashed line, whose place F8 measures. */
const isMiddle = (line, { point, top, bottom, direction, outer }) => {
  const between = line.y > top.y + touchTolerance &&
    line.y < bottom.y - touchTolerance && line.objectOf === undefined
  const far = direction === "closes"
    ? Math.min(...outer.map((one) => one.left))
    : Math.max(...outer.map((one) => one.right))
  return between && !outer.includes(line) && (direction === "closes"
    ? line.right > far && line.right <= point.x + touchTolerance
    : line.left < far && line.left >= point.x - touchTolerance)
}

const forksOf = (forkPoints, lines, errors) =>
  forkPoints.flatMap(({ point, arms, dashed }) => {
    const sorted = sortedArms(arms)
    const tines = sorted.map(({ tine }) =>
      lines.find((line) => line.segment === tine))
    const [top, bottom] = [sorted[0].corner, sorted.at(-1).corner]
    if (tines.includes(undefined) || dashed === undefined) {
      errors.push(`fork at (${point.x}, ${point.y}) lacks a worded line ` +
        "or its dashed line")
      return []
    }
    const direction = point.x > top.x ? "closes" : "opens"
    const middle = lines.filter((line) => isMiddle(line,
      { point, top, bottom, direction, outer: tines }))
    const allTines = [...tines, ...middle].sort((a, b) => a.y - b.y)
    return [{ point, arms: sorted, tines: allTines, dashed, top, bottom,
      direction, conjunctions: [] }]
  })

/** How far, in tall letters, a conjunction's origin may stand outside the
 * box of a fork's point, dashed line and outer corners and still be its
 * conjunction (R23); whether it lies inside is F10's to measure. */
export const conjunctionReach = 1

/** The fork nearest a conjunction, within `conjunctionReach` of it. */
const forkOf = (frame, forks, units) => forks.map((fork) => {
  const xs = [fork.point.x, fork.dashed.from.x]
  const outside = (value, low, high) =>
    Math.max(low - value, 0, value - high)
  const off = Math.hypot(outside(frame.origin.x, Math.min(...xs),
    Math.max(...xs)), outside(frame.origin.y, fork.top.y, fork.bottom.y))
  return { fork, off }
}).filter(({ off }) => off <= conjunctionReach * units.tall)
  .sort((a, b) => a.off - b.off)[0]?.fork

const markersOf = (uprights, used, lines, errors) => {
  const dividers = []
  const ticks = []
  for (const segment of uprights.filter((one) => !used.has(one))) {
    const { top, bottom } = ordered(segment)
    const line = lines.find((one) => top.x >= one.left - touchTolerance &&
      top.x <= one.right + touchTolerance &&
      top.y < one.y - touchTolerance && bottom.y >= one.y - touchTolerance)
    if (line !== undefined && bottom.y > line.y + touchTolerance) {
      dividers.push({ segment, line, x: top.x, top, bottom })
    } else if (line !== undefined) {
      ticks.push({ segment, line, x: top.x, top, bottom })
    } else errors.push(`${nameOfSegment(segment)} fits no role`)
  }
  return { dividers, ticks }
}

/** Where a word's slant hangs from: a closed triangle or a figure of loose
 * strokes (an adverb of a whole phrase, which F16 judges), the corner of a
 * phrase, a leg, or a line. */
const hangOf = (chain, context) => {
  const { triangles, figures, lines, legs } = context
  const triangle = triangles.find((one) =>
    one.corners.some((corner) => near(corner, chain.top)))
  const figure = figures.find((one) => one.chain === chain)
  const corner = lines.find((line) => line.objectOf !== undefined &&
    line.objectOf !== chain && near(leftEnd(line), chain.top))
  const leg = legs.find((one) => one.child === chain)
  const line = lines.filter((one) => onLine(chain.top, one))
    .sort((a, b) => Math.abs(a.y - chain.top.y) -
      Math.abs(b.y - chain.top.y))[0]
  return triangle !== undefined ? { kind: "triangle", triangle }
    : figure !== undefined ? { kind: "figure", sides: figure.sides }
      : corner !== undefined ? { kind: "corner", line: corner }
        : leg !== undefined ? { kind: "leg", leg }
          : line !== undefined ? { kind: "line", line, x: chain.top.x }
            : null
}

const stretchesOf = (line, markers) => [...new Set([line.left, line.right,
  ...markers.filter((marker) => marker.line === line)
    .map((marker) => marker.x)])].sort((a, b) => a - b)

/** The scene with every relation found, or errors added for what fits no
 * role. */
export const attached = (scene) => {
  const { lines, chains, errors } = scene
  linkObjectLines(lines, chains)
  const legs = legsOf(scene.rest, chains, errors)
  const wordChains = chains.filter((chain) => chain.words.length > 0)
  const { connectors, complementTicks, loose } = bareShapes(chains.filter(
    (chain) => chain.words.length === 0), lines)
  const sides = uprightSides(scene.uprights, wordChains)
  const { figures, unclaimed } = figuresOf([...loose, ...sides], wordChains)
  for (const chain of unclaimed) {
    errors.push(`${nameOfSegment(chain.segments[0])} fits no role`)
  }
  const forks = forksOf(scene.forkPoints, lines, errors)
  const used = new Set([...forks.map((fork) => fork.dashed),
    ...sides.map((side) => side.segments[0])])
  const { dividers, ticks } = markersOf(scene.uprights, used, lines, errors)
  for (const chain of wordChains) {
    chain.hang = hangOf(chain, { triangles: scene.triangles, figures, lines,
      legs })
    chain.joined = scene.joinedDashed.some((dashed) =>
      slantsJoinedTo(dashed.segment, [chain]).length > 0)
    if (chain.hang === null) {
      errors.push(`${nameOfText(chain.words[0])} hangs from nothing`)
    }
    if (chain.words.length > 1) {
      errors.push(`${nameOfText(chain.words[1])} shares a slant`)
    }
  }
  for (const triangle of scene.triangles.filter((one) => !wordChains.some(
    (chain) => chain.hang?.triangle === one))) {
    errors.push(`triangle with corners ${triangle.corners.map((corner) =>
      `(${corner.x}, ${corner.y})`).join(", ")} carries no word`)
  }
  for (const frame of scene.frames.filter((one) =>
    one.posture === "upright")) {
    const fork = forkOf(frame, forks, scene.units)
    if (fork === undefined) errors.push(`${nameOfText(frame)} in no fork`)
    else fork.conjunctions.push(frame)
  }
  for (const connector of connectors) connector.to.dependent = true
  const markers = [...dividers, ...ticks, ...complementTicks.map((tick) =>
    ({ line: tick.line, x: ordered(tick.chain.segments[0]).bottom.x }))]
  for (const line of lines) line.stops = stretchesOf(line, markers)
  return { ...scene, legs, connectors, complementTicks, forks, dividers,
    ticks, wordChains, joinTolerance }
}
