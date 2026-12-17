// Glyph measurements for the fidelity check (scripts/fidelity.mjs), from
// docs/corpus/print/glyphs.json: a word's ink along its baseline, as the
// scans were measured, from its first letter's left ink edge to its last
// letter's right one. Advances are summed with no kerning, as the drawings
// are written (src/Format/Svg/Element.purs turns kerning off).

import { createHash } from "node:crypto"
import { readFileSync } from "node:fs"
import { FidelityError } from "./fidelity-svg.mjs"

const fail = (message) => { throw new FidelityError(message) }

/** The SHA-256 of some bytes, in hexadecimal. */
export const sha256Of = (bytes) =>
  createHash("sha256").update(bytes).digest("hex")

/** An error unless the font's bytes are the ones the glyphs were read from. */
export const checkFontBytes = (glyphs, bytes, place) => {
  const found = sha256Of(bytes)
  if (found !== glyphs.sha256) {
    fail(`${place} has SHA-256 ${found}; glyphs.json was read from ` +
      glyphs.sha256)
  }
}

/** The family name of the font the glyphs were read from, as its
 * configuration in assets/fonts/ names it. */
export const familyOf = (glyphs) => JSON.parse(readFileSync(
  `assets/fonts/${glyphs.font}/source.json`, "utf8")).family

/** The weight of the instance the glyphs were read from, and the shaping
 * the ink sums assume: kerning and ligatures off (src/Format/Svg/Element.purs
 * writes these, and may add a font's own variation settings). */
const weights = [null, "400", "normal"]
const shaping = {
  "font-kerning": ["none"],
  "font-variant-ligatures": ["none"],
  "font-feature-settings": ['"kern" 0, "liga" 0, "clig" 0'],
  "font-optical-sizing": ["none"],
}
const requiredShaping = ["font-kerning", "font-variant-ligatures"]

const declarationsOf = (style) => new Map(style.split(";")
  .filter((one) => one.trim() !== "").map((one) => {
    const at = one.indexOf(":")
    return [one.slice(0, at).trim(), one.slice(at + 1).trim()]
  }))

const firstFamily = (list) => list.split(",")[0].trim().replace(/^"(.*)"$/,
  "$1")

/** An error unless a text selects the glyphs' font, at their weight, with
 * the shaping the ink sums assume. */
export const checkTextFont = (family, text) => {
  const { font } = text
  const place = `text "${text.content}"`
  if (firstFamily(font.family) !== family) {
    fail(`${place} selects font-family ${font.family}, not ${family}`)
  }
  if (!weights.includes(font.weight)) {
    fail(`${place} has font-weight ${font.weight}, not the glyphs' 400`)
  }
  const declarations = declarationsOf(font.style)
  for (const [name, value] of declarations) {
    if (!(name in shaping) || !shaping[name].includes(value)) {
      fail(`${place} has style "${name}: ${value}", which changes its ink`)
    }
  }
  for (const name of requiredShaping.filter((one) =>
    !declarations.has(one))) {
    fail(`${place} lacks "${name}: none"`)
  }
}

/** Lengths at a font size, in user units: the tall letter, the x-height,
 * the em and a sixteenth of it; and what rounding explains at `decimals`
 * printed: `rounding`, two units of the last decimal, and `lastUnit`, one. */
export const unitsAt = (glyphs, size, decimals = 2) => ({
  tall: glyphs.tallLetter.height * size / glyphs.unitsPerEm,
  xHeight: glyphs.xHeight.height * size / glyphs.unitsPerEm,
  em: size,
  sixteenth: size / 16,
  rounding: 2 * 10 ** -decimals,
  lastUnit: 10 ** -decimals,
})

/** A word's ink at a font size, in user units from its origin along the
 * baseline: start and end, bottom and top (upward positive), and each
 * inked letter's start and end. */
export const inkOf = (glyphs, text, size) => {
  const scale = size / glyphs.unitsPerEm
  let pen = 0
  const letters = []
  for (const character of text) {
    const glyph = glyphs.glyphs[character] ??
      fail(`no glyph for "${character}" in glyphs.json (in "${text}")`)
    if (glyph.ink !== undefined) {
      const [left, bottom, right, top] = glyph.ink
      letters.push({ start: (pen + left) * scale, end: (pen + right) * scale,
        bottom: bottom * scale, top: top * scale })
    }
    pen += glyph.advance
  }
  if (letters.length === 0) fail(`"${text}" has no ink`)
  return {
    start: letters[0].start,
    end: letters.at(-1).end,
    bottom: Math.min(...letters.map((letter) => letter.bottom)),
    top: Math.max(...letters.map((letter) => letter.top)),
    letters,
  }
}
