// Strokes into shapes, for the fidelity check (scripts/fidelity.mjs):
// straight segments with their orientation, fork arms (two slanted
// segments meeting at a point, each ending on a level line), closed
// triangles, and chains (collinear slanted segments end to end, such as a
// joined modifier's slant cut by the dashed line, or a preposition's slant
// with its tail). Two segments that each carry a word are never one chain.
// A stroke drawn twice, or lying along another, is found and named.

import { cross, degreesFromLevel, distanceToSegment, dot, isNear,
  joinTolerance, minus, ordered, touchTolerance }
  from "./fidelity-geometry.mjs"

/** A level segment as a line: its height, ends and weight. */
export const lineOf = (segment) => ({
  segment,
  y: (segment.from.y + segment.to.y) / 2,
  left: Math.min(segment.from.x, segment.to.x),
  right: Math.max(segment.from.x, segment.to.x),
  width: segment.stroke.width,
  texts: [],
})

/** Whether a point lies on a line, within the touch tolerance. */
export const onLine = (point, line) =>
  Math.abs(point.y - line.y) <= touchTolerance &&
  point.x >= line.left - touchTolerance &&
  point.x <= line.right + touchTolerance

/** Whether a point lies on a chain, within the touch tolerance. */
export const onChain = (point, chain) => chain.segments.some((segment) =>
  distanceToSegment(point, segment) <= touchTolerance)

/** Every straight segment of the strokes, with its orientation. */
export const segmentsOf = (strokes) => strokes.flatMap((stroke) =>
  stroke.segments.map((segment, part) => ({
    id: `${stroke.index}.${part}`,
    stroke,
    from: segment.from,
    to: segment.to,
    orientation: orientationOf(segment),
  })))

const orientationOf = (segment) => {
  const along = minus(segment.to, segment.from)
  return Math.abs(along.y) <= joinTolerance ? "level"
    : Math.abs(along.x) <= joinTolerance ? "upright" : "slanted"
}

const ends = (segment) => [segment.from, segment.to]
const joined = (a, b) => isNear(a, b, joinTolerance)
const sharedEnd = (first, second) => ends(first).find((end) =>
  ends(second).some((other) => joined(end, other)))
const otherEnd = (segment, end) =>
  joined(segment.from, end) ? segment.to : segment.from
const angleOf = (segment) => {
  const along = minus(segment.to, segment.from)
  return Math.atan2(along.y, along.x) * 180 / Math.PI
}
const parallel = (first, second) => {
  const difference = Math.abs(angleOf(first) - angleOf(second)) % 180
  return Math.min(difference, 180 - difference) < 1
}

const offLine = (point, segment) => {
  const along = minus(segment.to, segment.from)
  return Math.abs(cross(along, minus(point, segment.from))) /
    Math.hypot(along.x, along.y)
}
const shareAlong = (segment, point) => {
  const along = minus(segment.to, segment.from)
  return dot(minus(point, segment.from), along) / Math.hypot(along.x, along.y)
}

/** Whether two segments lie along each other (G0-R27): one on the other's
 * line, within what rounding explains, and overlapping by more than that.
 * Segments that meet end to end, or cross, do not. */
export const liesAlong = (first, second) => {
  if (!ends(second).every((end) => offLine(end, first) <= joinTolerance)) {
    return false
  }
  const length = Math.hypot(first.to.x - first.from.x,
    first.to.y - first.from.y)
  const [a, b] = ends(second).map((end) => shareAlong(first, end))
  return Math.min(length, Math.max(a, b)) - Math.max(0, Math.min(a, b)) >
    joinTolerance
}

/** An error for each stroke drawn twice, or lying along another, for every
 * kind of stroke: such a stroke would hide in the one it lies on. */
export const overlapsOf = (segments) => segments.flatMap((first, index) =>
  segments.slice(index + 1).filter((second) => liesAlong(first, second) ||
    liesAlong(second, first)).map((second) =>
    `${nameOfSegment(first)} lies along ${nameOfSegment(second)}`))

