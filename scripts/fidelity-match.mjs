// Matches a scene's shapes to the parts parts.json lists for a sentence,
// for the fidelity check (scripts/fidelity.mjs). Level words match by
// their words, and their listed role, not where they stand, gives each
// its stretch of the line; a slant's word by its role, word and what it
// hangs from; a divider by its clause, a tick by its line's listed verb;
// a fork by what its lines are, its conjunctions in order from the top;
// joined modifiers'
// conjunctions in order from the left. A part not drawn, or a shape or
// text no part claims, is an error that names it.

import { FidelityError } from "./fidelity-svg.mjs"
import { levelSpan, nameOfText } from "./fidelity-frames.mjs"
import { isNear, ordered, touchTolerance } from "./fidelity-geometry.mjs"
import { parenthesisErrors } from "./fidelity-appositives.mjs"
import { slantsJoinedTo } from "./fidelity-joins.mjs"

const fail = (message) => { throw new FidelityError(message) }

/** A part's name in the ledger: its place in parts.json, role and word. */
export const labelOf = (part, index) =>
  `${index}: ${part.role}${part.word === undefined ? "" : ` ${part.word}`}`

const groupsOf = (line, errors) => {
  const groups = []
  let open = false
  for (const frame of [...line.texts].sort((a, b) =>
    a.origin.x - b.origin.x)) {
    const joins = open || frame.content.startsWith("(")
    if (joins && groups.length > 0) groups.at(-1).frames.push(frame)
    else if (frame.word === "") errors.push(`${nameOfText(frame)} stray`)
    else groups.push({ line, frames: [frame] })
    open = joins && !frame.content.endsWith(")")
  }
  return groups
}

/** The markers a level word's role puts before it on its line: a verb
 * stands after the subject divider, an object after the object tick too, a
 * complement after the complement tick; any other word before them all. */
const markersBefore = { verb: ["divider"], object: ["divider", "tick"],
  complement: ["divider", "complement tick"] }

const markersOn = (scene, line) => [
  ...scene.dividers.filter((one) => one.line === line)
    .map((one) => ({ kind: "divider", x: one.x })),
  ...scene.ticks.filter((one) => one.line === line)
    .map((one) => ({ kind: "tick", x: one.x })),
  ...scene.complementTicks.filter((one) => one.line === line)
    .map((one) => ({ kind: "complement tick",
      x: ordered(one.chain.segments[0]).bottom.x })),
].sort((a, b) => a.x - b.x)

/** The stretch of its line that a level word's role gives it (G0-R05):
 * from the line's start or the marker before it to the next. */
export const stretchOf = (scene, line, of) => {
  const markers = markersOn(scene, line)
  const index = markers.filter((one) =>
    (markersBefore[of] ?? []).includes(one.kind)).length
  const stops = [line.left, ...markers.map((one) => one.x), line.right]
  return { from: stops[index], to: stops[index + 1] }
}

/** The word a point on a line belongs to: the nearest word whose role
 * gives it the point's stretch, or, in a stretch with none, the fork that
 * ends it. */
export const wordAt = (line, x, forks, groups) => {
  const stops = line.stops
  const index = Math.max(0, stops.findLastIndex((stop) =>
    stop <= x + touchTolerance && stop < line.right))
  const [from, to] = [stops[index], stops[index + 1] ?? line.right]
  const inside = groups.filter((group) => group.line === line &&
    group.stretch.from === from && group.stretch.to === to)
    .flatMap((group) => group.frames.filter((frame) => frame.word !== ""))
  const gap = (frame) => {
    const span = levelSpan(frame)
    return Math.max(0, span.start - x, x - span.end)
  }
  const word = inside.sort((a, b) => gap(a) - gap(b))[0]
  const fork = forks.find((one) => [from, to].some((stop) =>
    isNear(one.point, { x: stop, y: line.y }, touchTolerance)))
  return word !== undefined ? word.word
    : fork === undefined ? null : `${fork.of} fork`
}

const roleOf = (chain) => ({
  triangle: "adverb of a whole phrase", corner: "adverb of a whole phrase",
  figure: "adverb of a whole phrase",
  leg: "modifier of a modifier",
  line: chain.objectLine === undefined ? "modifier" : "preposition",
}[chain.hang.kind])

/** A matcher over a sentence's parts: `take` claims the first unclaimed
 * part a test accepts, or records an error naming what was drawn. */
const claimsOf = (parts, errors) => {
  const taken = new Set()
  const take = (accepts, drawn) => {
    const index = parts.findIndex((part, at) => !taken.has(at) &&
      accepts(part))
    if (index < 0) {
      errors.push(`${drawn} matches no part`)
      return null
    }
    taken.add(index)
    return { part: parts[index], index, label: labelOf(parts[index], index) }
  }
  const untaken = () => parts.flatMap((part, index) => taken.has(index) ? []
    : [`part ${labelOf(part, index)} is not drawn`])
  return { take, untaken }
}

const matchLevel = (scene, take, errors) => {
  const groups = scene.lines.flatMap((line) => groupsOf(line, errors))
  const words = groups.flatMap((group) => group.frames
    .filter((frame) => frame.word !== "").map((frame) => ({ frame, group,
      line: group.line, ...take((part) => part.role === "level word" &&
        part.word === frame.word, nameOfText(frame)) })))
  for (const group of groups) {
    const head = words.find((word) => word.group === group)
    group.stretch = stretchOf(scene, group.line, head?.part?.of)
  }
  for (const fork of scene.forks) {
    const kinds = new Set(fork.tines.map((tine) => words.find((word) =>
      word.line === tine)?.part?.of))
    if (kinds.size !== 1) errors.push("a fork whose lines are mixed")
    fork.of = [...kinds][0]
  }
  return { groups, words }
}

