// What the fidelity check must refuse by name (gate-integrity's standard
// block, the review's G0-R27, R28, R32, R33 and R41): a stroke drawn twice
// or along another, an appositive's parentheses missing or misplaced, a
// comment or a character XML forbids, a root outside the SVG namespace, a
// viewBox that shows nothing or not everything; and the command's raw
// mode, which reads no ledger file.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync }
  from "node:fs"
import { tmpdir } from "node:os"
import { join, resolve } from "node:path"
import { describe, it } from "node:test"
import { departuresOf, drawingNamed, measureTwin, textAt, withMutant }
  from "./fidelity-fixtures.mjs"
import { paths } from "./fidelity.mjs"

const before = (markup) => [["</svg>", `${markup}\n</svg>`]]
const theSlant = '<line x1="30.00" y1="0.00" x2="50.84" y2="36.10" ' +
  'stroke="black" stroke-width="0.75"/>'
const divider = '<line x1="60.00" y1="-8.07" x2="60.00" y2="8.07" ' +
  'stroke="black" stroke-width="1.50"/>'

describe("fidelity gate: a stroke drawn twice or along another", () => {
  it("errs on a slant drawn twice (G0-R27)", () => {
    assert.throws(() => measureTwin("simple", before(theSlant)),
      /line 2 from \(30, 0\) to \(50.84, 36.1\) lies along line 12/)
  })
  it("errs on a divider drawn twice, the second reversed", () => {
    assert.throws(() => measureTwin("simple", before('<line x1="60.00" ' +
      'y1="8.07" x2="60.00" y2="-8.07" stroke="black" ' +
      'stroke-width="1.50"/>')), /line 4 from .* lies along line 12/)
  })
  it("errs on a short stroke lying along the main line", () => {
    assert.throws(() => measureTwin("simple", before('<line x1="100.00" ' +
      'y1="0.00" x2="110.00" y2="0.00" stroke="black" ' +
      'stroke-width="1.50"/>')), /line 0 from .* lies along line 12/)
  })
  it("reads strokes meeting end to end as they are", () => {
    // Joined attachments at 30 and 109.43 are equally inset by 10.57
    // from the new start at 19.43 and the unchanged divider at 120.
    assert.deepEqual(departuresOf(measureTwin("joined")), [])
  })
})

const curve = (x, bulge) => `<path d="M ${x} -58.00 Q ${bulge} -5.00 ${x} ` +
  '55.00" fill="none" stroke="black" stroke-width="0.75"/>'
const curves = [curve("196.00", "180.00"), curve("294.00", "310.00")]
const apposed = (markup = curves) => () => measureTwin("forks",
  before(markup.join("\n")), "apposed")
const named = (texts) => () => measureTwin("simple", [["</svg>",
  `${texts.join("\n")}\n</svg>`], ['x="18.18" y="-2.25"',
  'x="4.00" y="-2.25"'],
  [theSlant, theSlant.replace('x1="30.00"', 'x1="8.00"')
    .replace('x2="50.84"', 'x2="28.84"')],
  ['x="37.47" y="9.19" transform="rotate(60.00 37.47 9.19)"',
    'x="15.47" y="9.19" transform="rotate(60.00 15.47 9.19)"']], "named")
const bob = textAt("30.00", "-2.25", "( Bob")
const close = textAt("52.00", "-2.25", ")")

describe("fidelity gate: an appositive's parentheses (G0-R28)", () => {
  it("reads two curves, one each side of the fork", () => {
    assert.ok(apposed()().length > 0)
  })
  it("errs on either curve missing, or both", () => {
    assert.throws(apposed([curves[1]]), /0 curves on its left, not one/)
    assert.throws(apposed([curves[0]]), /0 curves on its right, not one/)
    assert.throws(apposed([]), /appositive fork at \(200, 0\) has 0 curves/)
  })
  it("errs on two identical curves, and on a curve off the fork", () => {
    assert.throws(apposed([curves[0], curves[0]]),
      /2 curves on its left, not one/)
    assert.throws(apposed([curve("170.00", "154.00"), curves[1]]),
      /0 curves on its left[^;]*; curve from \(170, -58\)/)
  })
  it("errs on a curve that does not span the fork's height", () => {
    assert.throws(apposed([curves[0], curves[1].replace("55.00", "20.00")]),
      /0 curves on its right, not one/)
  })
  it("errs on curves with no appositive fork", () => {
    assert.throws(() => measureTwin("forks", before(curves.join("\n"))),
      /curve from \(196, -58\) to \(196, 55\) stands by no appositive fork/)
  })
  it("reads a one-line appositive's parentheses in its text (C22)", () => {
    assert.ok(named([bob, close])().length > 0)
  })
  it("errs on a one-line appositive's parenthesis missing", () => {
    assert.throws(named([bob]), /"Bob" .*one "\(" before it and one "\)"/)
    assert.throws(named([textAt("30.00", "-2.25", "Bob"), close]),
      /"Bob" .*one "\(" before it and one "\)"/)
  })
  it("errs on parentheses round a word that is no appositive", () => {
    assert.throws(() => measureTwin("simple", before([textAt("170.00",
      "-2.25", "("), textAt("180.00", "-2.25", ")")].join("\n"))),
    /parentheses round "cats", no appositive/)
  })
})