/** Closed triangles: three segments, each meeting the other two at an end,
 * with three distinct corners. */
export const trianglesOf = (segments) => {
  const found = []
  const meets = (a, b) => sharedEnd(a, b) !== undefined
  segments.forEach((a, first) => segments.slice(first + 1)
    .forEach((b, second) => segments.slice(first + second + 2)
      .forEach((c) => {
        if (!(meets(a, b) && meets(b, c) && meets(a, c))) return
        const corners = [sharedEnd(a, b), sharedEnd(b, c), sharedEnd(a, c)]
        const distinct = !joined(corners[0], corners[1]) &&
          !joined(corners[1], corners[2]) && !joined(corners[0], corners[2])
        if (distinct) found.push({ sides: [a, b, c], corners })
      })))
  return found
}

/** Fork arms grouped by the point where they meet: two or more slanted
 * segments, not parallel, meeting at one end, each other end joined to an
 * end of a level segment (its tine). */
export const forkPointsOf = (segments) => {
  const slanted = segments.filter((segment) =>
    segment.orientation === "slanted")
  const level = segments.filter((segment) => segment.orientation === "level")
  const tineOf = (arm, point) => level.find((line) =>
    ends(line).some((end) => joined(end, otherEnd(arm, point))))
  const groups = []
  for (const arm of slanted) {
    for (const point of ends(arm)) {
      const partners = slanted.filter((other) => other !== arm &&
        !parallel(arm, other) && ends(other).some((end) => joined(end, point)))
      const tine = tineOf(arm, point)
      if (partners.length === 0 || tine === undefined) continue
      const group = groups.find((known) => joined(known.point, point)) ??
        groups[groups.push({ point, arms: [] }) - 1]
      if (!group.arms.some((known) => known.arm === arm)) {
        group.arms.push({ arm, corner: otherEnd(arm, point), tine })
      }
    }
  }
  return groups.filter((group) => group.arms.length >= 2)
}

/** Chains of collinear slanted segments joined end to end. `carries` says
 * whether a segment carries a word; two carriers never join. Each chain
 * lists its segments from top to bottom, its ends and its joints. */
export const chainsOf = (segments, carries) => {
  const chains = segments.map((segment) => [segment])
  const carrying = (chain) => chain.some(carries)
  let merged = true
  while (merged) {
    merged = false
    for (const [index, chain] of chains.entries()) {
      const partner = chains.findIndex((other, at) => at !== index &&
        !(carrying(chain) && carrying(other)) &&
        chain.some((one) => other.some((two) => parallel(one, two) &&
          sharedEnd(one, two) !== undefined)))
      if (partner >= 0) {
        chains[index] = [...chain, ...chains[partner]]
        chains.splice(partner, 1)
        merged = true
        break
      }
    }
  }
  return chains.map(describeChain)
}

const describeChain = (segments) => {
  const sorted = [...segments].sort((a, b) =>
    ordered(a).top.y - ordered(b).top.y)
  const joints = sorted.slice(1).map((segment) => ordered(segment).top)
  return {
    segments: sorted,
    top: ordered(sorted[0]).top,
    bottom: ordered(sorted.at(-1)).bottom,
    joints,
  }
}

/** The chain's direction from its top, as a unit vector. */
export const chainDirection = (chain) => {
  const along = minus(chain.bottom, chain.top)
  const length = Math.hypot(along.x, along.y)
  return { x: along.x / length, y: along.y / length }
}

/** The chain's angle from the level, in degrees. */
export const chainDegrees = (chain) =>
  degreesFromLevel(minus(chain.bottom, chain.top))

/** A short name for an error message. */
export const nameOfSegment = (segment) =>
  `${segment.stroke.name} ${segment.stroke.index} from (${segment.from.x}, ` +
  `${segment.from.y}) to (${segment.to.x}, ${segment.to.y})`
