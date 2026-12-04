// The gallery's checks (scripts/gallery.test.mjs states the rules and the
// blind spots): rendering every analysis in docs/gallery/ as `pinnule
// render` does, with each drawing's paper-panel copy (P2-T04 ruling 9),
// and everything wrong with a gallery against such fresh drawings.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { existsSync, mkdirSync, readdirSync, readFileSync, rmSync,
  writeFileSync } from "node:fs"
import { join, relative } from "node:path"
import { fileURLToPath } from "node:url"
import { requiredNames } from "./examples.mjs"

export const gallery = "docs/gallery"
export const renderings = ".build/gallery"
export const page = "README.md"
const analysisSuffix = ".json"
export const panelSuffix = "-panel.svg"

const filesUnder = (directory) =>
  readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const path = join(directory, entry.name)
    return entry.isDirectory() ? filesUnder(path) : [path]
  })

export const relativeFiles = (directory) => existsSync(directory)
  ? filesUnder(directory).map((path) => relative(directory, path)).sort()
  : []

/** A top-level `<name>.json`: an analysis, not a drawing. */
const isAnalysis = (path) =>
  path.endsWith(analysisSuffix) && !path.includes("/")

/** The names of the analyses under root, sorted after `.json` is
 * stripped, so `adverb` comes before `adverb-of-adjective` as it does in
 * the sorted list of required names (owner ruling R2). */
export const analysesIn = (root) => relativeFiles(root)
  .filter(isAnalysis)
  .map((path) => path.slice(0, -analysisSuffix.length))
  .sort()

/** Each gallery drawing as the base of P2-T04c drew it, without the font
 * (round 1, F3), kept as the plain output must stay. */
export const plainGallery = "test/fixtures/p2-t04c-plain/gallery"

/** The published previews, and the one the README shows, whose analysis
 * is committed beside it with its panel copy (P2-T04 ruling 10). */
export const previewDirectory = "docs/previews"
export const readmeDrawing = "road-to-hell"

/** This checkout's command, so a run in a scratch copy draws with it. */
const command = fileURLToPath(new URL("../bin/pinnule.mjs", import.meta.url))

/** Runs the real command and returns its stdout, failing on any error. */
const pinnule = (args) => {
  const result = spawnSync(process.execPath, [command, ...args],
    { encoding: "utf8" })
  assert.deepEqual([result.status, result.stderr], [0, ""], args.join(" "))
  return result.stdout
}

/** The drawing with one paper rectangle the size of its viewBox inserted
 * after its first line, the README's panel, and nothing else changed. */
export const panelOf = (drawing) => {
  const [first, ...rest] = drawing.split("\n")
  const [x, y, width, height] =
    /viewBox="([^"]+)"/.exec(first)[1].split(" ")
  const rect = `<rect x="${x}" y="${y}" width="${width}" ` +
    `height="${height}" rx="4" fill="#f6efe1"/>`
  return [first, rect, ...rest].join("\n")
}

export const isPanel = (path) => path.endsWith(panelSuffix)

/** Writes the panel copy beside each drawing under `into`. */
const withPanels = (into) => {
  for (const path of relativeFiles(into).filter((file) => !isPanel(file))) {
    writeFileSync(join(into, path.replace(/\.svg$/, panelSuffix)),
      panelOf(readFileSync(join(into, path), "utf8")))
  }
}

/** The switch that embeds the font in a drawing (P2-T04c ruling 3: every
 * published drawing has it). */
export const embedFont = ["--embed-font"]

/** Draws each analysis under root into `into` with the switches given,
 * as the gallery holds it with `embedFont`, with each drawing's panel
 * copy. */
export const render = (root, into, switches = embedFont) => {
  rmSync(into, { recursive: true, force: true })
  mkdirSync(into, { recursive: true })
  for (const name of analysesIn(root)) {
    const file = join(root, `${name}${analysisSuffix}`)
    const { alternatives } = JSON.parse(readFileSync(file, "utf8"))
    if (alternatives.length === 1) {
      writeFileSync(join(into, `${name}.svg`),
        pinnule(["render", file, ...switches]))
    } else {
      pinnule(["render", file, "--out-dir", join(into, name), ...switches])
    }
  }
  withPanels(into)
}

/** The embedded font's `<style>` element and its line ending. */
const styleElement = /<style>[\s\S]*?<\/style>\n/g

/** The drawing without its embedded font's style element. */
export const withoutFontFace = (drawing) => drawing.replace(styleElement, "")

const fontFace = new RegExp(String.raw`^<style>@font-face \{ ` +
  String.raw`font-family: "([^"\\]*)"; (?:font-weight: [0-9.]+; )?` +
  String.raw`src: url\("data:font\/woff;base64,([A-Za-z0-9+/]*={0,2})"\) ` +
  String.raw`format\("woff"\); \}<\/style>$`)

