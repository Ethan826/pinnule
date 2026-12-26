// Read the committed TrueType outlines through the WOFF table directory
// (WOFF 1.0, OpenType cmap format 4, loca, glyf and hmtx). This fixture
// needs simple contours and composite contours with translated components.
import { readFileSync } from "node:fs"
import { inflateSync } from "node:zlib"

const path = "assets/fonts/eb-garamond/embed.woff"

const fontTables = (file) => {
  const count = file.readUInt16BE(12)
  return Object.fromEntries(Array.from({ length: count }, (_, index) => {
    const entry = 44 + 20 * index
    const name = file.toString("ascii", entry, entry + 4)
    const start = file.readUInt32BE(entry + 4)
    const length = file.readUInt32BE(entry + 8)
    const full = file.readUInt32BE(entry + 12)
    const bytes = file.subarray(start, start + length)
    return [name, length === full ? bytes : inflateSync(bytes)]
  }))
}

const unicodeMap = (cmap) => {
  const count = cmap.readUInt16BE(2)
  for (let index = 0; index < count; index++) {
    const offset = cmap.readUInt32BE(4 + 8 * index + 4)
    if (cmap.readUInt16BE(offset) === 4) return cmap.subarray(offset)
  }
  throw new Error("No Unicode BMP mapping in the outline fixture")
}

const glyphIndex = (table, code) => {
  const count = table.readUInt16BE(6) / 2
  const ends = 14
  const starts = ends + 2 * (count + 1)
  const deltas = starts + 2 * count
  const ranges = deltas + 2 * count
  for (let index = 0; index < count; index++) {
    const offset = 2 * index
    if (code < table.readUInt16BE(starts + offset) ||
        code > table.readUInt16BE(ends + offset)) continue
    const delta = table.readInt16BE(deltas + offset)
    const range = table.readUInt16BE(ranges + offset)
    const first = table.readUInt16BE(starts + offset)
    const base = range === 0 ? code :
      table.readUInt16BE(ranges + offset + range + 2 * (code - first))
    return (base + delta) & 0xffff
  }
  throw new Error(`Missing glyph for Unicode code point ${code}`)
}

const coordinates = (glyph, start, flags, shortMask, sameMask) => {
  let at = start
  let coordinate = 0
  const values = flags.map((flag) => {
    if ((flag & shortMask) !== 0) {
      coordinate += glyph[at++] * ((flag & sameMask) !== 0 ? 1 : -1)
    } else if ((flag & sameMask) === 0) {
      coordinate += glyph.readInt16BE(at)
      at += 2
    }
    return coordinate
  })
  return { at, values }
}

const simpleContours = (glyph, count) => {
  const ends = Array.from({ length: count }, (_, index) =>
    1 + glyph.readUInt16BE(10 + 2 * index))
  const instructions = 10 + 2 * count
  let at = instructions + 2 + glyph.readUInt16BE(instructions)
  const flags = []
  while (flags.length < ends.at(-1)) {
    const flag = glyph[at++]
    const repeat = (flag & 8) !== 0 ? glyph[at++] : 0
    flags.push(...Array(repeat + 1).fill(flag))
  }
  const x = coordinates(glyph, at, flags, 2, 16)
  const y = coordinates(glyph, x.at, flags, 4, 32)
  const points = flags.map((flag, index) =>
    ({ x: x.values[index], y: y.values[index], on: (flag & 1) !== 0 }))
  return ends.map((end, index) => points.slice(ends[index - 1] ?? 0, end))
}

const compoundContours = (glyph, read) => {
  const contours = []
  let flags, at = 10
  do {
    flags = glyph.readUInt16BE(at)
    const index = glyph.readUInt16BE(at + 2)
    if ((flags & 2) === 0 || (flags & 0xc8) !== 0) {
      throw new Error("Unexpected composite transform in the outline fixture")
    }
    const words = (flags & 1) !== 0
    const x = words ? glyph.readInt16BE(at + 4) : glyph.readInt8(at + 4)
    const y = words ? glyph.readInt16BE(at + 6) : glyph.readInt8(at + 5)
    at += words ? 8 : 6
    for (const contour of read(index)) {
      contours.push(contour.map((point) =>
        ({ x: point.x + x, y: point.y + y, on: point.on })))
    }
  } while ((flags & 32) !== 0)
  return contours
}

const outlineReader = (font) => {
  const long = font.head.readInt16BE(50) === 1
  const offset = long ? (index) => font.loca.readUInt32BE(index * 4)
    : (index) => font.loca.readUInt16BE(index * 2) * 2
  const read = (index) => {
    const glyph = font.glyf.subarray(offset(index), offset(index + 1))
    if (glyph.length === 0) return []
    const count = glyph.readInt16BE(0)
    return count < 0 ? compoundContours(glyph, read)
      : simpleContours(glyph, count)
  }
  return read
}

