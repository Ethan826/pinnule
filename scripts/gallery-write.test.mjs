// Tests for `npm run gallery` (P2-T04f rulings 2 and 3). `npm run gallery`
// itself runs, build included, twice in one built scratch copy of the
// project. First as checked out: it must exit 0 and write nothing (round
// 2, F1). Then a gallery analysis, the README's preview analysis, a
// corpus row with a plain fixture and a corpus row whose historical
// fixture P2-T04d superseded (ruling 8) are changed, a preview, a preview
// fixture and a superseded fixture are deleted, and SVGs no analysis
// draws are planted in the
// gallery and its plain fixtures (a stale drawing and an unrelated one),
// with stray files elsewhere. It must rewrite exactly each changed
// analysis's drawing, panel copy and plain fixture and restore the deleted
// files, report each, and change nothing else; it must delete no file, but
// name each planted SVG and exit 1 (round 2, F1 to F3). With those removed,
// the gallery and branding tests pass in the copy (round 2, F5).
//
// Blind spot: a write outside the copy (scripts/scratch.mjs).

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { readFileSync, rmSync, writeFileSync } from "node:fs"
import { join } from "node:path"
import { after, describe, it } from "node:test"
import { embedFont, gallery, panelOf, plainGallery } from "./gallery.mjs"
import { buildDirectories, changedPaths, projectCopy, snapshot }
  from "./scratch.mjs"

const plainFixtures = "test/fixtures/p2-t04c-plain"

/** SVGs in the gallery and its plain fixtures that no analysis draws: a
 * drawing of an alternative that is gone, and an unrelated one. */
const undrawn = [`${gallery}/alternatives/3.svg`, `${gallery}/logo.svg`,
  `${plainGallery}/alternatives/3.svg`, `${plainGallery}/logo.svg`]

/** Files the writer does not own, outside the gallery's drawings. */
const strays = ["docs/stray.txt", "test/fixtures/stray.svg",
  `${plainFixtures}/stray.txt`, "docs/previews/stray.txt"]

/** The historical corpus fixtures P2-T04d's descenders superseded
 * (ruling 8), which the writer now keeps. */
const superseded = "test/fixtures/p2-t02-corpus/C04.svg"
const supersededDeleted = "test/fixtures/p2-t03-corpus/C08.svg"

/** Each analysis the copy changes, with the word it replaces. */
const edits = [[`${gallery}/noun-subject.json`, "Love", "Hope"],
  ["docs/previews/road-to-hell.json", "intentions", "deeds"],
  ["docs/corpus/phase-2/C11.json", "foe", "rival"],
  ["docs/corpus/phase-2/C04.json", "timely", "prompt"]]

/** Drawings of the previews kept in Test.Previews and a superseded corpus
 * fixture, deleted from the copy for the writer to restore. */
const deleted = ["docs/previews/love-conquers.svg",
  `${plainFixtures}/previews/clear-thinking.svg`, supersededDeleted]

/** What the writer must write: each edited analysis's drawing, panel copy
 * and plain fixture, and the deleted drawings. */
const rewritten = [...deleted, "docs/previews/road-to-hell-panel.svg",
  "docs/previews/road-to-hell.svg", `${gallery}/noun-subject-panel.svg`,
  `${gallery}/noun-subject.svg`, `${plainFixtures}/corpus/C11.svg`,
  `${plainFixtures}/gallery/noun-subject.svg`,
  `${plainFixtures}/previews/road-to-hell.svg`, superseded]

/** What `pinnule render` writes for the analysis with the switches. */
const drawnFrom = (file, switches) => {
  const drawn = spawnSync(process.execPath,
    ["bin/pinnule.mjs", "render", file, ...switches], { encoding: "utf8" })
  assert.deepEqual([drawn.status, drawn.stderr], [0, ""], file)
  return drawn.stdout
}

const replaceIn = (root) => ([path, word, replacement]) => {
  const text = readFileSync(join(root, path), "utf8")
  assert.ok(text.includes(word), path)
  writeFileSync(join(root, path), text.replaceAll(word, replacement))
}

