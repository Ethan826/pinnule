// Plane geometry for the fidelity check (scripts/fidelity.mjs): points as
// { x, y } in SVG user units, y downward. Shares nothing with the layout.

/** The tolerance, in user units, within which two printed points are one
 * point: rounding to two decimals moves each coordinate by 0.005 at most. */
export const joinTolerance = 0.05

/** How far a point may stand from a stroke and still be read as on it. */
export const touchTolerance = 0.6

export const plus = (a, b) => ({ x: a.x + b.x, y: a.y + b.y })
export const minus = (a, b) => ({ x: a.x - b.x, y: a.y - b.y })
export const times = (vector, factor) =>
  ({ x: vector.x * factor, y: vector.y * factor })
export const dot = (a, b) => a.x * b.x + a.y * b.y
export const cross = (a, b) => a.x * b.y - a.y * b.x
export const lengthOf = (vector) => Math.hypot(vector.x, vector.y)
export const distance = (a, b) => lengthOf(minus(a, b))
export const unit = (vector) => times(vector, 1 / lengthOf(vector))
export const isNear = (a, b, tolerance) => distance(a, b) <= tolerance

/** The unit direction of a rotation in degrees, clockwise on the page. */
export const directionOf = (degrees) => ({
  x: Math.cos(degrees * Math.PI / 180),
  y: Math.sin(degrees * Math.PI / 180),
})

/** The angle of a direction from the level, 0 to 90 degrees. */
export const degreesFromLevel = (vector) =>
  Math.atan2(Math.abs(vector.y), Math.abs(vector.x)) * 180 / Math.PI

/** The segment's ends, the upper one first (the left one when level). */
export const ordered = (segment) => {
  const { from, to } = segment
  const fromFirst = from.y < to.y || (from.y === to.y && from.x <= to.x)
  return fromFirst ? { top: from, bottom: to } : { top: to, bottom: from }
}

/** The nearest point of a segment to a point. */
export const nearestOnSegment = (point, segment) => {
  const along = minus(segment.to, segment.from)
  const squared = dot(along, along)
  const share = squared === 0 ? 0
    : Math.min(1, Math.max(0, dot(minus(point, segment.from), along) /
      squared))
  return plus(segment.from, times(along, share))
}

export const distanceToSegment = (point, segment) =>
  distance(point, nearestOnSegment(point, segment))

/** The distance from a point to the whole line a segment lies on. */
export const distanceToLine = (point, segment) => {
  const along = minus(segment.to, segment.from)
  return Math.abs(cross(along, minus(point, segment.from))) / lengthOf(along)
}

/** The x where the segment's line crosses the height y. */
export const xAtHeight = (segment, y) => {
  const along = minus(segment.to, segment.from)
  return segment.from.x + along.x * (y - segment.from.y) / along.y
}

/** Whether two segments cross or touch. */
export const segmentsMeet = (first, second) => {
  const side = (a, b, point) => cross(minus(b, a), minus(point, a))
  const [a, b, c, d] = [first.from, first.to, second.from, second.to]
  const [one, two] = [side(a, b, c), side(a, b, d)]
  const [three, four] = [side(c, d, a), side(c, d, b)]
  return one * two <= 0 && three * four <= 0 &&
    !(one === 0 && two === 0 && !overlapsCollinear(first, second))
}

const overlapsCollinear = (first, second) => {
  const span = (segment, key) =>
    [Math.min(segment.from[key], segment.to[key]),
      Math.max(segment.from[key], segment.to[key])]
  const overlap = (key) => {
    const [[a, b], [c, d]] = [span(first, key), span(second, key)]
    return a <= d && c <= b
  }
  return overlap("x") && overlap("y")
}

/** Whether a point lies in a convex polygon, its edge included. */
export const insideConvex = (polygon, point) => {
  const area = polygon.reduce((sum, vertex, index) =>
    sum + cross(vertex, polygon[(index + 1) % polygon.length]), 0)
  const sign = Math.sign(area)
  return polygon.every((vertex, index) => {
    const next = polygon[(index + 1) % polygon.length]
    return sign * cross(minus(next, vertex), minus(point, vertex)) >= -1e-9
  })
}

/** Whether a segment enters a convex polygon. */
export const segmentEnters = (polygon, segment) =>
  insideConvex(polygon, segment.from) || insideConvex(polygon, segment.to) ||
  polygon.some((vertex, index) => segmentsMeet(segment,
    { from: vertex, to: polygon[(index + 1) % polygon.length] }))
