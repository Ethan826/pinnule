// The fonts gate's check of descenders.json (P2-T04d ruling 9), for
// scripts/fonts.mjs: it exists, is JSON, and holds an array of records
// sorted by code point, none repeated, each code point a Unicode scalar
// value the advances hold, every value a safe integer, left at most right
// and depth at least 1; and its id, units per em, font hash and instance
// are those of metrics.json and source.json. The table, its builtFrom and
// each record hold no field beyond those the runtime decoder knows
// (Format.Descenders), which refuses any other. Advances that are no JSON
// object are reported once, and its code points then go unchecked
// against them. Blind spot: it cannot tell
// that a real descender is missing, or that a box is drawn too small; a
// file that leaves out a glyph with ink below the baseline passes. Only
// rebuilding with tools/fonts/build.py checks that.

const sameJson = (left, right) => JSON.stringify(left) === JSON.stringify(right)

/** A Unicode scalar value: a code point that is no surrogate. */
const isScalarValue = (code) => Number.isSafeInteger(code) && code >= 0 &&
  code <= 0x10FFFF && !(code >= 0xD800 && code <= 0xDFFF)

const recordFields = ["codePoint", "depth", "left", "right"]

const tableFields = ["builtFrom", "descenders", "id", "unitsPerEm"]

const builtFromFields = ["font", "instance"]

/** The names joined for a sentence: "a, b and c". */
const listed = (names) => names.length < 2 ? names.join("")
  : `${names.slice(0, -1).join(", ")} and ${names.at(-1)}`

/** A finding for each field of the object that is not among those the
 * runtime decoder knows (Format.Descenders), which refuses any other. */
const unknownFindings = (at, known, value) =>
  (isObject(value) ? Object.keys(value) : [])
    .filter((name) => !known.includes(name))
    .map((name) => `${at} has a field other than ${listed(known)}: ${name}`)

/** A JSON object: neither null, an array, nor a primitive. */
const isObject = (value) =>
  typeof value === "object" && value !== null && !Array.isArray(value)

/** What is wrong with one descender record, given the one before; with
 * no metrics.json, which is reported as missing, no advances to look in. */
const recordFindings = (name, advances, record, index, before) => {
  const at = `${name}: descenders.json record ${index}`
  const unsafe = recordFields.filter((field) =>
    !Number.isSafeInteger(record?.[field]))
  if (unsafe.length > 0) {
    return unsafe.map((field) =>
      `${at} has a ${field === "codePoint" ? "code point" : field} ` +
      "that is not a safe integer")
  }
  return [
    ...unknownFindings(at, recordFields, record),
    ...(isScalarValue(record.codePoint) ? []
      : [`${at} has a code point that is no Unicode scalar value`]),
    ...(isScalarValue(record.codePoint) && advances !== undefined &&
      !(String(record.codePoint) in advances)
      ? [`${at} has code point ${record.codePoint}, which has no advance`]
      : []),
    ...(record.depth >= 1 ? [] : [`${at} has a depth below 1`]),
    ...(record.left <= record.right ? []
      : [`${at} has its left past its right`]),
    ...(before !== undefined && Number.isSafeInteger(before?.codePoint) &&
      record.codePoint <= before.codePoint
      ? [`${at} does not follow code point ${before.codePoint}`] : []),
  ]
}

/** Where descenders.json says it came from, against metrics.json and
 * source.json. Units per em are compared only with a metrics.json whose
 * own are valid; a missing or malformed one is reported as that. */
const provenanceFindings = (name, source, metrics, table) => [
  ...unknownFindings(`${name}: descenders.json`, tableFields, table),
  ...unknownFindings(`${name}: descenders.json builtFrom`, builtFromFields,
    table.builtFrom),
  ...(table.id !== name ? [`${name}: descenders.json id is ${table.id}`]
    : []),
  ...(Number.isInteger(metrics?.unitsPerEm) && metrics.unitsPerEm > 0 &&
    table.unitsPerEm !== metrics.unitsPerEm
    ? [`${name}: descenders.json unitsPerEm is not metrics.json's`] : []),
  ...(table.builtFrom?.font !== source.font?.sha256
    ? [`${name}: descenders.json was built from another font file`] : []),
  ...(!sameJson(table.builtFrom?.instance, source.instance)
    ? [`${name}: descenders.json was built from another instance`] : []),
]

/** Parsed JSON, or undefined for text that is not JSON. */
const parsedOrUndefined = (text) => {
  try {
    return JSON.parse(text)
  } catch {
    return undefined
  }
}

/** Every finding for descenders.json, given as its text, or undefined
 * when the file is missing. */
export const descendersFindings = (name, source, metrics, text) => {
  if (text === undefined) return [`${name}: descenders.json is missing`]
  const table = parsedOrUndefined(text)
  if (table === undefined) return [`${name}: descenders.json is not JSON`]
  if (!Array.isArray(table?.descenders)) {
    return [`${name}: descenders.json has no array of descenders`]
  }
  const advances = metrics === undefined ? undefined
    : metrics.advances ?? {}
  const unusable = advances !== undefined && !isObject(advances)
  return [
    ...(unusable ? [`${name}: descenders.json code points cannot be ` +
      "checked: metrics.json advances is not an object"] : []),
    ...provenanceFindings(name, source, metrics, table),
    ...table.descenders.flatMap((record, index) => recordFindings(name,
      unusable ? undefined : advances, record, index,
      table.descenders[index - 1])),
  ]
}
