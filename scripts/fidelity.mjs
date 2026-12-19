// Fidelity gate (G0, docs/plans/2026-12-16-g0-fidelity-check-task.md):
// do Pinnule's drawings look like Reed and Kellogg's? For each of fourteen
// sentences the *Key* prints, it draws the sentence fresh
// (`node bin/pinnule.mjs render <analysis> --font eb-garamond`, its
// standard output, never a kept SVG), reads the SVG alone, and measures it
// as the scans were measured: facts F1 to F21 and A11 of
// docs/corpus/print/targets.json, in tall letters (the height of "d" in
// the font's outline), with words measured by their ink from
// docs/corpus/print/glyphs.json, whose font file's hash it verifies. Each
// drawn text is matched to a part in docs/corpus/print/parts.json, taken
// from the analyses, and each stroke sorted by how it stands to the texts
// and to the other strokes. A part is found by what it is and where it
// stands to the others, not by the property a fact measures, so a part
// drawn with an end up to a tall letter off, or turned up to 30 degrees,
// is still measured (R20); a level word's stretch comes from its listed
// role. Every text must select EB Garamond at the glyphs' weight with
// kerning and ligatures off, and every shape be stroked black and unfilled,
// as the ink and strokes are measured on those terms. "Exactly" allows two
// units of the last decimal the drawing prints. It shares no code with the
// layout.
//
// Three outcomes are kept apart: a departure (a part drawn, but not as
// the print draws it), and errors (a part not drawn, a shape or text no
// part claims, a document it cannot read, a missing file, target or
// sentence). Errors always fail. Departures fail unless the ledger,
// docs/corpus/print/departures.json, lists each exactly, and every entry
// is still a departure and is in departures-start.json
// (scripts/fidelity-ledger.mjs).
//
//   node scripts/fidelity.mjs           the ledger's verdict
//   node scripts/fidelity.mjs --raw     fails on any departure, and reads
//                                       no ledger file
//   node scripts/fidelity.mjs --table   every value beside its target,
//                                       then the ledger's verdict
//
// Blind spots: beauty and overall balance; any relation between parts
// that F1 to F21 and A11 do not name; sentences other than these fourteen;
// blocked
// connectors (A9), which none of them has; shapes Pinnule does not write
// today (F16's figure, R26, is read as the strokes that fit no other role
// joined to the adverb's slant, an upright one only where it runs from
// the preposition's slant to the adverb's); a part drawn farther off than
// R23's reach, which is an error, not a departure; a text turned off its
// line, which only F17 and F10 see. It refuses a stroke drawn twice or
// along another, an appositive's parentheses missing or misplaced, a
// character XML forbids, a root outside the SVG namespace, and a viewBox
// that does not show every stroke and word.

import { execFileSync } from "node:child_process"
import { existsSync, readFileSync } from "node:fs"
import { FidelityError } from "./fidelity-svg.mjs"
import { drawingOf } from "./fidelity-drawing.mjs"
import { checkFontBytes, checkTextFont, familyOf }
  from "./fidelity-glyphs.mjs"
import { sceneOf } from "./fidelity-scene.mjs"
import { labelOf, matched } from "./fidelity-match.mjs"
import { targetOf } from "./fidelity-measure.mjs"
import { lineFacts, lineTargets } from "./fidelity-facts-lines.mjs"
import { shapeFacts, shapeTargets } from "./fidelity-facts-shapes.mjs"
import { wordFacts, wordTargets } from "./fidelity-facts-words.mjs"
import { attachmentFacts, attachmentTargets }
  from "./fidelity-facts-attachments.mjs"
import { entriesOf, keyOf, ledgerFindings } from "./fidelity-ledger.mjs"

const printDirectory = "docs/corpus/print"
export const paths = {
  targets: `${printDirectory}/targets.json`,
  glyphs: `${printDirectory}/glyphs.json`,
  parts: `${printDirectory}/parts.json`,
  ledger: `${printDirectory}/departures.json`,
  start: `${printDirectory}/departures-start.json`,
}

/** The sentences the check must draw, each printed in the *Key*. */
export const sentenceIds = ["C02", "C06", "C07", "C08", "C09", "C12", "C13",
  "C14", "C16", "C19", "C22", "C23", "D02", "D09"]

/** Every target any fact reads. */
export const allTargets = [...shapeTargets, ...lineTargets, ...wordTargets,
  ...attachmentTargets]

/** Every measurement of one drawing, or an error naming what is wrong. */
export const measureDrawing = (source, parts, glyphs, targets) => {
  const drawing = drawingOf(source)
  for (const font of drawing.fonts) {
    checkFontBytes(glyphs, Buffer.from(font, "base64"), "the embedded font")
  }
  const family = familyOf(glyphs)
  for (const text of drawing.texts) checkTextFont(family, text)
  const context = { ...matched(sceneOf(drawing, glyphs), parts), targets }
  return [...shapeFacts(context), ...lineFacts(context),
    ...wordFacts(context), ...attachmentFacts(context)]
}

