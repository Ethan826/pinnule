// Layout gate (readable-functional-code rule 7): no line wider than 80
// characters and no file longer than 250 lines, in every PureScript and
// script file under the given roots.
//
// Width counts code points, not bytes, so `∷` is one column. Comments and
// blank lines count toward length. A root that does not exist is a finding,
// so a mistyped root fails. Blind spot: it does not judge the 100-line
// target, only the hard limit.
//
//   node scripts/layout.mjs [root ...]
//   (default: src test negative scripts tools/style/src)

import { existsSync, readdirSync, readFileSync, statSync } from "node:fs"
import { join } from "node:path"

export const maxWidth = 80
export const maxLines = 250
const checkedSuffixes = [".purs", ".mjs"]
const skippedDirectories = new Set(["fixtures", "node_modules", "output"])

const isChecked = (path) =>
  checkedSuffixes.some((suffix) => path.endsWith(suffix))

const filesUnder = (root) =>
  statSync(root).isDirectory()
    ? readdirSync(root)
        .filter((name) => !skippedDirectories.has(name))
        .flatMap((name) => filesUnder(join(root, name)))
    : isChecked(root) ? [root] : []

const physicalLines = (text) => {
  const lines = text.split("\n")
  return lines.at(-1) === "" ? lines.slice(0, -1) : lines
}

/** Every finding in one file's text, as `path:line: message` strings. */
export const findingsIn = (path, text) => {
  const lines = physicalLines(text)
  const wide = lines.flatMap((line, index) => {
    const width = [...line].length
    return width > maxWidth
      ? [`${path}:${index + 1}: ${width} columns (limit ${maxWidth})`]
      : []
  })
  const long = lines.length > maxLines
    ? [`${path}: ${lines.length} lines (limit ${maxLines})`]
    : []
  return [...wide, ...long]
}

const missingRootFinding = (root) => `${root}: root does not exist`

/** Every finding under the roots, and how many files were read. */
export const scan = (roots) => {
  const present = roots.filter((root) => existsSync(root))
  const missing = roots.filter((root) => !existsSync(root))
  const files = present.flatMap(filesUnder)
  const findings = files.flatMap((path) =>
    findingsIn(path, readFileSync(path, "utf8"))
  )
  return { files: files.length,
    findings: [...missing.map(missingRootFinding), ...findings] }
}

if (import.meta.main) {
  const args = process.argv.slice(2)
  const defaults = ["src", "test", "negative", "scripts",
    "tools/style/src"]
  const roots = args.length > 0 ? args : defaults
  const { files, findings } = scan(roots)
  for (const finding of findings) console.error(finding)
  console.log(
    findings.length === 0
      ? `layout: PASS (${files} files)`
      : `layout: FAIL (${findings.length} findings in ${files} files)`
  )
  process.exit(findings.length === 0 ? 0 : 1)
}