describe("fidelity gate: markup that shows nothing or not all (G0-R32)", () => {
  const simpleWith = (edits) => () => measureTwin("simple", edits)
  const viewBox = 'viewBox="-20 -30 260 100"'
  it("errs on a comment XML forbids", () => {
    assert.throws(simpleWith(before("<!-- bad -- comment -->")),
      /malformed comment at character \d+/)
    assert.throws(simpleWith(before("<!-- bad --->")), /malformed comment/)
  })
  it("errs on a character XML forbids, wherever it stands (G0-R41)", () => {
    assert.throws(simpleWith(before("<!-- a \u0000 b -->")),
      /character U\+0000 at character \d+, which XML forbids/)
    assert.throws(simpleWith([[">dog<", ">d\u0001og<"]]),
      /character U\+0001 at character \d+, which XML forbids/)
    assert.throws(simpleWith([[">dog<", ">d&#0;og<"]]),
      /reference "&#0;" to U\+0000, which XML forbids/)
    assert.throws(simpleWith([[">dog<", `>d${String.fromCodePoint(0xFFFE)}` +
      "og<"]]), /U\+FFFE/)
  })
  it("errs on a root outside the SVG namespace (G0-R41)", () => {
    const space = 'xmlns="http://www.w3.org/2000/svg"'
    assert.throws(simpleWith([[space, 'xmlns="urn:wrong"']]),
      /<svg> is in namespace "urn:wrong", not SVG's/)
    assert.throws(simpleWith([[` ${space}`, ""]]),
      /<svg> is in no namespace, not SVG's/)
  })
  it("errs on a viewBox missing, empty or not four numbers", () => {
    assert.throws(simpleWith([[` ${viewBox}`, ""]]), /has no viewBox/)
    assert.throws(simpleWith([[viewBox, 'viewBox="0.00 0.00 0.00 0.00"']]),
      /viewBox "0.00 0.00 0.00 0.00" has no area/)
    assert.throws(simpleWith([[viewBox, 'viewBox="0 0 10"']]),
      /viewBox "0 0 10" is not four numbers/)
  })
  it("errs on a stroke or a word the viewBox leaves out", () => {
    assert.throws(simpleWith([[viewBox, 'viewBox="-20 -30 200 100"']]),
      /line 0 from \(0, 0\) to \(200, 0\) lies outside the viewBox/)
    assert.throws(simpleWith([[viewBox, 'viewBox="-20 -10 260 80"']]),
      /text "dog" at \(18.18, -2.25\) lies outside the viewBox/)
  })
  it("reads every fixture whole", () => {
    for (const name of ["simple", "complement", "forks", "joined",
      "relative", "phrase"]) {
      assert.ok(drawingNamed(name).includes("viewBox"), name)
      assert.ok(measureTwin(name).length > 0, name)
    }
  })
})

/** The command run in a directory holding only the print files, a parts
 * list with no sentence, and ledger files that are not JSON. */
const rawRunOf = (script) => {
  const place = mkdtempSync(join(tmpdir(), "fidelity-raw-"))
  try {
    const print = join(place, "docs/corpus/print")
    mkdirSync(print, { recursive: true })
    for (const path of [paths.targets, paths.glyphs]) {
      writeFileSync(join(place, path), readFileSync(path))
    }
    writeFileSync(join(place, paths.parts), '{ "sentences": [] }')
    writeFileSync(join(place, paths.ledger), "{ not json")
    writeFileSync(join(place, paths.start), "{ not json")
    return spawnSync(process.execPath, [resolve(script), "--raw"],
      { cwd: place, encoding: "utf8" })
  } finally {
    rmSync(place, { recursive: true, force: true })
  }
}

describe("fidelity gate: raw mode reads no ledger file (G0-R33)", () => {
  it("gives its verdict with both ledger files unreadable", () => {
    const run = rawRunOf("scripts/fidelity.mjs")
    assert.doesNotMatch(run.stderr, /SyntaxError/)
    assert.match(run.stderr, /parts.json has no sentence C02/)
    assert.match(run.stdout, /fidelity: 0 sentences, .* findings: FAIL/)
    assert.equal(run.status, 1)
  })
  it("is caught: a broken copy whose raw mode reads the ledger", async () => {
    const run = await withMutant({ module: "fidelity.mjs",
      from: "ledger: raw ? null : entriesAt(paths.ledger),",
      to: "ledger: entriesAt(paths.ledger)," },
    (copy) => rawRunOf(join(copy, "fidelity.mjs")))
    assert.match(run.stderr, /SyntaxError/)
  })
})
