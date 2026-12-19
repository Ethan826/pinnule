// G2d ruling 11 (A11): measure the first and last attachments and their
// midpoint on each stretch with modifiers, including a phrase object's
// horizontal. The matched grammatical role supplies the stretch.
// A11 measures the attachment positions, not the hanging words' ink.
import { measured } from "./fidelity-measure.mjs"

const leading = "first attachment inset"
const trailing = "last attachment inset"
const center = "modifier group center minus the stretch center"

const onStretch = (group, x) => x >= group.stretch.from &&
  (x < group.stretch.to ||
    (x === group.stretch.to && x === group.line.right))

const attachmentsOf = (context, group, words) => context.slants
  .filter((slant) => slant.chain.hang.kind === "line" &&
    slant.chain.hang.line === group.line &&
    onStretch(group, slant.chain.hang.x) &&
    words.some((word) => word.part.word === slant.part.on))
  .map((slant) => slant.chain.hang.x).sort((a, b) => a - b)

const groupFacts = (context, group) => {
  const words = context.words.filter((word) => word.group === group)
  if (group.line.stops.length <= 2 &&
    !words.some((word) => word.part.of === "object of a preposition")) return []
  const attachments = attachmentsOf(context, group, words)
  if (attachments.length === 0) return []
  // Recover the printed integer coordinates before subtracting them,
  // so a decimal exactly on an inset or center bound passes.
  const scale = 10 ** Math.round(-Math.log10(context.units.lastUnit))
  const coordinate = (x) => Math.round(x * scale)
  const tall = context.units.tall * scale
  const first = coordinate(attachments[0])
  const last = coordinate(attachments.at(-1))
  const from = coordinate(group.stretch.from)
  const to = coordinate(group.stretch.to)
  return [
    measured(context, "A11", leading, words[0], (first - from) / tall),
    measured(context, "A11", trailing, words[0], (to - last) / tall),
    measured(context, "A11", center, words[0],
      (first + last - from - to) / (2 * tall)),
  ]
}

export const attachmentFacts = (context) => context.groups
  .flatMap((group) => groupFacts(context, group))

export const attachmentTargets = [
  ["A11", leading], ["A11", trailing], ["A11", center],
]
