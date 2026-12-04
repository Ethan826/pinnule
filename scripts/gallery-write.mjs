// The writing step of `npm run gallery` (P2-T04f ruling 2), run after a
// build. It draws, through the code the gallery, branding and preview
// tests check with (scripts/gallery.mjs's `render` and `panelOf`, and the
// lists the compiled Test.Previews and Test.CorpusPlain export):
//
// - every gallery drawing and its panel copy, into docs/gallery/;
// - every preview, and the panel copy of the README's drawing and of
//   each preview whose analysis is committed in docs/previews/ (the
//   compiled Test.Previews' `committedPreviews`, P2-T05b R1), into
//   docs/previews/;
// - the plain-output fixtures under test/fixtures/p2-t04c-plain/: the
//   gallery's, the previews' and the corpus rows';
// - the historical corpus fixtures P2-T04d superseded (its ruling 8),
//   where Test.Corpus's `supersededRows` says each is kept.
//
// It draws into a temporary directory first, then writes each of those
// files whose bytes differ, printing `wrote <path>` for each, and touches
// nothing else. It never deletes and keeps no record (round 2, F1 to F3):
// after writing, it names on stderr, as `not drawn: <path>`, every `.svg`
// in docs/gallery/ and the gallery's plain fixtures that no current
// analysis draws, stale or unrelated alike, and exits 1, so a person
// removes them. Paths are from the working directory, so a test can run
// it in a copy.
//
// Blind spot: it trusts the build before it, which scripts/tier-scripts.mjs
// requires `npm run gallery` to run first; and it names no undrawn SVG
// under docs/previews/ or the previews' and corpus rows' plain fixtures,
// which the branding test and Test.Previews and Test.CorpusPlain check.
//
//   node scripts/gallery-write.mjs

import { existsSync, mkdirSync, mkdtempSync, readFileSync, rmSync,
  writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join } from "node:path"
import { gallery, isPanel, panelSuffix, plainGallery, previewDirectory,
  readmeDrawing, relativeFiles, render } from "./gallery.mjs"

const corpusDirectory = "docs/corpus/phase-2"

/** A compiled test module's exports, from this checkout's output. */
const compiled = (module) =>
  import(new URL(`../output/${module}/index.js`, import.meta.url).href)

/** Writes each analysis ({ name: JSON text }) into a new directory. */
const staged = (directory, analyses) => {
  mkdirSync(directory, { recursive: true })
  for (const [name, text] of Object.entries(analyses)) {
    writeFileSync(join(directory, `${name}.json`), text)
  }
  return directory
}

/** Draws the analyses under `from` into `<into>` and, without the font,
 * `<into>-plain`, each with its panel copies. */
const drawBoth = (from, into) => {
  render(from, into)
  render(from, `${into}-plain`, [])
}

/** The files to write: each target path with the drawn file it takes. */
const targetsIn = (work,
  { previewNames, previewFixtures, panelNames, kept }) => {
  const drawings = (directory) => relativeFiles(join(work, directory))
  const plain = (directory) => drawings(`${directory}-plain`)
    .filter((path) => !isPanel(path))
  const under = (to, from) => (path) => [join(to, path), join(work, from, path)]
  return [
    ...drawings("gallery").map(under(gallery, "gallery")),
    ...plain("gallery").map(under(plainGallery, "gallery-plain")),
    ...previewNames.map((name) => `${name}.svg`)
      .concat(panelNames.map((name) => `${name}${panelSuffix}`))
      .map(under(previewDirectory, "previews")),
    ...previewNames.map((name) => `${name}.svg`)
      .map(under(previewFixtures, "previews-plain")),
    ...kept.map(({ row, directory }) =>
      under(directory, "corpus-plain")(`${row}.svg`)),
  ]
}

/** Every `.svg` in the gallery and its plain fixtures that no current
 * analysis draws, stale or unrelated, for a person to remove. */
const undrawnOf = (targets) => [gallery, plainGallery]
  .flatMap((directory) => relativeFiles(directory)
    .map((path) => join(directory, path)))
  .filter((path) => path.endsWith(".svg") && !targets.includes(path))

const differs = (target, source) => !existsSync(target) ||
  !readFileSync(target).equals(readFileSync(source))

const write = ([target, source]) => {
  mkdirSync(dirname(target), { recursive: true })
  writeFileSync(target, readFileSync(source))
  console.log(`wrote ${target}`)
}

const readText = (path) => readFileSync(path, "utf8")

/** Test.Previews' previews, its committed previews and the README's
 * drawing, as analyses, with where their plain fixtures are kept and
 * which have panels: the README's drawing and the committed previews. */
const previewSources = async () => {
  const { previews, committedPreviews, plainBeforeDirectory } =
    await compiled("Test.Previews")
  const panelNames = [readmeDrawing, ...committedPreviews]
  const committedPair = (name) =>
    [name, readText(join(previewDirectory, `${name}.json`))]
  const pairOf = ({ name, json }) => [name, json]
  return {
    analyses: Object.fromEntries([...previews.map(pairOf),
      ...panelNames.map(committedPair)]),
    fixtures: plainBeforeDirectory,
    panelNames,
  }
}

/** Test.CorpusPlain's rows and Test.Corpus's superseded rows, as
 * analyses, with where each is kept. */
const rowSources = async () => {
  const { compoundRows, plainBefore } = await compiled("Test.CorpusPlain")
  const { supersededRows } = await compiled("Test.Corpus")
  const kept = [...compoundRows.map((row) => ({ row, directory: plainBefore })),
    ...supersededRows]
  const pairOf = ({ row }) =>
    [row, readText(join(corpusDirectory, `${row}.json`))]
  return { kept, analyses: Object.fromEntries(kept.map(pairOf)) }
}

/** Draws everything into work; returns each target with its drawing. */
const drawAll = async (work) => {
  const previews = await previewSources()
  const rows = await rowSources()
  drawBoth(gallery, join(work, "gallery"))
  drawBoth(staged(join(work, "preview-analyses"), previews.analyses),
    join(work, "previews"))
  render(staged(join(work, "row-analyses"), rows.analyses),
    join(work, "corpus-plain"), [])
  return targetsIn(work, { previewNames: Object.keys(previews.analyses),
    previewFixtures: previews.fixtures, panelNames: previews.panelNames,
    kept: rows.kept })
}

/** Draws everything, writes what differs, then names on stderr each SVG
 * no analysis draws; returns how many files it wrote, and those SVGs. */
const writeAll = async (work) => {
  const targets = await drawAll(work)
  const changed = targets.filter(([target, source]) =>
    differs(target, source))
  changed.forEach(write)
  const undrawn = undrawnOf(targets.map(([target]) => target))
  for (const path of undrawn) console.error(`not drawn: ${path}`)
  return { written: changed.length, undrawn }
}

/** Sets exit code 1 when an SVG no analysis draws is left. */
const reportUndrawn = (undrawn) => {
  if (undrawn.length > 0) {
    console.error(`gallery: ${undrawn.length} SVGs no analysis draws; ` +
      "remove them by hand")
    process.exitCode = 1
  }
}

if (import.meta.main) {
  const work = mkdtempSync(join(tmpdir(), "pinnule-gallery-"))
  try {
    const { written, undrawn } = await writeAll(work)
    console.log(`gallery: ${written} files written`)
    reportUndrawn(undrawn)
  } finally {
    rmSync(work, { recursive: true, force: true })
  }
}
