// The README shows the fern on a paper panel in dark mode, where the dark
// ink would vanish on GitHub's dark background. The panel copy must stay
// the owner's drawing with only the panel added, so a change to one file
// that misses the other fails here.

import assert from "node:assert/strict"
import { readFileSync } from "node:fs"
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
