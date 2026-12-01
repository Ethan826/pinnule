// Fonts gate: every configured font entry under assets/fonts/<id>/ is
// complete and consistent, offline. An entry holds source.json (the pinned
// source: family, license, instance, and the font and license files as
// commit-pinned URLs with their SHA-256), metrics.json and LICENSE.txt,
// both written by tools/fonts/build.py from that source.
//
// Facts it checks: source.json has every field and pins each URL to a
// 40-hex commit; the id matches the directory; metrics.json exists, is
// well formed, and records that it was built from exactly the pinned font
// and license hashes and instance; LICENSE.txt exists and hashes to the
// pinned value. Blind spot: it cannot check that metrics.json matches the
// font's real advances without the font file and network; rebuilding with
// tools/fonts/build.py does that, and its output is byte-for-byte
// reproducible.
//
//   node scripts/fonts.mjs [fontsRoot]   (default: assets/fonts)

import { createHash } from "node:crypto"
import { existsSync, readdirSync, readFileSync, statSync } from "node:fs"
import { join } from "node:path"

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
  ...["unitsPerEm", "ascender"]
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

/** Every finding for one entry: { name, source, metrics, licenseSha256 }. */
export const findingsIn = ({ name, source, metrics, licenseSha256 }) => [
  ...idFindings(name, source, metrics),
  ...sourceFindings(name, source),
  ...metricsFindings(name, source, metrics),
  ...licenseFindings(name, source, licenseSha256),
]

const readJson = (path) =>
  existsSync(path) ? JSON.parse(readFileSync(path, "utf8")) : undefined

const sha256Of = (path) => existsSync(path)
  ? createHash("sha256").update(readFileSync(path)).digest("hex")
  : undefined

/** Read one entry directory. */
export const readEntry = (root, name) => ({
  name,
  source: readJson(join(root, name, "source.json")) ?? {},
  metrics: readJson(join(root, name, "metrics.json")),
  licenseSha256: sha256Of(join(root, name, "LICENSE.txt")),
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
