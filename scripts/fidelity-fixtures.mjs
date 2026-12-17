// Helpers for the fidelity check's tests: the hand-written drawings in
// scripts/fixtures/fidelity/, each with a known answer, and their twins,
// each wrong in one respect, made by replacing text that occurs exactly
// once. The real targets and glyphs are read, so a test fails if either
// changes under it.

import assert from "node:assert/strict"
import { cpSync, mkdtempSync, readdirSync, readFileSync, rmSync,
  writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { measureDrawing, paths } from "./fidelity.mjs"
import { directionOf } from "./fidelity-geometry.mjs"

export const fixtures = "scripts/fixtures/fidelity"
export const readJson = (path) => JSON.parse(readFileSync(path, "utf8"))
export const targets = readJson(paths.targets)
export const glyphs = readJson(paths.glyphs)
export const fixtureParts = readJson(`${fixtures}/parts.json`)

/** A text's font attributes as the fixtures write them: EB Garamond at 16
 * to the em, kerning and ligatures off. */
export const fontAttributes = ' font-size="16.00" font-family="EB Garamond"' +
  ' style="font-kerning: none; font-variant-ligatures: none"'

/** A text element at a place, turned by `turn` degrees if given. */
export const textAt = (x, y, word, turn) => `<text x="${x}" y="${y}"` +
  (turn === undefined ? "" : ` transform="rotate(${turn} ${x} ${y})"`) +
  `${fontAttributes}>${word}</text>`

/** A light slant from (x, y) at `degrees` with a word on it, as the
 * fixtures draw one: 43.18 long, the word 10.70 along it and 1.88 above. */
export const slantedWord = (x, y, degrees, word) => {
  const at = (number) => number.toFixed(2)
  const { x: across, y: down } = directionOf(degrees)
  const [startX, startY] = [Number(x), Number(y)]
  return `<line x1="${x}" y1="${y}" x2="${at(startX + 43.18 * across)}" ` +
    `y2="${at(startY + 43.18 * down)}" stroke="black" stroke-width="0.75"/>` +
    `\n${textAt(at(startX + 10.7 * across + 1.88 * down), at(startY + 10.7 *
      down - 1.88 * across), word, degrees.toFixed(2))}`
}

/** A fixture's SVG text. */
export const drawingNamed = (name) =>
  readFileSync(`${fixtures}/${name}.svg`, "utf8")

/** The text with each `[from, to]` replaced; each `from` must occur once. */
export const twin = (source, edits) => edits.reduce((text, [from, to]) => {
  assert.equal(text.split(from).length, 2, `"${from}" is not unique`)
  return text.replace(from, to)
}, source)

/** Every measurement of a fixture's twin, through `measure` (the checker's
 * own `measureDrawing`, or a mutant's). */
export const measureTwin = (name, edits = [], parts = name,
  measure = measureDrawing) =>
  measure(twin(drawingNamed(name), edits), fixtureParts[parts], glyphs,
    targets)

/** A closing fork of two lines, `up` above the main line and `down` below
 * it, its arms at `top` and `bottom` degrees, its dashed line through the
 * upper corner's x; its parts are fixtureParts["tall fork"]. */
export const forkDrawing = ({ up, down, top, bottom }) => {
  const at = (number) => number.toFixed(2)
  const cornerX = (height, degrees) =>
    100 - height / Math.tan(degrees * Math.PI / 180)
  const [upper, lower] = [cornerX(up, top), cornerX(down, bottom)]
  const line = (x1, y1, x2, y2, width, extra = "") =>
    `<line x1="${at(x1)}" y1="${at(y1)}" x2="${at(x2)}" y2="${at(y2)}" ` +
    `stroke="black" stroke-width="${width}"${extra}/>`
  return ['<svg xmlns="http://www.w3.org/2000/svg" ' +
    'viewBox="-20 -70 260 140">',
    line(0, -up, upper, -up, "1.50"), line(0, down, lower, down, "1.50"),
    line(upper, -up, 100, 0, "0.75"), line(lower, down, 100, 0, "0.75"),
    line(upper, -up, upper, down, "0.75", ' stroke-dasharray="4.00 2.00"'),
    textAt(at(10), at(-up - 2.25), "Bob"), textAt(at(10), at(down - 2.25),
      "Jim"), textAt(at(upper + 0.8), "-11.74", "and", "90.00"),
    line(100, 0, 200, 0, "1.50"), line(150, -8.07, 150, 8.07, "1.50"),
    textAt("163.47", "-2.25", "saw"), "</svg>"].join("\n")
}

/** Every measurement of a fork drawn by `forkDrawing`. */
export const measureFork = (shape, measure = measureDrawing) =>
  measure(forkDrawing(shape), fixtureParts["tall fork"], glyphs, targets)

/** The one measurement of a fact, measure, part and place. */
export const pick = (measurements, { fact, measure, part, at = null }) => {
  const found = measurements.filter((one) => one.fact === fact &&
    one.part === part && one.at === at &&
    (measure === undefined || one.measure === measure))
  assert.equal(found.length, 1,
    `${found.length} measurements of ${fact} ${measure ?? ""} on ${part}`)
  return found[0]
}

/** Asserts a measurement's verdict and, if given, its value to 3 places. */
export const expectMeasure = (measurements, query, verdict, value) => {
  const found = pick(measurements, query)
  assert.equal(found.verdict, verdict,
    `${query.fact} on ${query.part}: ${found.value}`)
  if (typeof value === "number") {
    assert.ok(Math.abs(found.value - value) < 0.001,
      `${query.fact} on ${query.part}: ${found.value}, not ${value}`)
  } else if (value !== undefined) assert.equal(found.value, value)
  return found
}

/** Every measurement of a fact on a part, whatever its measure or place. */
export const measurementsOf = (measurements, fact, part) =>
  measurements.filter((one) => one.fact === fact && one.part === part)

/** What the checker says of one fact, measure, part and place: its verdict,
 * "no measurement", or the error it raises instead. */
export const outcomeOf = (run, { fact, measure, part, at }) => {
  try {
    const found = run().filter((one) => one.fact === fact &&
      one.part === part &&
      (measure === undefined || one.measure === measure) &&
      (at === undefined || one.at === at))
    return found.length === 0 ? "no measurement"
      : found.length > 1 ? "measured more than once" : found[0].verdict
  } catch (error) {
    return `error: ${error.message}`
  }
}

/** `use` called with the directory of a copy of the checker with one text
 * of one module replaced (it must occur exactly once). */
export const withMutant = async ({ module, from, to }, use) => {
  const copy = mkdtempSync(join(tmpdir(), "fidelity-mutant-"))
  try {
    for (const name of readdirSync("scripts").filter((file) =>
      /^fidelity[-.].*mjs$/.test(file) && !file.endsWith(".test.mjs"))) {
      cpSync(join("scripts", name), join(copy, name))
    }
    const path = join(copy, module)
    const source = readFileSync(path, "utf8")
    assert.equal(source.split(from).length, 2, `"${from}" not once`)
    writeFileSync(path, source.replace(from, to))
    return await use(copy)
  } finally {
    rmSync(copy, { recursive: true, force: true })
  }
}

/** A copy of the checker with one text of one module replaced, and the
 * copy's module `entry` loaded. */
export const mutantOf = (change, entry = "fidelity.mjs") =>
  withMutant(change, (copy) => import(join(copy, entry)))

/** The departures among measurements, as `fact part at` strings. */
export const departuresOf = (measurements) => measurements
  .filter((one) => one.verdict === "departure")
  .map((one) => `${one.fact} ${one.part} ${one.at ?? ""}`.trim())