/** The first family each `font-family` attribute names, unquoted. */
const familiesNamed = (drawing) => [...drawing.matchAll(
  /font-family="&quot;([^&]*)&quot;/g)].map(([, family]) => family)

/**
 * Everything wrong with a drawing's embedded font, against the WOFF's
 * bytes: it must hold exactly one style element and one `@font-face`,
 * written as `pinnule render --embed-font` writes it, whose data decodes to
 * the WOFF byte for byte, under the family every label names first.
 */
export const fontFaceFindings = (drawing, woff) => {
  const styles = drawing.match(styleElement) ?? []
  const faces = drawing.split("@font-face").length - 1
  const parsed = styles.length === 1
    ? fontFace.exec(styles[0].slice(0, -1)) : null
  const families = [...new Set(familiesNamed(drawing))]
  return [
    ...(styles.length === 1 ? []
      : [`${styles.length} style elements, not 1`]),
    ...(faces === 1 ? [] : [`${faces} @font-face rules, not 1`]),
    ...(styles.length === 1 && parsed === null
      ? ["the style element is not one @font-face rule"] : []),
    ...(parsed !== null && !Buffer.from(parsed[2], "base64").equals(woff)
      ? ["the embedded data is not the WOFF"] : []),
    ...(parsed !== null && (families.length !== 1 ||
      families[0] !== parsed[1])
      ? [`the face is ${parsed[1]}; the labels name ${families}`] : []),
  ]
}

/** A fenced code block from its opening line to its closing fence or the
 * end of the page. `\x60` is a backtick. */
const fencedBlock = new RegExp(String.raw`^ {0,3}((\x60|~)\2{2,})[^\n]*\n` +
  String.raw`[\s\S]*?(?:^ {0,3}\1\2*[ \t]*$|$(?![\s\S]))`, "gm")

/**
 * The page without what Markdown does not render as images or links: HTML
 * comments (an unclosed one runs to the end), fenced code blocks (an
 * unclosed one runs to the end), indented code lines and code spans. It
 * only removes text, so it can hide a drawing but never reveal one.
 */
const renderedText = (text) => text
  .replace(/<!--[\s\S]*?(?:-->|$)/g, "")
  .replace(fencedBlock, "")
  .replace(/^(?: {4}|\t).*$/gm, "")
  .replace(/(`+)[\s\S]*?\1/g, "")

/**
 * What a run of backslashes and an optional `!` before `[` make: an image
 * when the backslashes pair off, a link when they escape the `!` or pair off
 * with no `!`, and plain text when they escape the `[`.
 */
const kindOf = (slashes, bang) => slashes.length % 2 === 0
  ? (bang === "!" ? "image" : "link") : (bang === "!" ? "link" : "text")

/** The targets of every Markdown image, or of every plain link, on a page. */
const targetsOf = (text, images) => [...renderedText(text).matchAll(
  /(\\*)(!?)\[[^\]]*\]\(([^)\s]+)\)/g)]
  .filter(([, slashes, bang]) =>
    kindOf(slashes, bang) === (images ? "image" : "link"))
  .map(([, , , target]) => target)

const sameBytes = (left, right) =>
  readFileSync(left).equals(readFileSync(right))

/** Everything wrong with the gallery at root, against fresh drawings. */
export const findingsFor = (root, drawings) => {
  const drawn = relativeFiles(drawings)
  const committed = relativeFiles(root).filter((path) =>
    path !== page && !isAnalysis(path))
  const analyses = analysesIn(root)
  const text = existsSync(join(root, page))
    ? readFileSync(join(root, page), "utf8") : ""
  const [shown, linked] = [targetsOf(text, true), targetsOf(text, false)]
  const expected = [...requiredNames].sort()
  return [
    ...(analyses.join() === expected.join() ? []
      : [`analyses are ${analyses.join(", ")}; expected ${expected}`]),
    ...drawn.filter((path) => !committed.includes(path))
      .map((path) => `${path} is drawn but not committed`),
    ...committed.filter((path) => !drawn.includes(path))
      .map((path) => `${path} is committed but not drawn`),
    ...drawn.filter((path) => committed.includes(path) &&
      !sameBytes(join(root, path), join(drawings, path)))
      .map((path) => `${path} differs from its drawing`),
    ...drawn.filter((path) => isPanel(path) && !shown.includes(path))
      .map((path) => `${page} does not show ${path}`),
    ...analyses.map((name) => `${name}${analysisSuffix}`)
      .filter((path) => !linked.includes(path))
      .map((path) => `${page} does not link ${path}`),
  ]
}
