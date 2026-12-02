// The README shows the fern on a paper panel in dark mode, where the dark
// ink would vanish on GitHub's dark background. The panel copy must stay
// the owner's drawing with only the panel added, so a change to one file
// that misses the other fails here.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { readdirSync, readFileSync } from "node:fs"
import { describe, it } from "node:test"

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
const previews = "docs/previews"

const panelOf = (drawing) => {
  const [first, ...rest] = drawing.split("\n")
  const [x, y, width, height] =
    /viewBox="([^"]+)"/.exec(first)[1].split(" ")
  const rect = `<rect x="${x}" y="${y}" width="${width}" ` +
    `height="${height}" rx="4" fill="#f6efe1"/>`
  return [first, rect, ...rest].join("\n")
}

// The README's drawing is under the drift check (P2-T04 ruling 10): its
// analysis is committed as previews/road-to-hell.json, and road-to-hell.svg
// must be exactly what `pinnule render` draws from it in EB Garamond.
const readmeDrawing = "road-to-hell"

/** Why the committed drawing is not the fresh render, if it is not. */
const driftOf = (committed) => {
  const result = spawnSync(process.execPath, ["bin/pinnule.mjs", "render",
    `${previews}/${readmeDrawing}.json`], { encoding: "utf8" })
  return result.status !== 0 ? [`render exited ${result.status}`]
    : result.stdout === committed ? []
    : [`${readmeDrawing}.svg differs from a fresh render`]
}

describe("the README's drawing", () => {
  const committed = readFileSync(`${previews}/${readmeDrawing}.svg`, "utf8")

  it("is what pinnule render draws from its analysis", () => {
    assert.deepEqual(driftOf(committed), [])
  })

  it("fails when the committed drawing differs by a byte", () => {
    const changed = committed.replace("road", "roaD")
    assert.notEqual(changed, committed)
    assert.deepEqual(driftOf(changed),
      [`${readmeDrawing}.svg differs from a fresh render`])
  })
})

describe("preview panels", () => {
  const panels = readdirSync(previews)
    .filter((name) => name.endsWith("-panel.svg"))

  it("exist for the README's diagram", () => {
    assert.ok(panels.includes("road-to-hell-panel.svg"))
  })

  for (const panel of panels) {
    it(`${panel} is its preview with only the panel added`, () => {
      const base = panel.replace("-panel.svg", ".svg")
      assert.equal(readFileSync(`${previews}/${panel}`, "utf8"),
        panelOf(readFileSync(`${previews}/${base}`, "utf8")))
    })
  }
})
