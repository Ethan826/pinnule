// No format 1 remains (P2-T01 ruling 5, and its test "No v1 remains"):
// every .json file under docs/ and skills/, and every json block in a
// Markdown file there or in README.md, is a document with "format": 2.
// docs/plans/ is not scanned: its task files and plans are records written
// for agents, not documentation a reader copies from (owner, ruling R1).
//
// A json block is any fenced block at column 0 whose info string starts
// with "json", whatever its fence (backticks or tildes, three or more),
// closed by a fence at column 0 of the same character at least as long; an
// unclosed one runs to the end. That over-matches on purpose: a block that
// is not valid JSON fails too. A fence form is any line whose text, after
// indentation, block-quote markers and list markers (`-`, `*`, `+`, `1.`,
// `1)`), starts with three backticks or tildes. One not at column 0, of
// any language, is reported, as the examples gate reports it, and never
// opens or closes a block here, so a container's fence that Markdown ends
// with its container cannot swallow what follows (P2-T01, round 2, F1).
// Outside a block, an HTML comment is open from each `<!--` to the next
// `-->`, read in order as the examples gate reads them; a fence form while
// one is open is reported and never opens a block (round 3, F2). Blind
// spots: JSON written in prose or in a block not tagged json, and files
// outside these roots.

import assert from "node:assert/strict"
import { mkdirSync, mkdtempSync, readdirSync, readFileSync, statSync,
  writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join } from "node:path"
import { describe, it } from "node:test"

const roots = ["docs", "skills", "README.md"]
const records = join("docs", "plans")
const formatVersion = 2

const filesUnder = (base, path) => {
  if (path === records) return []
  const full = join(base, path)
  return statSync(full).isDirectory() ? readdirSync(full).sort()
    .flatMap((name) => filesUnder(base, join(path, name))) : [path]
}