/** Errors in the supplied files before any drawing is read. */
export const inputErrors = (targets, sentences) => {
  const errors = []
  for (const [fact, measure] of allTargets) {
    try { targetOf(targets, fact, measure) } catch (error) {
      errors.push(error.message)
    }
  }
  const ids = sentences.map((sentence) => sentence.id)
  for (const id of sentenceIds.filter((one) => !ids.includes(one))) {
    errors.push(`parts.json has no sentence ${id}`)
  }
  for (const id of new Set(ids.filter((one, index) =>
    ids.indexOf(one) !== index))) {
    errors.push(`parts.json lists sentence ${id} more than once`)
  }
  for (const id of ids.filter((one) => !sentenceIds.includes(one))) {
    errors.push(`parts.json has a sentence the check does not draw: ${id}`)
  }
  return errors
}

/** What the ledger may name: sentences, facts with measures, parts. */
export const knownOf = (targets, sentences) => ({
  sentences: new Set(sentences.map((sentence) => sentence.id)),
  facts: new Map(targets.facts.map((fact) => [fact.id,
    new Set(fact.measures.map((one) => one.measure))])),
  parts: new Map(sentences.map((sentence) => [sentence.id,
    new Set(sentence.parts.map(labelOf))])),
})

const readJson = (path) => JSON.parse(readFileSync(path, "utf8"))
const entriesAt = (path) =>
  existsSync(path) ? entriesOf(readJson(path).entries) : null

/** A sentence drawn fresh, the command's standard output. */
export const render = (analysis) => execFileSync(process.execPath,
  ["bin/pinnule.mjs", "render", analysis, "--font", "eb-garamond"],
  { encoding: "utf8", maxBuffer: 1 << 28, stdio: ["ignore", "pipe", "pipe"] })

const measureSentence = (sentence, glyphs, targets) => {
  try {
    const measurements = measureDrawing(render(sentence.analysis),
      sentence.parts, glyphs, targets)
    return { measurements: measurements.map((one) =>
      ({ sentence: sentence.id, ...one })), errors: [] }
  } catch (error) {
    const message = error instanceof FidelityError ? error.message
      : `cannot draw: ${error.message}`
    return { measurements: [], errors: [`${sentence.id}: ${message}`] }
  }
}

const valueText = (value) => typeof value === "number"
  ? value.toFixed(3) : String(value)

/** One line of the table. */
export const tableLine = (one) => [one.sentence, one.fact, one.measure,
  one.part, one.at ?? "-", `${valueText(one.value)} ${one.unit}`,
  one.expected === null ? `${one.min ?? "-"} to ${one.max ?? "-"}`
    : String(one.expected), one.verdict + (one.note ? ` (${one.note})` : "")]
  .join(" | ")

/** The run's findings: errors, then the ledger's or every departure. */
export const verdictOf = ({ errors, measurements, ledger, start, known,
  raw }) => {
  const departures = measurements.filter((one) =>
    one.verdict === "departure")
  const keys = measurements.map(keyOf)
  const twice = [...new Set(keys.filter((key, index) =>
    keys.indexOf(key) !== index))].map((key) => `measured twice: ${key}`)
  const findings = raw ? departures.map((one) => `departure: ${keyOf(one)}`)
    : ledgerFindings({ departures, ledger, start, known })
  return { departures, findings: [...errors, ...twice, ...findings] }
}

const main = (flags) => {
  const [targets, glyphs, partsFile] = [paths.targets, paths.glyphs,
    paths.parts].map(readJson)
  const errors = inputErrors(targets, partsFile.sentences)
  try { checkFontBytes(glyphs, readFileSync(glyphs.from), glyphs.from) }
  catch (error) { errors.push(error.message) }
  const results = errors.length > 0 ? [] : partsFile.sentences.map(
    (sentence) => measureSentence(sentence, glyphs, targets))
  const measurements = results.flatMap((result) => result.measurements)
  if (flags.includes("--table")) {
    for (const one of measurements) console.log(tableLine(one))
  }
  const raw = flags.includes("--raw")
  const { departures, findings } = verdictOf({ measurements,
    errors: [...errors, ...results.flatMap((result) => result.errors)],
    ledger: raw ? null : entriesAt(paths.ledger),
    start: raw ? null : entriesAt(paths.start),
    known: knownOf(targets, partsFile.sentences), raw })
  for (const finding of findings) console.error(finding)
  console.log(`fidelity: ${results.length} sentences, ` +
    `${measurements.length} measurements, ${departures.length} departures,` +
    ` ${findings.length} findings: ${findings.length === 0 ? "PASS"
      : "FAIL"}`)
  return findings.length === 0 ? 0 : 1
}

if (import.meta.main) process.exitCode = main(process.argv.slice(2))