const matchSlants = (scene, take, errors, groups) =>
  scene.wordChains.filter((chain) => chain.hang !== null).map((chain) => {
    const frame = chain.words[0]
    const role = roleOf(chain)
    const on = chain.hang.kind === "leg" ? chain.hang.leg.parent.words[0].word
      : chain.hang.kind === "line"
        ? wordAt(chain.hang.line, chain.hang.x, scene.forks, groups) : null
    const claim = take((part) => part.role === role &&
      part.word === frame.word &&
      (role === "adverb of a whole phrase" || part.on === on),
    `${role} ${nameOfText(frame)} on ${on}`)
    if (claim !== null && Boolean(claim.part.joined) !== chain.joined) {
      errors.push(`${nameOfText(frame)}: joined is not as listed`)
    }
    return { ...claim, frame, chain, role }
  })

/** The verb listed for a line's words, which its ticks stand after: found
 * by role, not by where the words stand (G0-R05). */
const verbOn = (line, words) => words.find((word) => word.line === line &&
  word.part?.of === "verb")?.part.word

const matchMarkers = (scene, take, words) => ({
  dividers: scene.dividers.map((divider) => ({ ...divider,
    ...take((part) => part.role === "subject divider" &&
      part.clause === (divider.line.dependent ? "dependent" : "main"),
    `subject divider at x ${divider.x}`) })),
  objectTicks: scene.ticks.map((tick) => ({ ...tick,
    ...take((part) => part.role === "object tick" &&
      part.after === verbOn(tick.line, words),
    `object tick at x ${tick.x}`) })),
  complementTicks: scene.complementTicks.map((tick) => {
    const { top, bottom } = ordered(tick.chain.segments[0])
    return { ...tick, top, bottom, x: bottom.x,
      ...take((part) => part.role === "complement tick" &&
        part.after === verbOn(tick.line, words),
      `complement tick at x ${bottom.x}`) }
  }),
})

const matchForks = (scene, take, errors) => {
  const forks = scene.forks.map((fork) => {
    const claim = take((part) => part.role === "fork" && part.of === fork.of,
      `fork of ${fork.of}`)
    if (claim !== null && (claim.part.direction !== fork.direction ||
      claim.part.lines !== fork.tines.length)) {
      errors.push(`fork of ${fork.of} ${fork.direction} with ` +
        `${fork.tines.length} lines, not as listed`)
    }
    return { ...claim, fork }
  })
  const center = (frame) => frame.origin.y + frame.direction.y *
    (frame.ink.start + frame.ink.end) / 2
  const conjunctions = scene.forks.flatMap((fork) =>
    [...fork.conjunctions].sort((a, b) => center(a) - center(b))
      .map((frame) => ({ frame, fork, ...take((part) =>
        part.role === "fork conjunction" && part.of === fork.of,
      nameOfText(frame)) })))
  return { forks, conjunctions }
}

const matchJoined = (scene, slants, take, errors, groups) => {
  const chains = slants.map((slant) => slant.chain)
  const dashes = scene.joinedDashed.map((dashed) => {
    const joined = slantsJoinedTo(dashed.segment, chains)
    const members = slants.filter((slant) => joined.some((one) =>
      one.chain === slant.chain))
    const hang = members[0]?.chain.hang
    const on = hang?.kind === "line"
      ? wordAt(hang.line, hang.x, scene.forks, groups) : null
    const claim = take((part) => part.role ===
      "joined modifiers dashed line" && part.on === on,
    `joined modifiers dashed line on ${on}`)
    if (claim !== null && claim.part.gaps !== joined.length - 1) {
      errors.push(`joined modifiers on ${on}: gaps not as listed`)
    }
    return { ...claim, dashed, on, line: hang?.line, members }
  })
  const conjunctions = dashes.flatMap((dash) =>
    [...dash.dashed.texts].sort((a, b) => a.origin.x - b.origin.x)
      .map((frame) => ({ frame, dash, ...take((part) =>
        part.role === "joined modifiers conjunction" && part.on === dash.on,
      nameOfText(frame)) })))
  return { dashes, conjunctions }
}

/** The scene's shapes with their parts, or an error naming each part not
 * drawn and each shape no part claims. */
export const matched = (scene, parts) => {
  const errors = []
  const { take, untaken } = claimsOf(parts, errors)
  const level = matchLevel(scene, take, errors)
  const slants = matchSlants(scene, take, errors, level.groups)
  const markers = matchMarkers(scene, take, level.words)
  const forks = matchForks(scene, take, errors)
  const joined = matchJoined(scene, slants, take, errors, level.groups)
  const connectors = scene.connectors.map((connector) => {
    const from = wordAt(connector.from, connector.chain.top.x, scene.forks,
      level.groups)
    return { ...connector, ...take((part) => part.role === "connector" &&
      part.from === from, `connector from ${from}`) }
  })
  errors.push(...parenthesisErrors(scene, level.groups, level.words),
    ...untaken())
  if (errors.length > 0) fail(errors.join("; "))
  return { scene, units: scene.units, ...level, slants, ...markers,
    forks: forks.forks, forkConjunctions: forks.conjunctions,
    joinedDashes: joined.dashes, joinedConjunctions: joined.conjunctions,
    connectors }
}
