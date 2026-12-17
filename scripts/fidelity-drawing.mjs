// An SVG document as a drawing, for the fidelity check
// (scripts/fidelity.mjs): its texts, embedded font and strokes, from the
// elements scripts/fidelity-svg.mjs reads, and its view. The root must be
// in the SVG namespace (G0-R41). A stroke is read as dashed only where a
// gap shows (G0-R37). The viewBox must be there, have an area, and hold
// every stroke (G0-R32); the texts' ink is held to it once the glyphs give
// it (scripts/fidelity-scene.mjs).

import { FidelityError, decimalsOf, elementsOf, numberOf, shapes, strokeOf }
  from "./fidelity-svg.mjs"

const fail = (message) => { throw new FidelityError(message) }

const svgNamespace = "http://www.w3.org/2000/svg"

/** An error unless the root is SVG's <svg> (G0-R41). */
const checkNamespace = (root) => {
  const space = root.attributes.xmlns
  if (space !== svgNamespace) {
    fail(space === undefined ? "<svg> is in no namespace, not SVG's"
      : `<svg> is in namespace "${space}", not SVG's`)
  }
}

const rotationOf = (attributes, x, y) => {
  const transform = attributes.transform
  if (transform === undefined) return 0
  const match = /^rotate\((\S+) (\S+) (\S+)\)$/.exec(transform)
  const [angle, aboutX, aboutY] = match === null ? fail(
    `transform "${transform}" is not a rotation`) : match.slice(1)
      .map((part) => numberOf(part, "transform"))
  if (aboutX !== x || aboutY !== y) {
    fail(`text rotated about (${aboutX}, ${aboutY}), not its start`)
  }
  return angle
}

/** A text element: its words, origin, rotation, size and font. */
const textOf = (element, index) => {
  const { attributes, content } = element
  const [x, y] = [numberOf(attributes.x, "x"), numberOf(attributes.y, "y")]
  return { index, content, origin: { x, y },
    angle: rotationOf(attributes, x, y),
    size: numberOf(attributes["font-size"], "font-size"),
    font: { family: attributes["font-family"],
      weight: attributes["font-weight"] ?? null, style: attributes.style } }
}

const fontFacePattern = new RegExp("^@font-face \\{[^}]*src: url\\(" +
  "\"data:font/woff;base64,([A-Za-z0-9+/=]+)\"\\) format\\(\"woff\"\\); \\}$")

/** The embedded font of a <style> element, in base64. */
const fontOf = (element) => fontFacePattern.exec(element.content)?.[1] ??
  fail("a <style> that is not one embedded WOFF font face")

/** The viewBox's edges, or an error where it is missing or shows nothing
 * (G0-R32). */
const viewOf = (root) => {
  const text = root.attributes.viewBox ?? fail("the <svg> has no viewBox")
  const numbers = text.trim().split(/\s+/)
  if (numbers.length !== 4) fail(`viewBox "${text}" is not four numbers`)
  const [left, top, width, height] = numbers.map((one) =>
    numberOf(one, "viewBox"))
  if (!(width > 0 && height > 0)) {
    fail(`viewBox "${text}" has no area, so the drawing shows nothing`)
  }
  return { left, top, right: left + width, bottom: top + height }
}

/** Whether a point lies in the view, within `slack`. */
export const inView = (view, point, slack) =>
  point.x >= view.left - slack && point.x <= view.right + slack &&
  point.y >= view.top - slack && point.y <= view.bottom + slack

const along = (a, b, c, share) =>
  (1 - share) ** 2 * a + 2 * (1 - share) * share * b + share ** 2 * c

/** The points that bound a stroke: its ends and corners, and where a
 * curve turns back on itself. */
const boundsOf = (stroke) => {
  if (stroke.curve === null) {
    return [stroke.segments[0].from, ...stroke.segments.map((one) => one.to)]
  }
  const { from, control, to } = stroke.curve
  return [from, to, ...["x", "y"].flatMap((key) => {
    const bend = from[key] - 2 * control[key] + to[key]
    const share = bend === 0 ? -1 : (from[key] - control[key]) / bend
    return share > 0 && share < 1 ? [{ x: along(from.x, control.x, to.x,
      share), y: along(from.y, control.y, to.y, share) }] : []
  })]
}

/** The length a stroke paints: its segments', or its curve's in steps. */
const paintedLength = (stroke) => {
  const points = stroke.curve === null
    ? boundsOf(stroke)
    : Array.from({ length: 65 }, (_, step) => {
      const { from, control, to } = stroke.curve
      const share = step / 64
      return { x: along(from.x, control.x, to.x, share),
        y: along(from.y, control.y, to.y, share) }
    })
  return points.slice(1).reduce((sum, point, at) =>
    sum + Math.hypot(point.x - points[at].x, point.y - points[at].y), 0)
}

/** A stroke's dashes as painted (G0-R31, G0-R37), the one place F5, F8,
 * F11 and F15 learn whether a stroke is dashed: null where no gap shows,
 * as where the spaces are zero or the first dash is as long as the stroke.
 * No stroke-dashoffset is written, so the pattern starts with a whole dash
 * at the stroke's start. */
export const paintedDash = (stroke) => stroke.dash !== null &&
  stroke.dash[1] > 0 && stroke.dash[0] < paintedLength(stroke)
  ? stroke.dash : null

const checkInView = (view, strokes, slack) => {
  const outside = strokes.filter((stroke) => !boundsOf(stroke)
    .every((point) => inView(view, point, slack))).map((stroke) => {
    const ends = boundsOf(stroke).slice(0, stroke.curve === null ? undefined
      : 2)
    const [first, last] = [ends[0], ends.at(-1)]
    return `${stroke.name} ${stroke.index} from (${first.x}, ${first.y}) ` +
      `to (${last.x}, ${last.y}) lies outside the viewBox`
  })
  if (outside.length > 0) fail(outside.join("; "))
}

/** The drawing: its view, texts, strokes, embedded fonts (base64) and the
 * decimals its numbers are printed with. */
export const drawingOf = (source) => {
  const [root, ...elements] = elementsOf(source)
  checkNamespace(root)
  const drawn = elements.filter((element) => element.name !== "style")
  if (drawn.length === 0) fail("the drawing is empty")
  const decimals = decimalsOf(drawn)
  const view = viewOf(root)
  const strokes = drawn.flatMap((element, index) =>
    shapes.has(element.name) ? [strokeOf(element, index)] : [])
    .map((stroke) => ({ ...stroke, dash: paintedDash(stroke) }))
  checkInView(view, strokes, 2 * 10 ** -decimals)
  return {
    view,
    decimals,
    texts: drawn.flatMap((element, index) =>
      element.name === "text" ? [textOf(element, index)] : []),
    strokes,
    fonts: elements.filter((element) => element.name === "style")
      .map(fontOf),
  }
}
