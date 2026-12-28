// Which slants a level stroke joins, for the fidelity check
// (scripts/fidelity.mjs; G4b ruling 3). Finding the joined modifiers'
// dashed lines (fidelity-scene.mjs), marking their slants as joined
// (fidelity-attach.mjs) and counting their gaps (fidelity-match.mjs) all
// read this one answer, so the three cannot disagree.
//
// A slant joins a level stroke if one of its joints, where two of its
// collinear strokes meet, lies on the stroke, or if an end of the stroke
// lies on the slant itself, below the slant's top. The print draws every
// slant of a group as one stroke through the dashed line, and Pinnule
// draws the last one so: that slant has no joint, and the dashed line
// ends on it. A joint is read within the touch tolerance of the stroke.
// An end lies on the slant if it lies within the touch tolerance of the
// slant's own line, at right angles, and its foot on that line lies more
// than the join tolerance below the slant's top and no more than that
// past its lower end, both measured along the slant (ruling R18). So an
// end at the slant's top, where a leg meets the slant it carries, is no
// join, and an end on the slant's line past its lower end is none either.

import { distanceToLine, distanceToSegment, dot, joinTolerance, lengthOf,
  minus, touchTolerance } from "./fidelity-geometry.mjs"

const meets = (point, segment) =>
  distanceToSegment(point, segment) <= touchTolerance

/** Whether one of the chain's joints lies on the stroke. */
const jointOn = (chain, segment) =>
  chain.joints.some((joint) => meets(joint, segment))

/** How far along the slant, from its top, a point's foot lies. */
const footAlong = (point, chain) => {
  const along = minus(chain.bottom, chain.top)
  return dot(minus(point, chain.top), along) / lengthOf(along)
}

/** Whether a point lies on the chain's slant, below its top. */
const onSlant = (point, chain) => {
  const line = { from: chain.top, to: chain.bottom }
  const foot = footAlong(point, chain)
  const reach = lengthOf(minus(chain.bottom, chain.top))
  return distanceToLine(point, line) <= touchTolerance &&
    foot > joinTolerance &&
    foot <= reach + joinTolerance
}

/** Whether an end of the stroke lies on the chain, below its top. */
const endOn = (chain, segment) =>
  [segment.from, segment.to].some((end) => onSlant(end, chain))

/** The slants a level stroke joins, each once, with whether one of its
 * joints lies on the stroke, in the order the chains are given. */
export const slantsJoinedTo = (segment, chains) => chains.flatMap((chain) => {
  const joint = jointOn(chain, segment)
  return joint || endOn(chain, segment) ? [{ chain, joint }] : []
})

/** Whether the slants a stroke joins make it a joined modifiers' dashed
 * line: two or more, at least one with a joint on it, so that a level
 * stroke whose ends merely lie on two unbroken slants, as a leg's might,
 * is not taken for one. */
export const joinsAGroup = (joined) =>
  joined.length >= 2 && joined.some((one) => one.joint)
