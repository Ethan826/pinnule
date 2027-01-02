// Denylist gate. Some strings must never enter this repository. The list
// lives outside it, at ~/.config/pinnule/denylist (one string per
// line, matched case-insensitively), so the list itself cannot leak.
//
// It fails closed: a missing or empty list is a failure, not a pass. It
// prints only file names and line numbers, never the matched text.
//
//   node scripts/denylist.mjs tree             every file in the work tree
//   node scripts/denylist.mjs staged           the index (pre-commit hook)
//   node scripts/denylist.mjs message <file>   a commit message (commit-msg)
//
// scripts/landing-denylist.mjs runs the same matching on git's objects,
// for the landing and the pre-push hook (CI-2).
//
// Blind spots: binary files are not searched, and a string split across
// lines or spelled differently is not found.

import { execFileSync } from "node:child_process"
import { existsSync, readFileSync, readdirSync, statSync } from "node:fs"
import { homedir } from "node:os"
import { join } from "node:path"

export const listPath = join(homedir(), ".config/pinnule/denylist")
// Git metadata and git-ignored build caches (third-party package data).
const skippedDirectories = new Set([".git", ".spago", ".build", "output",
  "node_modules"])

/** The non-blank entries of a list's text, lower-cased. */
export const entriesOf = (text) =>
  text.split("\n").map((line) => line.trim().toLowerCase())
    .filter((line) => line.length > 0)

/** Every `name:line` in a text that holds an entry. */
export const findingsIn = (name, text, entries) =>
  text.split("\n").flatMap((line, index) => {
    const lower = line.toLowerCase()
    return entries.some((entry) => lower.includes(entry))
      ? [`${name}:${index + 1}`]
      : []
  })

const isBinary = (buffer) => buffer.includes(0)

/** A file's text, or nothing for a binary file, which is not searched. */
export const textOf = (buffer) =>
  isBinary(buffer) ? "" : buffer.toString("utf8")

const treeFiles = (root) =>
  readdirSync(root).filter((name) => !skippedDirectories.has(name))
    .flatMap((name) => {
      const path = join(root, name)
      const stat = statSync(path, { throwIfNoEntry: false })
      if (stat === undefined) return []
      return stat.isDirectory() ? treeFiles(path) : [path]
    })

const treeTexts = () =>
  treeFiles(".").map((path) => [path, textOf(readFileSync(path))])

const git = (args) =>
  execFileSync("git", args, { encoding: "buffer", maxBuffer: 1 << 30 })

const stagedTexts = () =>
  git(["diff", "--cached", "--name-only", "-z", "--diff-filter=ACMR"])
    .toString("utf8").split("\0").filter((path) => path.length > 0)
    .map((path) => [path, textOf(git(["show", `:${path}`]))])

const sources = {
  tree: () => treeTexts(),
  staged: () => stagedTexts(),
  message: (file) => [[file, readFileSync(file, "utf8")]],
}

/** The list's entries; none when the list is missing. */
export const readEntries = () =>
  existsSync(listPath) ? entriesOf(readFileSync(listPath, "utf8")) : []

if (import.meta.main) {
  const [mode, argument] = process.argv.slice(2)
  const entries = readEntries()
  if (!Object.hasOwn(sources, mode)) {
    console.error("usage: denylist.mjs tree | staged | message <file>")
    process.exit(2)
  }
  if (entries.length === 0) {
    console.error(`denylist: FAIL (no entries at ${listPath})`)
    process.exit(1)
  }
  const texts = sources[mode](argument)
  const findings = texts.flatMap(([name, text]) =>
    findingsIn(name, text, entries)
  )
  for (const finding of findings) console.error(`denylisted text at ${finding}`)
  console.log(
    findings.length === 0
      ? `denylist: PASS (${texts.length} files, ${entries.length} entries)`
      : `denylist: FAIL (${findings.length} lines)`
  )
  process.exit(findings.length === 0 ? 0 : 1)
}
