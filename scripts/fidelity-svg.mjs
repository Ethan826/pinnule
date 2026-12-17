// Reads an SVG document as Pinnule writes it (src/Format/Svg.purs) into
// its elements, and shape elements into strokes, for the fidelity check
// (scripts/fidelity.mjs). It knows exactly the elements and attributes
// Pinnule writes and refuses anything else by name: an unknown element or
// attribute, an attribute given twice, markup it cannot read (a second
// root or a second closing tag among it), a character XML forbids, paint
// other than Pinnule's (a stroke not black, a filled or invisible shape),
// a dash pattern that paints nothing. scripts/fidelity-drawing.mjs puts
// the pieces together: it reads the texts and the embedded font, refuses
// an empty drawing, a root outside the SVG namespace and a viewBox that
// does not show it all, and reads a dash pattern whose gaps never show as
// solid; a text's font family and shaping style are checked in
// scripts/fidelity-glyphs.mjs. A comment is skipped whole, so a shape
// written inside one neither counts nor is missed, and refused where XML
// forbids it; a shape written as a text's content is that text's words.

/** A failure the check reports as an error, never as a departure. */
export class FidelityError extends Error {}

const vocabulary = {
  svg: ["xmlns", "viewBox"],
  style: [],
  line: ["x1", "y1", "x2", "y2", "stroke", "stroke-width",
    "stroke-dasharray"],
  polyline: ["points", "fill", "stroke", "stroke-width", "stroke-linejoin",
    "stroke-miterlimit", "stroke-dasharray"],
  path: ["d", "fill", "stroke", "stroke-width", "stroke-dasharray"],
  text: ["x", "y", "transform", "font-family", "font-size", "font-weight",
    "style"],
}
const required = {
  svg: [], style: [],
  line: ["x1", "y1", "x2", "y2", "stroke", "stroke-width"],
  polyline: ["points", "fill", "stroke", "stroke-width"],
  path: ["d", "fill", "stroke", "stroke-width"],
  text: ["x", "y", "font-family", "font-size", "style"],
}
/** The paint Pinnule writes on every shape (src/Format/Svg/Element.purs),
 * which the check assumes when it measures a stroke as drawn. */
const paint = { stroke: "black", fill: "none", "stroke-linejoin": "miter",
  "stroke-miterlimit": "2" }
const measuredAttributes = ["x1", "y1", "x2", "y2", "points", "d", "x", "y",
  "transform", "stroke-width", "font-size"]
export const shapes = new Set(["line", "polyline", "path"])
const holdsCharacters = new Set(["text", "style"])

const token = new RegExp([
  "<!--([\\s\\S]*?)-->",
  "<\\/([A-Za-z]+)\\s*>",
  "<([A-Za-z]+)((?:\\s+[A-Za-z][\\w:-]*=\"[^\"<]*\")*)\\s*(\\/?)>",
  "([^<]+)",
  "(<)",
].join("|"), "y")
const attributePattern = /([A-Za-z][\w:-]*)="([^"]*)"/g
const numberPattern = /^-?\d+(?:\.\d+)?$/
const entities = { amp: "&", lt: "<", gt: ">", quot: "\"", apos: "'" }

const fail = (message) => { throw new FidelityError(message) }

/** A character XML 1.0 forbids (its production Char, 2.2). */
const forbidden = new RegExp("[^\\t\\n\\r\\u{20}-\\u{D7FF}\\u{E000}-" +
  "\\u{FFFD}\\u{10000}-\\u{10FFFF}]", "u")
const codeName = (code) =>
  `U+${code.toString(16).toUpperCase().padStart(4, "0")}`

/** An error naming the first character XML forbids (G0-R41). */
const checkCharacters = (source) => {
  const found = forbidden.exec(source)
  if (found !== null) {
    fail(`character ${codeName(found[0].codePointAt(0))} at character ` +
      `${found.index}, which XML forbids`)
  }
}

/** Character data with its references resolved; a bare `&` is refused,
 * and a reference to a character XML forbids. */
