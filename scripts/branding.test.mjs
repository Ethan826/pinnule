// The README shows the fern on a paper panel in dark mode, where the dark
// ink would vanish on GitHub's dark background. The panel copy must stay
// the owner's drawing with only the panel added, so a change to one file
// that misses the other fails here.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import {
  mkdirSync, mkdtempSync, readdirSync, readFileSync, rmSync, writeFileSync,
} from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { describe, it } from "node:test"
import { embedFont, fontFaceFindings, panelOf, previewDirectory,
  readmeDrawing } from "./gallery.mjs"

const branding = "assets/branding"
const panelLine =
  "  <rect id=\"panel\" width=\"760\" height=\"860\" rx=\"16\" " +
  "fill=\"#f6efe1\"/>\n"

const read = (name) => readFileSync(`${branding}/${name}`, "utf8")

describe("branding", () => {
  it("panel copy is the fern with only the panel added", () => {
    const panel = read("pinnule-fern-panel.svg")
    assert.equal(panel.split(panelLine).length, 2)
    assert.equal(panel.replace(panelLine, ""), read("pinnule-fern.svg"))
  })

  it("panel sits behind the drawing, right after the description", () => {
    const panel = read("pinnule-fern-panel.svg")
    assert.ok(panel.includes(`</desc>\n${panelLine}  <g id="fern"`))
  })
})

// Each previews/<name>-panel.svg, shown in the README in dark mode, is
// docs/previews/<name>.svg with one paper rectangle the size of its
// viewBox inserted behind the drawing, and nothing else changed.
// The panel is drawn by scripts/gallery.mjs's panelOf, which `npm run
// gallery` writes with (P2-T04f ruling 2).
const previews = previewDirectory

// The README's drawing is under the drift check (P2-T04 ruling 10): its
// analysis is committed as previews/road-to-hell.json, and road-to-hell.svg
// must be exactly what `pinnule render --embed-font` draws from it in EB
// Garamond (P2-T04c ruling 3), the font embedded as embed.woff.
const woff = readFileSync("assets/fonts/eb-garamond/embed.woff")

/** The README's drawing as the base of P2-T04c drew it, written from that
 * revision's committed SVG (round 1, F3). */
const plainBefore = `test/fixtures/p2-t04c-plain/previews/${readmeDrawing}.svg`

/** Why the expected drawing is not the fresh render with the switches, if
 * it is not. */
const driftOf = (expected, switches = embedFont) => {
  const result = spawnSync(process.execPath, ["bin/pinnule.mjs", "render",
    `${previews}/${readmeDrawing}.json`, ...switches], { encoding: "utf8" })
  return result.status !== 0 ? [`render exited ${result.status}`]
    : result.stdout === expected ? []
    : [`${readmeDrawing}.svg differs from a fresh render`]
}

describe("the README's drawing", () => {
  const committed = readFileSync(`${previews}/${readmeDrawing}.svg`, "utf8")

  it("is what pinnule render --embed-font draws from its analysis", () => {
    assert.deepEqual(driftOf(committed), [])
  })

  it("embeds embed.woff, byte for byte, under the family it names", () => {
    assert.deepEqual(fontFaceFindings(committed, woff), [])
  })

  it("is drawn without --embed-font as before P2-T04c, byte for byte", () => {
    assert.deepEqual(driftOf(readFileSync(plainBefore, "utf8"), []), [])
  })

  it("fails when the committed drawing differs by a byte", () => {
    const changed = committed.replace("road", "roaD")
    assert.notEqual(changed, committed)
    assert.deepEqual(driftOf(changed),
      [`${readmeDrawing}.svg differs from a fresh render`])
  })
})

/** Every SVG docs/previews publishes, sorted (P2-T04c round 1, F1): a
 * missing, an extra or a renamed preview fails, at any depth (round 2,
 * F6). S05, the mixed golden case, is a preview with its panel (P2-T05b
 * R1). */
const publishedPreviews = ["clear-thinking.svg", "cold-rain.svg",
  "love-conquers.svg", "mixed-phase-2-panel.svg", "mixed-phase-2.svg",
  "road-to-hell-panel.svg", "road-to-hell.svg"]

/** Every SVG under the directory, at any depth, by its path from it. */
const previewDrawings = (directory = previews) =>
  readdirSync(directory, { recursive: true })
    .filter((name) => name.endsWith(".svg")).sort()

/** A directory holding the seven published previews' names and an extra
 * drawing one level down, as files with no content (round 2, F6). */
const withNestedExtra = () => {
  const directory = mkdtempSync(join(tmpdir(), "previews-"))
  mkdirSync(join(directory, "extra"))
  for (const name of [...publishedPreviews, "extra/plain.svg"]) {
    writeFileSync(join(directory, name), "")
  }
  return directory
}

describe("preview panels", () => {
  const panels = readdirSync(previews)
    .filter((name) => name.endsWith("-panel.svg"))

  it("exist for the README's diagram", () => {
    assert.ok(panels.includes("road-to-hell-panel.svg"))
  })

  it("exist for S05, the mixed golden case (P2-T05b R1)", () => {
    assert.ok(panels.includes("mixed-phase-2-panel.svg"))
  })

  it("are exactly the seven published previews", () => {
    assert.deepEqual(previewDrawings(), publishedPreviews)
  })

  it("are counted at every depth, so a nested extra drawing fails", () => {
    const directory = withNestedExtra()
    try {
      assert.notDeepEqual(previewDrawings(directory), publishedPreviews)
      assert.ok(previewDrawings(directory).includes("extra/plain.svg"))
    } finally {
      rmSync(directory, { recursive: true })
    }
  })

  it("and every preview embed embed.woff (P2-T04c ruling 3)", () => {
    for (const drawing of publishedPreviews) {
      assert.deepEqual(fontFaceFindings(
        readFileSync(`${previews}/${drawing}`, "utf8"), woff), [], drawing)
    }
  })

  for (const panel of panels) {
    it(`${panel} is its preview with only the panel added`, () => {
      const base = panel.replace("-panel.svg", ".svg")
      assert.equal(readFileSync(`${previews}/${panel}`, "utf8"),
        panelOf(readFileSync(`${previews}/${base}`, "utf8")))
    })
  }
})
