// Gallery test (T05 ruling 6, P2-T04 ruling 9). docs/gallery/ holds one
// analysis per construct of the examples gate's table, as <name>.json, and
// its drawings exactly as `pinnule render` writes them in EB Garamond:
// <name>.svg for one alternative, <name>/1.svg, <name>/2.svg and so on for
// several. Beside each drawing is its paper-panel copy for dark mode,
// <name>-panel.svg or <name>/<n>-panel.svg: the drawing with the README's
// paper rectangle, the size of its viewBox, inserted after its first line,
// and nothing else. This test renders every analysis through
// bin/pinnule.mjs into .build/gallery/, with each panel copy
// (scripts/gallery.mjs), and requires the committed drawings and panels to
// be exactly that set (no missing, stale, extra or misnamed file), byte for
// byte, and README.md to show every panel copy, which reads in both modes,
// and link every analysis. Besides README.md and the top-level analyses,
// any other file, a nested .json included, is reported.
//
// Blind spot: it cannot judge whether a drawing looks right or a caption is
// true; the owner judges those by eye. It reads the page's Markdown image
// and link syntax only, not HTML, and leaves out what Markdown would not
// render as an image or link: HTML comments, code blocks, code spans and a
// backslash-escaped `!` or `[`.
// It does not resolve reference-style links.

import assert from "node:assert/strict"
import { cpSync, mkdtempSync, readFileSync, rmSync, writeFileSync }
  from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { describe, it } from "node:test"
import { requiredNames } from "./examples.mjs"
import { analysesIn, findingsFor, gallery, isPanel, page, panelSuffix,
  relativeFiles, render, renderings } from "./gallery.mjs"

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

const panelRect = new RegExp(String.raw`^<rect x="[^"]+" y="[^"]+" ` +
  String.raw`width="[^"]+" height="[^"]+" rx="4" fill="#f6efe1"\/>$`)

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
      writeFileSync(join(copy, `${name}.json`), "{}")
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
      text.replaceAll("(noun-subject", "(gone"))
    assert.deepEqual(findingsAfter(withoutEntry), [
      `${page} does not show noun-subject-panel.svg`,
      `${page} does not link noun-subject.json`,
    ])
    const withoutDrawing = editPage((text) =>
      text.replaceAll("(alternatives/2-panel.svg)", "(gone.svg)"))
    assert.deepEqual(findingsAfter(withoutDrawing),
      [`${page} does not show alternatives/2-panel.svg`])
  })

  it("fails when the page shows a drawing but not its panel copy", () => {
    const plain = editPage((text) =>
      text.replaceAll("(noun-subject-panel.svg)", "(noun-subject.svg)"))
    assert.deepEqual(findingsAfter(plain),
      [`${page} does not show noun-subject-panel.svg`])
  })

  it("fails when a drawing is commented out", () => {
    const commented = editPage((text) => text.replace(
      "![First reading", "<!-- ![First reading").replace(
      "(alternatives/1-panel.svg)", "(alternatives/1-panel.svg) -->"))
    assert.deepEqual(findingsAfter(commented),
      [`${page} does not show alternatives/1-panel.svg`])
  })

  it("fails when a drawing's image syntax is escaped", () => {
    const escaped = editPage((text) =>
      text.replace("![First reading", "\\![First reading"))
    assert.deepEqual(findingsAfter(escaped),
      [`${page} does not show alternatives/1-panel.svg`])
  })

  it("draws each panel copy as its drawing with only the panel added", () => {
    const drawings = relativeFiles(renderings).filter((path) =>
      !isPanel(path))
    for (const path of drawings) {
      const panel = readFileSync(join(renderings,
        path.replace(/\.svg$/, panelSuffix)), "utf8").split("\n")
      const drawing = readFileSync(join(renderings, path), "utf8")
      assert.ok(panelRect.test(panel[1]), path)
      assert.equal([panel[0], ...panel.slice(2)].join("\n"), drawing, path)
    }
    assert.ok(drawings.includes("alternatives/2.svg"), drawings.join(", "))
  })

  it("fails on a missing, a stale or an extra panel copy", () => {
    const missing = (copy) => rmSync(join(copy, "noun-subject-panel.svg"))
    assert.deepEqual(findingsAfter(missing),
      ["noun-subject-panel.svg is drawn but not committed"])
    const stale = (copy) => writeFileSync(join(copy,
      "alternatives/1-panel.svg"), readFileSync(join(copy,
      "alternatives/1.svg")))
    assert.deepEqual(findingsAfter(stale),
      ["alternatives/1-panel.svg differs from its drawing"])
    const extra = (copy) => writeFileSync(join(copy,
      "alternatives/3-panel.svg"), "<svg/>")
    assert.deepEqual(findingsAfter(extra),
      ["alternatives/3-panel.svg is committed but not drawn"])
  })

  it("fails when an analysis is linked only in a code sample", () => {
    const [sample, fence] = ["[direct-object.json](direct-object.json)", "```"]
    const quoted = editPage((text) => text.replace(`${sample}.`,
      `below.\n\n${fence}text\n${sample}\n${fence}`))
    assert.deepEqual(findingsAfter(quoted),
      [`${page} does not link direct-object.json`])
  })
})