const fenceLine = /^((?:\s|>|[-*+]|\d+[.)])*)(`{3,}|~{3,})\s*(.*)$/
// Whether a comment is open after a line, from each opener and closer on it.
const commentOpenAfter = (line, open) => {
  const at = line.indexOf(open ? "-->" : "<!--")
  return at < 0 ? open
    : commentOpenAfter(line.slice(at + (open ? 3 : 4)), !open)
}
// Each json block of a Markdown text, its first line and its text as
// written; each fence form not at column 0; and each fence form while an
// HTML comment is open. This scan reports the last two and never opens or
// closes a block with them.
export const jsonBlocks = (text) => {
  const [blocks, unread, commented] = [[], [], []]
  let [open, comment] = [null, false]
  const closeOpen = () => {
    if (open?.json) blocks.push({ line: open.line,
      text: open.body.join("\n") })
    open = null
  }
  for (const [index, line] of text.split("\n").entries()) {
    const fence = fenceLine.exec(line)
    const atColumnZero = fence !== null && fence[1] === ""
    if (open === null && comment) {
      if (fence !== null) commented.push(index + 1)
      comment = commentOpenAfter(line, comment)
      continue
    }
    if (fence !== null && !atColumnZero) unread.push(index + 1)
    if (open === null && atColumnZero) open = { run: fence[2],
      json: fence[3].startsWith("json"), line: index + 1, body: [] }
    else if (open !== null && atColumnZero && fence[3].trim() === "" &&
      fence[2][0] === open.run[0] && fence[2].length >= open.run.length) {
      closeOpen()
    } else if (open !== null) open.body.push(line)
    else comment = commentOpenAfter(line, comment)
  }
  closeOpen()
  return { unread, commented, blocks }
}

const isCurrent = (json) => {
  try { return JSON.parse(json)?.format === formatVersion } catch {
    return false
  }
}

// Every document scanned under base, and each one not in format 2.
export const formatFindings = (base) => {
  const files = roots.flatMap((root) => filesUnder(base, root))
  const read = (path) => readFileSync(join(base, path), "utf8")
  const markdown = (path) => jsonBlocks(read(path))
  const documents = files.flatMap((path) => {
    if (path.endsWith(".json")) return [{ place: path, text: read(path) }]
    return path.endsWith(".md") ? markdown(path).blocks.map((block) =>
      ({ place: `${path}:${block.line}`, text: block.text })) : []
  })
  const fencesIn = (path) => {
    const { unread, commented } = markdown(path)
    return [...unread.map((line) =>
      `${path}:${line}: indented, quoted or list-item fence, not read`),
    ...commented.map((line) =>
      `${path}:${line}: fence line inside an HTML comment, not read`)]
  }
  const fences = files.filter((path) => path.endsWith(".md"))
    .flatMap(fencesIn)
  return { scanned: documents.map(({ place }) => place),
    findings: [...documents.filter((document) => !isCurrent(document.text))
      .map(({ place }) => `${place}: not "format": 2`), ...fences] }
}

describe("format version", () => {
  it("finds no document of format 1 in docs/, skills/ or README.md", () => {
    const { scanned, findings } = formatFindings(".")
    assert.deepEqual(findings, [])
    // The gallery's 10 files, the skill's 11 blocks, the primer's 14 and
    // the README's one.
    assert.ok(scanned.length >= 36, String(scanned.length))
    for (const member of ["docs/gallery/noun-subject.json",
      "docs/grammar-primer.md:", "skills/pinnule-analysis/examples.md:",
      "skills/pinnule-analysis/format.md:", "README.md:"]) {
      assert.ok(scanned.some((place) => place.startsWith(member)), member)
    }
    assert.deepEqual(scanned.filter((place) =>
      place.startsWith("docs/plans/")), [])
  })
  const fenced = (open, body, close) => [open, body, close].join("\n")
  const [current, old] = ['{ "format": 2 }', '{ "sentence": "a" }']
  const baseWith = (files) => {
    const base = mkdtempSync(join(tmpdir(), "format-version-"))
    for (const directory of ["docs", "skills/s"])
      mkdirSync(join(base, directory), { recursive: true })
    for (const [path, text] of Object.entries({ "README.md": "", ...files })) {
      mkdirSync(dirname(join(base, path)), { recursive: true })
      writeFileSync(join(base, path), text)
    }
    return base
  }
  const unreadAt = (places) => places.map((place) =>
    `${place}: indented, quoted or list-item fence, not read`)
  const commentedAt = (places) => places.map((place) =>
    `${place}: fence line inside an HTML comment, not read`)
  it("reports a format 1 file and each kind of format 1 block", () => {
    const base = baseWith({ "docs/old.json": old, "docs/new.json": current,
      "skills/s/a.md": [fenced("```json", old, "```"),
        fenced("~~~~json", current, "~~~~"), fenced("  ```json", old, "  ```"),
        fenced("> ```json5", old, "> ```"), fenced("```text", old, "```"),
        fenced("```json", "{ not json", "```")].join("\n"),
      "README.md": fenced("```json", old, "```") })
    const { scanned, findings } = formatFindings(base)
    assert.deepEqual(findings, [...["docs/old.json", "skills/s/a.md:1",
      "skills/s/a.md:16", "README.md:1"].map((place) =>
      `${place}: not "format": 2`),
    ...unreadAt(["skills/s/a.md:7", "skills/s/a.md:9", "skills/s/a.md:10",
      "skills/s/a.md:12"])])
    assert.equal(scanned.length, 6, scanned.join(", "))
  })
  it("ignores a format 1 record under docs/plans/, and nowhere else", () => {
    // The reviewer's pair (round 3, F1), with near misses: a file named
    // like the directory, and a plans directory deeper in docs/.
    const base = baseWith({ "docs/plans/record.json": old,
      "docs/plans/task.md": fenced("```json", old, "```"),
      "docs/plans/deeper/task.md": fenced("  ```json", old, "  ```"),
      "docs/guide.md": fenced("```json", old, "```"),
      "docs/plans.md": fenced("```json", old, "```"),
      "docs/gallery/plans/a.json": old })
    const { scanned, findings } = formatFindings(base)
    assert.deepEqual(findings, ["docs/gallery/plans/a.json",
      "docs/guide.md:1", "docs/plans.md:1"].map((place) =>
      `${place}: not "format": 2`))
    assert.deepEqual(scanned, ["docs/gallery/plans/a.json",
      "docs/guide.md:1", "docs/plans.md:1"])
  })
  it("reports a fence on a list item, and reads on after it", () => {
    // The reviewer's case: a list-item fence at the end of the document,
    // holding a format 1 object, which Markdown closes at the end.
    const readme = [fenced("```json", current, "```"), "", "- ```json",
      `  ${old}`].join("\n")
    const after = ["1. ```text", "   x", "   ```", fenced("```json", old,
      "```")].join("\n")
    const base = baseWith({ "README.md": readme, "skills/s/a.md": after })
    const { scanned, findings } = formatFindings(base)
    assert.deepEqual(findings, [`skills/s/a.md:4: not "format": 2`,
      ...unreadAt(["skills/s/a.md:1", "skills/s/a.md:3", "README.md:5"])])
    assert.deepEqual(scanned, ["skills/s/a.md:4", "README.md:1"])
  })
  it("reports a quoted fence, which never hides a block after it", () => {
    // The reviewer's case (round 2, F1): a quoted text fence, never closed,
    // which Markdown ends with its quote, then a top-level format 1 block.
    const readme = ["> ```text", "> x", "", fenced("```json", old, "```")]
      .join("\n")
    const { scanned, findings } = formatFindings(baseWith({
      "README.md": readme }))
    assert.deepEqual(findings, [`README.md:4: not "format": 2`,
      ...unreadAt(["README.md:1"])])
    assert.deepEqual(scanned, ["README.md:4"])
  })
  it("reports a fence in an HTML comment, which never hides a block", () => {
    // The reviewer's case (round 3, F2): a text fence between the comment's
    // delimiters, the comment closed, then a top-level format 1 block.
    const gallery = "docs/gallery/README.md"
    const commented = ["<!--", "```text", "-->", fenced("```json", old,
      "```")].join("\n")
    const { scanned, findings } = formatFindings(baseWith({
      [gallery]: commented }))
    assert.deepEqual(findings, [`${gallery}:4: not "format": 2`,
      ...commentedAt([`${gallery}:2`])])
    assert.deepEqual(scanned, [`${gallery}:4`])
  })
  it("reads comments in order, and none inside a block", () => {
    // A comment opened and closed on one line, then one opened after text
    // and closed after a second opener; a block whose body holds "<!--".
    const readme = ["<!-- a --> b", fenced("```json", old, "```"),
      "text <!-- c <!--", "~~~json", "d -->", fenced("```text", "<!--",
        "```"), fenced("```json", old, "```")].join("\n")
    const { scanned, findings } = formatFindings(baseWith({
      "README.md": readme }))
    assert.deepEqual(findings, [...["README.md:2", "README.md:11"].map(
      (place) => `${place}: not "format": 2`), ...commentedAt(
      ["README.md:6"])])
    assert.deepEqual(scanned, ["README.md:2", "README.md:11"])
  })
})