export const decoded = (raw) => raw.replace(/&([^;&\s]*);|&/g,
  (whole, name) => {
    if (name === undefined) fail(`unescaped "&" in "${raw}"`)
    if (name in entities) return entities[name]
    const text = /^#(\d+)$/.exec(name)?.[1] ??
      (/^#x([0-9A-Fa-f]+)$/.exec(name) ? parseInt(name.slice(2), 16) : null)
    const code = text === null ? fail(`unknown reference "${whole}"`)
      : Number(text)
    if (code > 0x10FFFF || forbidden.test(String.fromCodePoint(code))) {
      fail(`reference "${whole}" to ${codeName(code)}, which XML forbids`)
    }
    return String.fromCodePoint(code)
  })

/** A number as Pinnule prints it, or an error naming the attribute. */
export const numberOf = (text, name) =>
  numberPattern.test(text) ? Number(text)
    : fail(`attribute ${name}="${text}" is not a number`)

const attributesOf = (name, raw) => {
  const pairs = [...raw.matchAll(attributePattern)]
    .map(([, key, value]) => [key, decoded(value)])
  const found = Object.fromEntries(pairs)
  if (Object.keys(found).length !== pairs.length) {
    fail(`<${name}> repeats an attribute`)
  }
  for (const key of Object.keys(found)) {
    if (!vocabulary[name].includes(key)) {
      fail(`unknown attribute ${key} on <${name}>`)
    }
  }
  for (const key of required[name]) {
    if (!(key in found)) fail(`<${name}> lacks ${key}`)
  }
  return found
}

/** The elements of a document, in order, each { name, attributes,
 * content }, the <svg> root first; comments dropped, and refused where
 * XML forbids them (a "--" inside, or a "-" before the end), as is a
 * character XML forbids anywhere, a comment included. */
export const elementsOf = (source) => {
  checkCharacters(source)
  const elements = []
  let [open, position, root, closed] = [null, 0, false, false]
  token.lastIndex = 0
  while (position < source.length) {
    const match = token.exec(source)
    if (match === null || match[7] !== undefined) {
      fail(`malformed markup at character ${position}`)
    }
    const [, comment, end, start, raw, selfClosing, characters] = match
    if (comment !== undefined && (comment.includes("--") ||
      comment.endsWith("-"))) {
      fail(`malformed comment at character ${position}`)
    }
    position = token.lastIndex
    if (comment !== undefined) continue
    if (characters !== undefined) {
      if (open !== null && holdsCharacters.has(open.name)) {
        open.content += decoded(characters)
      } else if (characters.trim() !== "") {
        fail(`characters outside an element: "${characters.trim()}"`)
      }
    } else if (end !== undefined) {
      if (open !== null && open.name === end) {
        elements.push(open)
        open = null
      } else if (end === "svg" && open === null && root && !closed) {
        closed = true
      } else fail(`unexpected </${end}>`)
    } else {
      if (!(start in vocabulary)) fail(`unknown element <${start}>`)
      if (closed) fail(`<${start}> after the document's end`)
      const element = { name: start, attributes: attributesOf(start, raw),
        content: "" }
      if (start === "svg") {
        if (root || selfClosing) fail("a second or empty <svg>")
        root = true
        elements.push(element)
      } else if (!root || open !== null) {
        fail(`<${start}> outside the <svg> element or inside another`)
      } else if (shapes.has(start)) {
        if (!selfClosing) fail(`<${start}> is not self-closing`)
        elements.push(element)
      } else if (selfClosing) elements.push(element)
      else open = element
    }
  }
  if (!root || !closed || open !== null) fail("the document is not closed")
  return elements
}

const pointPairs = (text, name) => text.trim().split(/\s+/).map((pair) => {
  const [x, y, extra] = pair.split(",")
  if (y === undefined || extra !== undefined) fail(`bad point "${pair}"`)
  return { x: numberOf(x, name), y: numberOf(y, name) }
})

/** A stroke's dash pattern as written, [dash, space], or null where it has
 * none; an error where the pattern paints nothing or has a negative
 * length. Whether a gap shows is decided once the stroke's length is known
 * (paintedDash, scripts/fidelity-drawing.mjs). */
const dashOf = (attributes) => {
  const value = attributes["stroke-dasharray"]
  if (value === undefined) return null
  const parts = value.trim().split(/\s+/)
  if (parts.length !== 2) fail(`dash pattern "${value}" is not two lengths`)
  const [dash, space] = parts.map((part) =>
    numberOf(part, "stroke-dasharray"))
  if (dash < 0 || space < 0) {
    fail(`dash pattern "${value}" has a negative length`)
  }
  if (dash === 0 && space > 0) fail(`dash pattern "${value}" paints nothing`)
  return [dash, space]
}

const checkPaint = (name, attributes) => {
  for (const [key, value] of Object.entries(paint)) {
    if (key in attributes && attributes[key] !== value) {
      fail(`<${name}> has ${key}="${attributes[key]}", not "${value}"`)
    }
  }
}

/** The most decimals any measured number of the drawing is printed with. */
export const decimalsOf = (elements) => Math.max(0, ...elements.flatMap(
  (element) => measuredAttributes.flatMap((name) =>
    [...(element.attributes[name] ?? "").matchAll(/\d\.(\d+)/g)]
      .map((match) => match[1].length))))

const curveOf = (text) => {
  const match = /^M (\S+) (\S+) Q (\S+) (\S+) (\S+) (\S+)$/.exec(text)
  if (match === null) fail(`path "${text}" is not one quadratic curve`)
  const [fromX, fromY, controlX, controlY, toX, toY] =
    match.slice(1).map((part) => numberOf(part, "d"))
  return { from: { x: fromX, y: fromY }, control: { x: controlX,
    y: controlY }, to: { x: toX, y: toY } }
}

/** A shape element as a stroke: its paint checked, its points, width,
 * dash pattern as written and curve. */
export const strokeOf = (element, index) => {
  const { name, attributes } = element
  checkPaint(name, attributes)
  const points = name === "line"
    ? [{ x: numberOf(attributes.x1, "x1"), y: numberOf(attributes.y1, "y1") },
      { x: numberOf(attributes.x2, "x2"), y: numberOf(attributes.y2, "y2") }]
    : name === "polyline" ? pointPairs(attributes.points, "points") : []
  if (name === "polyline" && points.length < 2) fail("a polyline of one point")
  const width = numberOf(attributes["stroke-width"], "stroke-width")
  if (width <= 0) fail(`<${name}> has stroke-width ${width} and draws nothing`)
  const curve = name === "path" ? curveOf(attributes.d) : null
  return { index, name, width, dash: dashOf(attributes), curve,
    segments: points.slice(1).map((to, at) => ({ from: points[at], to })) }
}