const midpoint = (a, b) =>
  ({ x: (a.x + b.x) / 2, y: (a.y + b.y) / 2, on: true })

// TrueType inserts an on-curve midpoint between consecutive controls.
const segments = (contour) => {
  const points = contour.flatMap((point, index) => {
    const next = contour[(index + 1) % contour.length]
    return !point.on && !next.on ? [point, midpoint(point, next)] : [point]
  })
  return points.flatMap((point, index) => {
    if (!point.on) return []
    const next = points[(index + 1) % points.length]
    return [next.on ? [point, next] :
      [point, next, points[(index + 2) % points.length]]]
  })
}

const placedWord = (font, text, origin, direction) => {
  const codePoints = unicodeMap(font.cmap)
  const outline = outlineReader(font)
  const metricCount = font.hhea.readUInt16BE(34)
  const size = 16000 / font.head.readUInt16BE(18)
  let advance = 0
  return Array.from(text).map((letter) => {
    const glyph = glyphIndex(codePoints, letter.codePointAt(0))
    const position = advance
    advance += font.hmtx.readUInt16BE(4 * Math.min(glyph, metricCount - 1))
    const placed = outline(glyph).map((contour) => contour.map((point) => ({
      x: Number(origin.x) + size *
        ((position + point.x) * direction.x + point.y * direction.y),
      y: Number(origin.y) + size *
        ((position + point.x) * direction.y - point.y * direction.x),
      on: point.on,
    })))
    const points = placed.flat()
    return {
      left: Math.min(...points.map(({ x }) => x)),
      right: Math.max(...points.map(({ x }) => x)),
      top: Math.min(...points.map(({ y }) => y)),
      bottom: Math.max(...points.map(({ y }) => y)),
      edges: placed.flatMap(segments),
    }
  })
}

const intersection = (a, b) => ({
  left: Math.max(a.left, b.left), right: Math.min(a.right, b.right),
  top: Math.max(a.top, b.top), bottom: Math.min(a.bottom, b.bottom),
})

const hasInterior = (box) => box.left < box.right && box.top < box.bottom

// The half-open ray in the positive x direction. A line has one root;
// a quadratic solves y(t) = y and contributes the sign of y'(t).
const winding = (edges, x, y) => edges.reduce((sum, edge) => {
  const [from, control, end = control] = edge
  const bend = edge.length === 2 ? 0 : from.y - 2 * control.y + end.y
  const rise = edge.length === 2 ? end.y - from.y : 2 * (control.y - from.y)
  const height = from.y - y
  const discriminant = rise * rise - 4 * bend * height
  const roots = bend === 0 ? (rise === 0 ? [] : [-height / rise])
    : discriminant > 0
      ? [(-rise - Math.sqrt(discriminant)) / (2 * bend),
        (-rise + Math.sqrt(discriminant)) / (2 * bend)]
      : []
  return sum + roots.reduce((count, t) => {
    if (t < 0 || t >= 1) return count
    const across = edge.length === 2 ? (1 - t) * from.x + t * end.x
      : (1 - t) ** 2 * from.x + 2 * (1 - t) * t * control.x + t * t * end.x
    return across > x ? count + Math.sign(rise + 2 * bend * t) : count
  }, 0)
}, 0)

// A sample strictly inside both outlined letters witnesses overlap.
// A separate conservative bound proves separation for the unchanged word.
const witnessesOverlap = (a, b, box) => {
  for (let y = box.top + 32; y < box.bottom; y += 64) {
    for (let x = box.left + 32; x < box.right; x += 64) {
      if (winding(a.edges, x, y) !== 0 && winding(b.edges, x, y) !== 0) {
        return true
      }
    }
  }
  return false
}

export const printInkImpl = (upper) => (lower) => () => {
  const font = fontTables(readFileSync(path))
  const upright = placedWord(font, "gypsy", upper, { x: 1, y: 0 })
  const slanted = placedWord(font, "Élan", lower, { x: 33 / 65, y: 56 / 65 })
  let separated = true, overlaps = false
  for (const a of upright) {
    for (const b of slanted) {
      const box = intersection(a, b)
      if (!hasInterior(box)) continue
      separated = false
      overlaps ||= witnessesOverlap(a, b, box)
    }
  }
  return { separated, overlaps }
}

export const openingInkImpl = (text) => (start) => (direction) => (box) => () => {
  const font = fontTables(readFileSync(path))
  const glyphs = placedWord(font, text, start, direction)
  return glyphs.length > 0 && glyphs.every((glyph) =>
    glyph.left >= Number(box.left) && glyph.right <= Number(box.right) &&
    glyph.top >= Number(box.top) && glyph.bottom <= Number(box.bottom))
}
