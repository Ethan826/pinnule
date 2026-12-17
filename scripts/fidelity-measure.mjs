// Targets, verdicts and the lengths shared by the fidelity check's facts
// (scripts/fidelity.mjs). A measured value passes when it lies in its
// target's range, both ends included; a target whose two ends are equal
// ("exactly") allows only what rounding explains, two units of the last
// decimal the drawing prints (0.02 user units at two decimals, 0.002 at
// three; `units.rounding`), in the target's own unit.

import { FidelityError } from "./fidelity-svg.mjs"
import { dot, minus, plus, times } from "./fidelity-geometry.mjs"
import { chainDirection } from "./fidelity-strokes.mjs"

const fail = (message) => { throw new FidelityError(message) }

/** A fact's target for one measure, or an error naming the missing one. */
export const targetOf = (targets, fact, measure) => {
  const entry = targets.facts.find((one) => one.id === fact) ??
    fail(`targets.json has no fact ${fact}`)
  const found = entry.measures.find((one) => one.measure === measure) ??
    fail(`targets.json has no measure "${measure}" under ${fact}`)
  return { fact, ...found }
}

const userUnitsPer = (unit, units) => ({
  "tall letters": units.tall, "x-heights": units.xHeight, em: units.em,
  "sixteenths of an em": units.sixteenth,
}[unit] ?? null)

/** Whether a value meets its target. */
export const meets = (target, value, units) => {
  if (value === null || value === undefined) return false
  if (target.expected !== undefined) return value === target.expected
  const scale = userUnitsPer(target.unit, units)
  if (target.min !== null && target.min === target.max && scale !== null) {
    return Math.abs(value - target.min) <= units.rounding / scale
  }
  return (target.min === null || value >= target.min) &&
    (target.max === null || value <= target.max)
}

/** A measurement of one part. `options.at` names where on the part,
 * `options.excuse` lets a value past the maximum pass, `options.fails`
 * forces a departure with its reason. */
export const measured = (context, fact, measure, item, value,
  options = {}) => {
  const target = targetOf(context.targets, fact, measure)
  const beyond = options.excuse === true && target.max !== null &&
    value !== null && value > target.max
  const passes = options.fails === undefined &&
    (meets(target, value, context.units) || beyond)
  return {
    fact, measure, part: item.label, at: options.at ?? null, value,
    unit: target.unit, min: target.min ?? null, max: target.max ?? null,
    expected: target.expected ?? null,
    verdict: passes ? "pass" : "departure",
    note: options.fails ?? (beyond ? "past a crossing" : null),
  }
}

/** A length in user units as tall letters. */
export const inTall = (context, length) => length / context.units.tall

/** Where a word's slant starts: where it leaves its line's lower edge, a
 * leg's corner, the foot of its triangle, or its own top on a figure or a
 * corner. */
export const slantStart = (chain) => {
  const direction = chainDirection(chain)
  const { hang } = chain
  if (hang.kind === "leg") return hang.leg.corner
  if (hang.kind === "triangle") {
    return [...hang.triangle.corners].sort((a, b) => b.y - a.y)[0]
  }
  if (hang.kind === "corner" || hang.kind === "figure") return chain.top
  const edge = hang.line.y + hang.line.width / 2
  return plus(chain.top, times(direction, (edge - chain.top.y) / direction.y))
}

/** How far a point lies along a chain from a start. */
export const along = (chain, start, point) =>
  dot(minus(point, start), chainDirection(chain))
