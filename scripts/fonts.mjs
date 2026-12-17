// Fonts gate: every configured font entry under assets/fonts/<id>/ is
// complete and consistent, offline. An entry holds source.json (the pinned
// source: family, license, instance, and the font and license files as
// commit-pinned URLs with their SHA-256), metrics.json, LICENSE.txt,
// embed.woff (the instance subset for embedding in drawings, P2-T04c) and
// embed.json, all written by tools/fonts/build.py from that source.
//
// Facts it checks: source.json has every field and pins each URL to a
// 40-hex commit; the id matches the directory; metrics.json exists, is
// well formed, has a positive whole tall-letter height (G2b ruling 8),
// and records that it was built from exactly the pinned font
// and license hashes and instance; LICENSE.txt exists and hashes to the
// pinned value; embed.json exists, names embed.woff, records that it was
// built from the pinned font hash and instance, and records exactly the
// code points `embeddedCodePoints` lists, ascending, once each (ruling
// 4); embed.woff exists and hashes to embed.json's sha256; descenders.json
// is well formed and matches metrics.json and source.json (P2-T04d ruling
// 9, scripts/fonts-descenders.mjs). Blind spot: it cannot check that
// metrics.json agrees with the outlines and advances, that embed.woff covers
// the code points embed.json records, or that descenders.json holds every
// glyph with ink below the baseline: a real descender left out, or a box
// drawn too small, passes. Only rebuilding with tools/fonts/build.py, with
// the font file, fontTools and network, checks those, and its output is
// byte-for-byte reproducible.
//
//   node scripts/fonts.mjs [fontsRoot]   (default: assets/fonts)

import { createHash } from "node:crypto"
import { existsSync, readdirSync, readFileSync, statSync } from "node:fs"
import { join } from "node:path"
import { descendersFindings } from "./fonts-descenders.mjs"

const sourceFields = ["id", "family", "license", "instance", "font",
  "licenseFile"]
const pinnedCommit = /\/[0-9a-f]{40}\//

const isPositiveInteger = (value) => Number.isInteger(value) && value > 0
const isCount = (value) => Number.isInteger(value) && value >= 0
const sameJson = (left, right) => JSON.stringify(left) === JSON.stringify(right)

const sourceFindings = (name, source) => [
  ...sourceFields.filter((field) => !(field in source))
    .map((field) => `${name}: source.json lacks ${field}`),
  ...["font", "licenseFile"]
    .filter((field) => field in source && !pinnedCommit.test(source[field].url))
    .map((field) => `${name}: ${field}.url is not pinned to a 40-hex commit`),
]

const idFindings = (name, source, metrics) => [
  ...("id" in source && source.id !== name
    ? [`${name}: source.json id is ${source.id}`] : []),
  ...(metrics !== undefined && metrics.id !== name
    ? [`${name}: metrics.json id is ${metrics.id}`] : []),
]

const shapeFindings = (name, metrics) => [
  ...["unitsPerEm", "ascender", "tallLetter"]
    .filter((field) => !isPositiveInteger(metrics[field]))
    .map((field) =>
      `${name}: metrics.json ${field} is not a positive integer`),
  ...(isCount(metrics.descender) ? []
    : [`${name}: metrics.json descender is not a non-negative integer`]),
  ...Object.entries(metrics.advances ?? {})
    .filter(([, advance]) => !isCount(advance))
    .map(([code]) => `${name}: metrics.json advance for ${code} ` +
      "is not a non-negative integer"),
  ...(Object.keys(metrics.advances ?? {}).length > 0 ? []
    : [`${name}: metrics.json has no advances`]),
]

const provenanceFindings = (name, source, metrics) => {
  const built = metrics.builtFrom ?? {}
  return [
    ...(built.font !== source.font?.sha256
      ? [`${name}: metrics.json was built from another font file`] : []),
    ...(built.licenseFile !== source.licenseFile?.sha256
      ? [`${name}: metrics.json was built from another license file`] : []),
    ...(!sameJson(built.instance, source.instance)
      ? [`${name}: metrics.json was built from another instance`] : []),
  ]
}

const metricsFindings = (name, source, metrics) =>
  metrics === undefined
    ? [`${name}: metrics.json is missing`]
    : [...shapeFindings(name, metrics),
      ...provenanceFindings(name, source, metrics)]

const licenseFindings = (name, source, licenseSha256) =>
  licenseSha256 === undefined
    ? [`${name}: LICENSE.txt is missing`]
    : licenseSha256 !== source.licenseFile?.sha256
      ? [`${name}: LICENSE.txt does not match licenseFile.sha256`]
      : []