/** Plants, edits and deletes in the copy as the header says. */
const changeCopy = (root) => {
  for (const path of [...strays, ...undrawn]) {
    writeFileSync(join(root, path), "<svg/>\n")
  }
  edits.forEach(replaceIn(root))
  for (const path of deleted) rmSync(join(root, path))
}

/** Runs `npm run gallery` in the copy; its result and the files it
 * changed. */
const galleryRun = (root) => {
  const before = snapshot(root, buildDirectories)
  const result = spawnSync("npm", ["run", "gallery"],
    { cwd: root, encoding: "utf8" })
  return { result, changed: changedPaths(before,
    snapshot(root, buildDirectories)) }
}

/** Runs the test files in the copy, outside this run's test context. */
const testsIn = (root, files) => {
  const environment = { ...process.env }
  delete environment.NODE_TEST_CONTEXT
  return spawnSync(process.execPath,
    ["--test", "--test-reporter=tap", ...files],
    { cwd: root, encoding: "utf8", env: environment })
}

const reportedIn = (output, pattern) => output.split("\n")
  .filter((line) => pattern.test(line)).sort()

describe("npm run gallery", () => {
  const root = projectCopy({ built: true })
  after(() => rmSync(root, { recursive: true, force: true }))
  const fresh = galleryRun(root)
  changeCopy(root)
  const { result, changed } = galleryRun(root)
  const at = (path) => readFileSync(join(root, path), "utf8")

  it("in a fresh checkout, exits 0 and writes nothing", () => {
    assert.equal(fresh.result.status, 0,
      `${fresh.result.stdout}${fresh.result.stderr}`)
    assert.deepEqual(fresh.changed, [])
    assert.deepEqual(reportedIn(fresh.result.stdout, /^wrote /), [])
  })

  it("exits 1, naming each SVG in the gallery no analysis draws", () => {
    assert.equal(result.status, 1, `${result.stdout}${result.stderr}`)
    assert.deepEqual(reportedIn(result.stderr, /^not drawn: /),
      undrawn.map((path) => `not drawn: ${path}`).sort())
  })

  it("changes only the drawings it writes, deleting nothing", () => {
    assert.deepEqual(changed, [...rewritten].sort())
  })

  it("reports each file it wrote, and no other", () => {
    assert.deepEqual(reportedIn(result.stdout, /^wrote /),
      rewritten.map((path) => `wrote ${path}`).sort())
  })

  it("leaves the undrawn SVGs and the strays as planted", () => {
    for (const path of [...undrawn, ...strays]) {
      assert.equal(at(path), "<svg/>\n", path)
    }
  })

  it("restores the deleted previews as committed", () => {
    for (const path of deleted) {
      assert.ok(readFileSync(join(root, path)).equals(readFileSync(path)),
        path)
    }
  })

  it("draws the edited preview, its panel and fixtures as pinnule does", () => {
    const readme = join(root, "docs/previews/road-to-hell.json")
    const drawn = drawnFrom(readme, embedFont)
    assert.equal(at("docs/previews/road-to-hell.svg"), drawn)
    assert.equal(at("docs/previews/road-to-hell-panel.svg"), panelOf(drawn))
    assert.equal(at(`${plainFixtures}/previews/road-to-hell.svg`),
      drawnFrom(readme, []))
    assert.equal(at(`${plainFixtures}/corpus/C11.svg`),
      drawnFrom(join(root, "docs/corpus/phase-2/C11.json"), []))
  })

  it("draws a superseded corpus fixture as pinnule does, without the font",
    () => {
      assert.equal(at(superseded),
        drawnFrom(join(root, "docs/corpus/phase-2/C04.json"), []))
    })

  it("leaves a copy the gallery and branding tests pass, once the planted " +
    "files are removed", () => {
    for (const path of [...undrawn, ...strays]) rmSync(join(root, path))
    const run = testsIn(root,
      ["scripts/gallery.test.mjs", "scripts/branding.test.mjs"])
    assert.equal(run.status, 0, `${run.stdout}${run.stderr}`)
    assert.match(run.stdout, /^# pass [1-9]/m)
  })
})
