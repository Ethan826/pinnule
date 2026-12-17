// The figure an adverb of a whole phrase hangs from, for the fidelity
// check (scripts/fidelity.mjs; the owner's ruling R26 on F16). The Key
// draws it under the corner of the phrase (p. 43 s. 8, p. 49 s. 12): two
// light solid lines meeting below the object's line, one starting on the
// preposition's slant above the corner, the other on the object's line
// right of it; the adverb's slant starts where they meet. Either line may
// stand upright (G0-R39). Here a figure is found by what it is, strokes
// that fit no other role joined end to end, one of them ending where a
// word's slant starts; whether it is the Key's
// figure is F16's to say (fidelity-facts-shapes.mjs), so a figure drawn
// wrong is measured as a departure, not refused.

import { isNear, ordered, touchTolerance, xAtHeight }
  from "./fidelity-geometry.mjs"
import { onChain, onLine } from "./fidelity-strokes.mjs"

const near = (a, b) => isNear(a, b, touchTolerance)
const endsOf = (chain) => chain.segments.flatMap((segment) =>
  [segment.from, segment.to])
const touches = (first, second) => endsOf(first).some((end) =>
  endsOf(second).some((other) => near(end, other)))

/** The loose chains joined, end to end, to one that ends at `point`. */
const grownFrom = (point, loose) => {
  const members = loose.filter((one) =>
    endsOf(one).some((end) => near(end, point)))
  const more = (found) => {
    const next = loose.filter((one) => !found.includes(one) &&
      found.some((member) => touches(member, one)))
    return next.length === 0 ? found : more([...found, ...next])
  }
  return members.length === 0 ? [] : more(members)
}

/** Upright strokes that are sides of a figure (G0-R39), as loose chains:
 * each ends where a word's slant starts, its top on a preposition's slant.
 * A divider or a tick does neither, and is still read as one. */
export const uprightSides = (uprights, wordChains) => uprights
  .map((segment) => ({ segments: [segment], ...ordered(segment),
    joints: [] }))
  .filter(({ top, bottom }) => wordChains.some((chain) =>
    near(chain.top, bottom)) && wordChains.some((chain) =>
    chain.objectLine !== undefined && onChain(top, chain)))

/** Figures, each with the word chain it carries and its sides, and the
 * loose chains no figure claims. */
export const figuresOf = (loose, wordChains) => {
  const figures = wordChains.reduce((found, chain) => {
    const members = grownFrom(chain.top, loose.filter((one) =>
      !found.some((figure) => figure.members.includes(one))))
    return members.length === 0 ? found : [...found, { chain, members,
      sides: members.flatMap((member) => member.segments) }]
  }, [])
  const claimed = new Set(figures.flatMap((figure) => figure.members))
  return { figures, unclaimed: loose.filter((one) => !claimed.has(one)) }
}

/** The end of a side away from a point, or null if neither end is at it. */
const awayFrom = (side, point) => near(side.from, point) ? side.to
  : near(side.to, point) ? side.from : null

/** Whether a slant hangs from the Key's figure under its phrase's corner
 * (R26): two solid sides meeting where the slant starts, below the
 * object's line; one from the preposition's slant above the corner, the
 * other from the object's line right of it; the corner between them. */
export const isKeysFigure = (hang, top, phrase) => {
  const line = phrase?.objectLine
  if (hang.kind !== "figure" || line === undefined ||
    hang.sides.length !== 2) return false
  const corner = { x: line.left, y: line.y }
  const fromSlant = (end) => onChain(end, phrase) &&
    end.y < corner.y - touchTolerance
  const fromLine = (end) => onLine(end, line) &&
    end.x > corner.x + touchTolerance
  const [one, two] = hang.sides
  const [first, second] = [awayFrom(one, top), awayFrom(two, top)]
  const left = first === null || second === null ? null
    : fromSlant(first) && fromLine(second) ? one
      : fromSlant(second) && fromLine(first) ? two : null
  return left !== null && top.y > corner.y + touchTolerance &&
    hang.sides.every((side) => side.stroke.dash === null) &&
    xAtHeight(left, corner.y) < corner.x - touchTolerance
}