/** A run of code points, from first to last. */
const codePointsFrom = (first, last) =>
  Array.from({ length: last - first + 1 }, (_, index) => first + index)

/** The code points embed.woff must cover, exactly (P2-T04c, "Before the
 * session"): U+0020 to U+007E, U+00A0 to U+00FF, the en and em dashes and
 * the curly quotes, ascending. */
export const embeddedCodePoints = [
  ...codePointsFrom(0x20, 0x7E),
  ...codePointsFrom(0xA0, 0xFF),
  0x2013, 0x2014, 0x2018, 0x2019, 0x201C, 0x201D,
]

const codePointName = (code) =>
  `U+${code.toString(16).toUpperCase().padStart(4, "0")}`

const isAscendingOnce = (codes) =>
  codes.every((code, index) => index === 0 || codes[index - 1] < code)

const setFindings = (name, recorded) => {
  const codes = Array.isArray(recorded) ? recorded : []
  const missing = embeddedCodePoints.filter((code) => !codes.includes(code))
  const extra = codes.filter((code) => !embeddedCodePoints.includes(code))
  return [
    ...missing.map((code) =>
      `${name}: embed.json lacks ${codePointName(code)}`),
    ...extra.map((code) => `${name}: embed.json has ` +
      `${codePointName(code)} beyond the required set`),
    ...(missing.length === 0 && extra.length === 0 && !isAscendingOnce(codes)
      ? [`${name}: embed.json's code points are not in ascending order, ` +
        "once each"] : []),
  ]
}

const embedProvenanceFindings = (name, source, embed) => [
  ...(embed.builtFrom?.font !== source.font?.sha256
    ? [`${name}: embed.json was built from another font file`] : []),
  ...(!sameJson(embed.builtFrom?.instance, source.instance)
    ? [`${name}: embed.json was built from another instance`] : []),
  ...(embed.file !== "embed.woff"
    ? [`${name}: embed.json names ${embed.file}, not embed.woff`] : []),
]

const embedFindings = (name, source, embed, embedSha256) => [
  ...(embed === undefined ? [`${name}: embed.json is missing`]
    : [...embedProvenanceFindings(name, source, embed),
      ...setFindings(name, embed.codePoints)]),
  ...(embedSha256 === undefined ? [`${name}: embed.woff is missing`]
    : embed !== undefined && embedSha256 !== embed.sha256
      ? [`${name}: embed.woff does not match embed.json sha256`] : []),
]

/** Every finding for one entry: { name, source, metrics, licenseSha256,
 * embed, embedSha256, descenders }, descenders.json as its text. */
export const findingsIn = ({ name, source, metrics, licenseSha256, embed,
  embedSha256, descenders }) => [
  ...idFindings(name, source, metrics),
  ...sourceFindings(name, source),
  ...metricsFindings(name, source, metrics),
  ...licenseFindings(name, source, licenseSha256),
  ...embedFindings(name, source, embed, embedSha256),
  ...descendersFindings(name, source, metrics, descenders),
]

const readJson = (path) =>
  existsSync(path) ? JSON.parse(readFileSync(path, "utf8")) : undefined

const readText = (path) =>
  existsSync(path) ? readFileSync(path, "utf8") : undefined

const sha256Of = (path) => existsSync(path)
  ? createHash("sha256").update(readFileSync(path)).digest("hex")
  : undefined

/** Read one entry directory. */
export const readEntry = (root, name) => ({
  name,
  source: readJson(join(root, name, "source.json")) ?? {},
  metrics: readJson(join(root, name, "metrics.json")),
  licenseSha256: sha256Of(join(root, name, "LICENSE.txt")),
  embed: readJson(join(root, name, "embed.json")),
  embedSha256: sha256Of(join(root, name, "embed.woff")),
  descenders: readText(join(root, name, "descenders.json")),
})

/** Every finding under a fonts root, and how many entries it read. */
export const scan = (root) => {
  const names = existsSync(root)
    ? readdirSync(root).filter((name) =>
      statSync(join(root, name)).isDirectory())
    : []
  const findings = names.flatMap((name) => findingsIn(readEntry(root, name)))
  const empty = names.length === 0 ? [`${root}: no font entries`] : []
  return { entries: names.length, findings: [...empty, ...findings] }
}

if (import.meta.main) {
  const { entries, findings } = scan(process.argv[2] ?? "assets/fonts")
  for (const finding of findings) console.error(finding)
  console.log(
    findings.length === 0
      ? `fonts: PASS (${entries} entries)`
      : `fonts: FAIL (${findings.length} findings in ${entries} entries)`
  )
  process.exit(findings.length === 0 ? 0 : 1)
}
