// Spelling gate: American spelling (AGENTS.md, "Writing"; owner,
// 2026-12-03). No word in scripts/spelling-words.txt, a list of British
// forms each with its American one, appears in the project's code or
// prose: every PureScript, script, Python and Markdown file under the
// given roots.
//
// A word matches, lower-case, capitalized or in capitals, when no letter
// stands before it and no lower-case letter after it, so for a listed
// `word`, `wordLine` and `Word` match and `words` does not (list the
// plural as its own entry). The list lives in a `.txt` file, which the
// gate does not read as prose, so the gate and its tests name no British
// form themselves. A root that does not exist is a finding.
// Blind spot: it knows only the listed words, not a dictionary; JSON and
// SVG (quoted example sentences and drawings) and the vendored skills
// are not read; a British form split across a line break is missed.
//
//   node scripts/spelling.mjs [root ...]
//   (default: src test negative scripts tools skills docs README.md
//    AGENTS.md CLAUDE.md vision.md)

import { existsSync, readdirSync, readFileSync, statSync } from "node:fs"
import { dirname, join } from "node:path"
import { fileURLToPath } from "node:url"

const listPath = join(dirname(fileURLToPath(import.meta.url)),
  "spelling-words.txt")
const checkedSuffixes = [".purs", ".mjs", ".js", ".py", ".md"]
const skippedDirectories = new Set(["fixtures", "node_modules", "output",
  ".spago"])

/** The list's entries, `{ british, american }`, from its text. */
export const entriesOf = (text) =>
  text.split("\n").map((line) => line.trim()).filter((line) => line !== "")
    .map((line) => {
      const [british, american] = line.split(/\s+/)
      return { british: british.toLowerCase(), american }
    })

/** The entries of scripts/spelling-words.txt. */
export const listedEntries = () => entriesOf(readFileSync(listPath, "utf8"))

// Lower-case, capitalized or all capitals, with no `i` flag: under it
// `[a-z]` would match capitals too, and `wordLine` would pass.
const patternOf = (entry) => {
  const word = entry.british
  const forms = [word, word[0].toUpperCase() + word.slice(1),
    word.toUpperCase()]
  return new RegExp(`(?<![A-Za-z])(?:${forms.join("|")})(?![a-z])`)
}

/** Every finding in one file's text, as `path:line: word (american)`. */
export const findingsIn = (path, text, entries) => {
  const patterns = entries.map((entry) => ({ entry,
    pattern: patternOf(entry) }))
  return text.split("\n").flatMap((line, index) =>
    patterns.filter(({ pattern }) => pattern.test(line))
      .map(({ entry }) =>
        `${path}:${index + 1}: ${entry.british} (use ${entry.american})`))
}

const isChecked = (path) =>
  checkedSuffixes.some((suffix) => path.endsWith(suffix))

const filesUnder = (root) =>
  statSync(root).isDirectory()
    ? readdirSync(root)
        .filter((name) => !skippedDirectories.has(name))
        .flatMap((name) => filesUnder(join(root, name)))
    : isChecked(root) ? [root] : []

/** Every finding under the roots, and how many files were read. */
export const scan = (roots, entries) => {
  const present = roots.filter((root) => existsSync(root))
  const missing = roots.filter((root) => !existsSync(root))
  const files = present.flatMap(filesUnder)
  const findings = files.flatMap((path) =>
    findingsIn(path, readFileSync(path, "utf8"), entries))
  return { files: files.length,
    findings: [...missing.map((root) => `${root}: root does not exist`),
      ...findings] }
}

if (import.meta.main) {
  const args = process.argv.slice(2)
  const defaults = ["src", "test", "negative", "scripts", "tools", "skills",
    "docs", "README.md", "AGENTS.md", "CLAUDE.md", "vision.md"]
  const entries = listedEntries()
  const { files, findings } = scan(args.length > 0 ? args : defaults,
    entries)
  for (const finding of findings) console.error(finding)
  const passed = findings.length === 0 && entries.length > 0
  console.log(passed ? `spelling: PASS (${files} files)`
    : `spelling: FAIL (${findings.length} findings in ${files} files, ` +
      `${entries.length} listed words)`)
  process.exit(passed ? 0 : 1)
}
