// Gallery test (T05 ruling 6). docs/gallery/ holds one analysis per
// construct of the examples gate's table, as <name>.json, and its drawings
// exactly as `pinnule render` writes them in EB Garamond: <name>.svg for one
// alternative, <name>/1.svg, <name>/2.svg and so on for several. This test
// renders every analysis through bin/pinnule.mjs into .build/gallery/ and
// requires the committed drawings to be exactly that set (no missing, extra
// or misnamed file), byte for byte, and README.md to show every drawing and
// link every analysis. Besides README.md and the top-level analyses, any
// other file, a nested .json included, is reported.
//
// Blind spot: it cannot judge whether a drawing looks right or a caption is
// true; the owner judges those by eye. It reads the page's Markdown image
// and link syntax only, not HTML, and leaves out what Markdown would not
// render as an image or link: HTML comments, code blocks, code spans and a
// backslash-escaped `!` or `[`.
// It does not resolve reference-style links.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { cpSync, existsSync, mkdirSync, mkdtempSync, readdirSync,
  readFileSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join, relative } from "node:path"
import { describe, it } from "node:test"
import { requiredNames } from "./examples.mjs"

const gallery = "docs/gallery"
const renderings = ".build/gallery"
const page = "README.md"
const analysisSuffix = ".json"

const filesUnder = (directory) =>
  readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const path = join(directory, entry.name)
    return entry.isDirectory() ? filesUnder(path) : [path]
  })

const relativeFiles = (directory) => existsSync(directory)
  ? filesUnder(directory).map((path) => relative(directory, path)).sort()
  : []

/** A top-level `<name>.json`: an analysis, not a drawing. */
const isAnalysis = (path) =>
  path.endsWith(analysisSuffix) && !path.includes("/")

/** The names of the analyses under root, sorted after `.json` is
 * stripped, so `adverb` comes before `adverb-of-adjective` as it does in
 * the sorted list of required names (owner ruling R2). */
const analysesIn = (root) => relativeFiles(root)
  .filter(isAnalysis)
  .map((path) => path.slice(0, -analysisSuffix.length))
  .sort()

/** Runs the real command and returns its stdout, failing on any error. */
const pinnule = (args) => {
  const result = spawnSync(process.execPath, ["bin/pinnule.mjs", ...args],
    { encoding: "utf8" })
  assert.deepEqual([result.status, result.stderr], [0, ""], args.join(" "))
  return result.stdout
}

/** Draws each analysis under root into `into`, as the gallery holds it. */
const render = (root, into) => {
  rmSync(into, { recursive: true, force: true })
  mkdirSync(into, { recursive: true })
  for (const name of analysesIn(root)) {
    const file = join(root, `${name}${analysisSuffix}`)
    const { alternatives } = JSON.parse(readFileSync(file, "utf8"))
    if (alternatives.length === 1) {
      writeFileSync(join(into, `${name}.svg`), pinnule(["render", file]))
    } else {
      pinnule(["render", file, "--out-dir", join(into, name)])
    }
  }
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
const findingsFor = (root, drawings) => {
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
    ...drawn.filter((path) => !shown.includes(path))
      .map((path) => `${page} does not show ${path}`),
    ...analyses.map((name) => `${name}${analysisSuffix}`)
      .filter((path) => !linked.includes(path))
      .map((path) => `${page} does not link ${path}`),
  ]
}

/** The findings for a copy of the gallery with one change made. */
const findingsAfter = (change) => {
  const copy = mkdtempSync(join(tmpdir(), "gallery-"))
  cpSync(gallery, copy, { recursive: true })
  change(copy)
  const findings = findingsFor(copy, renderings)
  rmSync(copy, { recursive: true, force: true })
  return findings
}

const editPage = (edit) => (copy) => writeFileSync(join(copy, page),
  edit(readFileSync(join(copy, page), "utf8")))

describe("gallery", () => {
  render(gallery, renderings)

  it("is exactly what pinnule render draws from its analyses", () => {
    assert.deepEqual(findingsFor(gallery, renderings), [])
    const drawn = relativeFiles(renderings)
    assert.ok(drawn.length > requiredNames.length, drawn.join(", "))
    assert.ok(drawn.includes("alternatives/2.svg"), drawn.join(", "))
  })

  it("orders analyses by name, not by file name", () => {
    const copy = mkdtempSync(join(tmpdir(), "gallery-order-"))
    for (const name of ["adverb-of-adjective", "adverb", "adverb-of-adverb"]) {
      writeFileSync(join(copy, `${name}${analysisSuffix}`), "{}")
    }
    const names = analysesIn(copy)
    rmSync(copy, { recursive: true, force: true })
    assert.deepEqual(names, ["adverb", "adverb-of-adjective",
      "adverb-of-adverb"])
  })

  it("fails when one drawing differs by a byte", () => {
    const edited = (copy) => {
      const path = join(copy, "noun-subject.svg")
      const bytes = readFileSync(path)
      bytes[bytes.length - 2] ^= 1
      writeFileSync(path, bytes)
    }
    assert.deepEqual(findingsAfter(edited),
      ["noun-subject.svg differs from its drawing"])
  })

  it("fails when one alternative's drawing is missing", () => {
    const removed = (copy) => rmSync(join(copy, "alternatives/2.svg"))
    assert.deepEqual(findingsAfter(removed),
      ["alternatives/2.svg is drawn but not committed"])
  })

  it("fails on an extra drawing", () => {
    const added = (copy) =>
      writeFileSync(join(copy, "alternatives/3.svg"), "<svg/>")
    assert.deepEqual(findingsAfter(added),
      ["alternatives/3.svg is committed but not drawn"])
  })

  it("fails on an extra analysis inside a drawing directory", () => {
    const added = (copy) => writeFileSync(join(copy, "alternatives/extra.json"),
      readFileSync(join(copy, "noun-subject.json")))
    assert.deepEqual(findingsAfter(added),
      ["alternatives/extra.json is committed but not drawn"])
  })

  it("fails when the page leaves out an entry or a drawing", () => {
    const withoutEntry = editPage((text) =>
      text.replaceAll("(noun-subject.", "(gone."))
    assert.deepEqual(findingsAfter(withoutEntry), [
      `${page} does not show noun-subject.svg`,
      `${page} does not link noun-subject.json`,
    ])
    const withoutDrawing = editPage((text) =>
      text.replaceAll("(alternatives/2.svg)", "(gone.svg)"))
    assert.deepEqual(findingsAfter(withoutDrawing),
      [`${page} does not show alternatives/2.svg`])
  })

  it("fails when a drawing is commented out", () => {
    const commented = editPage((text) => text.replace(
      "![First reading", "<!-- ![First reading").replace(
      "(alternatives/1.svg)", "(alternatives/1.svg) -->"))
    assert.deepEqual(findingsAfter(commented),
      [`${page} does not show alternatives/1.svg`])
  })

  it("fails when a drawing's image syntax is escaped", () => {
    const escaped = editPage((text) =>
      text.replace("![First reading", "\\![First reading"))
    assert.deepEqual(findingsAfter(escaped),
      [`${page} does not show alternatives/1.svg`])
  })

  it("fails when an analysis is linked only in a code sample", () => {
    const [sample, fence] = ["[direct-object.json](direct-object.json)", "```"]
    const quoted = editPage((text) => text.replace(`${sample}.`,
      `below.\n\n${fence}text\n${sample}\n${fence}`))
    assert.deepEqual(findingsAfter(quoted),
      [`${page} does not link direct-object.json`])
  })
})
