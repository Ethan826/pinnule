// Hand-made slants and level strokes for the tests of which slants a
// stroke joins (scripts/fidelity-joins.test.mjs; G4b ruling 3 and the
// coordinator's ruling R18), each read through the module given, so that a
// mutant of scripts/fidelity-joins.mjs can be read the same way.

const segment = (from, to) => ({ from, to })
const stroke = segment({ x: 0, y: 10 }, { x: 20, y: 10 })
const chain = (name, segments, joints) => ({ name, segments,
  top: segments[0].from, bottom: segments.at(-1).to, joints })
/** Through the stroke's right end, unbroken. */
const through = chain("through", [segment({ x: 15, y: 0 },
  { x: 25, y: 20 })], [])
/** Broken at the stroke's left end, which is also on it. */
const broken = chain("broken", [segment({ x: -5, y: 0 }, { x: 0, y: 10 }),
  segment({ x: 0, y: 10 }, { x: 5, y: 20 })], [{ x: 0, y: 10 }])
/** Its top at the stroke's right end. */
const topped = chain("topped", [segment({ x: 20, y: 10 },
  { x: 25, y: 20 })], [])
/** Ending above the stroke, which meets only its line's extension. */
const short = chain("short", [segment({ x: 15, y: 0 }, { x: 19, y: 8 })],
  [])

/** The slants the stroke joins, by name, with whether a joint is on it. */
export const joinedNames = (module) => module.slantsJoinedTo(stroke,
  [broken, through, topped, short]).map((one) =>
  `${one.chain.name} ${one.joint}`).join(", ")

/** A slant from (0, 0) to (5, 10), and a level stroke ending just below
 * its top, on it, and one ending just past its lower end, on its line's
 * extension: each end 0.15 across and 0.3 down from the slant's end, so
 * its foot lies about 0.34 along the slant from it. */
const steep = chain("steep", [segment({ x: 0, y: 0 }, { x: 5, y: 10 })], [])
const belowTop = segment({ x: -10, y: 0.3 }, { x: 0.15, y: 0.3 })
const pastEnd = segment({ x: 5.15, y: 10.3 }, { x: 20, y: 10.3 })
/** Two level strokes ending on the slant's line itself, past its lower
 * end by about 0.0300 and 0.0600 along it: within the join tolerance of
 * 0.05, which R18 allows past the lower end, and outside it. */
const justPast = segment({ x: 5.0134, y: 10.0268 }, { x: 20, y: 10.0268 })
const farPast = segment({ x: 5.0268, y: 10.0537 }, { x: 20, y: 10.0537 })

/** How many slants each of the four strokes joins: "1, 0, 1, 0" when the
 * end below the top is read, the end about 0.34 past the lower end is
 * not, the end 0.03 past it is, and the end 0.06 past it is not. */
export const nearAsRead = "1, 0, 1, 0"

/** What nearEnds says of the four strokes through the module given. */
export const nearEnds = (module) =>
  [belowTop, pastEnd, justPast, farPast].map((one) =>
    `${module.slantsJoinedTo(one, [steep]).length}`).join(", ")
