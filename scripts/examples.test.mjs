// Tests for the examples gate, scripts/examples.mjs and its Markdown reader
// scripts/examples-markdown.mjs (skill gate-integrity: every near-miss is a
// must-fail case, and a hidden example never counts).

import assert from "node:assert/strict"
import { execFileSync } from "node:child_process"
import { mkdirSync, mkdtempSync, readFileSync, symlinkSync,
  writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { describe, it } from "node:test"
import * as markdown from "./examples-markdown.mjs"
import * as examples from "./examples.mjs"

describe("examples gate", () => {
  const [fence, metrics] = ["```", "assets/fonts/eb-garamond/metrics.json"]
  const analysis = (sentence, ...alternatives) => JSON.stringify({
    format: 2, sentence, alternatives: alternatives.map(([subject, words,
      modifiers = []]) => ({ subject, predicate: { verb: { words,
      modifiers } } })) })
  const flight = [{ head: { noun: "Birds" } }, ["fly"]]
  const birds = analysis("Birds fly.", flight)
  const readings = analysis("Birds fly.", flight, flight)
  const south = analysis("Birds fly south.",
    [...flight, [{ adverb: "south" }]])
  const block = (name, json) =>
    [`<!-- example: ${name} -->`, `${fence}json`, json, fence]
  const adverb = block("adverb", south)
  const scan = (lines) => markdown.scanSet([{ path: "d.md",
    text: lines.join("\n") + "\n" }])
  const comment = "1: HTML comment that is not a marker"
  const hiding = [ // each hides the adverb example; it is fixed by `adverb`
    [["````", ...adverb, "````"], "1: fence of four or more backticks"],
    [["~~~", ...adverb, "~~~"], "1: fence of tildes"],
    [adverb.map((line) => `  ${line}`), comment],
    [adverb.map((line) => `> ${line}`), comment],
    [["<!--", ...adverb, "-->"], comment],
    [["<!-- a --> <!-- b", ...adverb, "-->"], comment],
    [["<pre>", ...adverb, "</pre>"], "1: raw HTML line"],
    [["<pre>", "", ...adverb, "</pre>"], "1: raw HTML line"]]
  const textBlock = ["```text", "x", fence]
  const [listed, inside] = ["1: indented, quoted or list-item fence",
    "2: fence line inside an open block"]
  const misses = [...hiding,
    [["  ```text", "x", "  ```"], listed, textBlock],
    [["> ```text", "> x", "> ```"], listed, textBlock],
    [["- ```text", "  x", "  ```"], listed, textBlock],
    [["```text", "- ~~~", fence], inside, textBlock],
    [["``` json", "{}", fence], "1: whitespace around the language tag"],
    [["```json ", "{}", fence], "1: whitespace around the language tag"],
    [["```json5", "{}", fence], '1: language tag "json5" is not exactly json'],
    [adverb.slice(1), "1: json block without a marker line"],
    [[adverb[0], "x"], "1: marker not followed by a json fence"],
    [["```text", "```sh", fence], inside, textBlock],
    [["```text", "x"], "1: unclosed fence", textBlock],
    [[...adverb, ...adverb], '5: example name "adverb" used before, at d.md:1',
      [...adverb, ...block("b", birds)]]]
  for (const [bad, finding, fixed = adverb] of misses) {
    it(`reports ${finding}, and not its fixed form`, () => {
      const expected = [finding].flat().map((suffix) => `d.md:${suffix}`)
      assert.deepEqual(scan(bad).findings, expected)
      assert.deepEqual(scan(fixed).findings, [])
    })
  }
  it("judges coverage by construct, never counting a hidden example", () => {
    const counted = (lines) => !examples.coverageFindings("s",
      scan(lines).examples).includes('s: no example named "adverb"')
    assert.deepEqual([adverb, ...hiding.map(([bad]) => bad)].map(counted),
      [true, ...hiding.map(() => false)])
    const copies = examples.requiredNames
      .map((name) => ({ path: "d.md", line: 1, name, json: birds }))
    const findings = examples.coverageFindings("s", copies)
    assert.deepEqual([copies.length, findings.length], [12, 11])
    assert.ok(findings.every((finding) => !finding.includes('"noun-subject"')))
    for (const name of ["noun-subject", "adverb-of-adjective",
      "adverb-of-adverb"]) assert.ok(examples.coverageFindings("s", copies
      .filter((copy) => copy.name !== name))
      .includes(`s: no example named "${name}"`), name)
  })
  it("sees an adverb of an adjective or of an adverb, at any depth", () => {
    const [x, ofAdj, ofAdv] = [{ word: "x" }, "adverb-of-adjective",
      "adverb-of-adverb"]
    const [adj, adv] = [(w) => [{ adjective: w }], (w) => [{ adverb: w }]]
    const [modified, shown] = [{ ...x, modifiers: [{ adverb: "very" }] },
      ([name, subject, verb = []]) => examples.coverageFindings("s", [{ name,
        json: analysis("x", [{ head: { noun: "x" }, modifiers: subject },
          ["x"], verb]) }], [name]).length === 0]
    assert.deepEqual([[ofAdj, adj(modified)], [ofAdv, [], adv(modified)],
      [ofAdv, adj({ ...x, modifiers: adv(modified) })], [ofAdj, adj("x")],
      [ofAdj, adj(x)], [ofAdj, adj({ ...x, modifiers: [x] })],
      [ofAdj, [], adv(modified)], [ofAdv, adj(modified)],
      [ofAdv, [], adv({ ...x, modifiers: [] })], [ofAdv, [], adv({ ...x,
        very: [] })]].map(shown), [true, true, true, ...Array(7).fill(false)])
  })
  it("sees each construct in its gallery analysis, written in v2", () => {
    const shown = examples.requiredNames.map((name) => ({ path: "d.md",
      line: 1, name, json: readFileSync(`docs/gallery/${name}.json`, "utf8") }))
    assert.deepEqual(examples.coverageFindings("s", shown), [])
    const asV1 = shown.map((example) => ({ ...example, json: example.json
      .replace(/\{ "(noun|pronoun|article|adjective|adverb)": ("[^"]*") \}/g,
        '{ "word": $2, "category": "$1" }') }))
    // A category read from a v1 word object counts for nothing.
    assert.deepEqual(examples.coverageFindings("s", asV1).map((finding) =>
      /example "([a-z-]+)"/.exec(finding)[1]), ["noun-subject",
      "pronoun-subject", "article", "adjective", "attributive-noun", "adverb",
      "adverb-of-adjective", "adverb-of-adverb"])
  })
  const readme = (lines) => markdown.scanSet([{ path: "R.md",
    text: lines.join("\n") + "\n" }], { rawHtml: true })
  const logo = ['<p align="center">', '  <img src="a.svg">', "</p>"]
  it("lets the README hold raw HTML, but no fence inside it", () => {
    assert.deepEqual(readme([...logo, "", ...adverb]).findings, [])
    assert.deepEqual(scan([...logo, "", ...adverb]).findings,
      ["d.md:1: raw HTML line"])
    assert.deepEqual(readme([...logo, ...adverb]).findings, [
      "R.md:5: fence line inside raw HTML",
      "R.md:7: fence line inside raw HTML"])
    assert.deepEqual(readme(["<!-- a -->", "", ...adverb]).findings,
      ["R.md:1: HTML comment that is not a marker"])
  })
  it("reports a json fence on a list item, and counts nothing after it",
    () => {
      // The reviewer's case: a list-item fence at the end of the document,
      // holding a format 1 object, which Markdown closes at the end.
      const listed = readme([...adverb, "- ```json", '  { "sentence": "a" }'])
      assert.deepEqual(listed.findings, [
        "R.md:5: indented, quoted or list-item fence",
        "R.md:5: unclosed fence"])
      const after = readme(["- ```text", "  x", "  ```", "", ...adverb])
      assert.deepEqual([after.findings, after.examples.length],
        [["R.md:1: indented, quoted or list-item fence"], 0])
    })
  it("reports an unnamed block and failing examples in the README", () => {
    const set = (lines, required = []) => ({ name: "readme", required,
      rawHtml: true, files: [{ path: "R.md", text: lines.join("\n") + "\n" }] })
    assert.deepEqual([set([...logo, "", ...adverb]), set(adverb.slice(1))]
      .map((one) => examples.setFindings(one, runner)),
    [[], ["R.md:1: json block without a marker line"]])
    const deep = birds.replace("[]", `[${'{"adverb":{"word":"x","modifiers":['
      .repeat(8000)}{"adverb":"x"}${"]}}".repeat(8000)}]`) // 8,000 levels
    const failing = examples.setFindings(set(block("adverb-of-adverb", deep),
      ["adverb-of-adverb"]), runner) // refused at the 33rd (R5), unwalked
    const cause = `verb.modifiers[0]${".adverb.modifiers[0]".repeat(33)}: ` +
      "expected modifiers nested at most 32 deep, found nested deeper than 32"
    assert.deepEqual(failing.map((found) => found.startsWith('R.md:1: example' +
      ' "adverb-of-adverb": check exited 1') && found.includes(cause)), [true],
    String(failing))
  })
  const runner = examples.programRunner(readFileSync(metrics, "utf8"))
  const ran = (json, run = runner) =>
    examples.runFindings({ path: "d.md", line: 2, name: "a", json }, run)
  const tampered = (change) => (args, files) => change(runner(args, files))
  const writing = (writes) => (result) =>
    ({ ...result, writes: writes(result.writes) })
  const firstOnly = writing((writes) => ({ "out/1.svg": writes["out/1.svg"] }))
  const extra = writing((writes) => ({ ...writes, "out/3.svg": "<svg/>" }))
  const doubled = (result) => ({ ...result, stdout: result.stdout.repeat(2) })
  const merged = writing((writes) =>
    ({ "out/1.svg,out/2.svg": writes["out/1.svg"] }))
  const unbound = "<svg>&unbound;</svg>\n"
  const unboundFirst = writing((writes) =>
    ({ ...writes, "out/1.svg": unbound }))
  const printing = (stdout) => (args, files) => args[0] === "render"
    ? { ...runner(args, files), stdout } : runner(args, files)
  const malformed = /render did not print one well-formed SVG document/
  it("runs good examples cleanly", () =>
    assert.deepEqual([...ran(birds), ...ran(readings)], []))
  it("takes bound references as well formed, an unbound one as not", () =>
    assert.deepEqual(["<svg>&amp;&lt;&#38;&#x26;</svg>", unbound]
      .map(examples.isOneSvg), [true, false]))
  for (const [index, [json, run, cause]] of [
    ['{"format": 2, "sentence": "Birds fly."}', runner,
      /check exited 1: .*alternatives/],
    ['{"sentence": "Birds fly.", "alternatives": []}', runner,
      /check exited 1: document: format 1 is no longer read/],
    [birds.replace("fly.", "fly home."), runner, /check exited 1: .*home/],
    [readings, tampered(firstOnly), /wrote out\/1\.svg; expected/],
    [readings, tampered(extra), /out\/3\.svg; expected/],
    [readings, tampered(merged), /wrote out\/1\.svg,out\/2\.svg; expected/],
    [birds, tampered(doubled), malformed],
    [birds, printing("<svg><g></svg>\n"), malformed],
    [birds, printing('<svg viewBox="0 0 1 1">\n<line x1="0"'), malformed],
    [birds, printing(unbound), malformed],
    [readings, tampered(unboundFirst), /out\/1\.svg is not one SVG/],
    [birds, examples.programRunner(null), /render exited 2: .*font/],
  ].entries()) {
    it(`reports a failing example's cause (case ${index + 1})`, () => {
      const findings = ran(json, run)
      assert.deepEqual(findings.map((finding) => cause.test(finding) &&
        finding.startsWith('d.md:2: example "a": ')), [true], String(findings))
    })
  }
  it("reads the skill's front matter, refuses anything else", () => {
    const front = (...lines) => ["---", ...lines, "---", "body"].join("\n")
    const [named, described] = ["name: pinnule-analysis", "description: a"]
    for (const [document, findings] of [[front(named, described), []],
      [front("name: b", described), ['S.md:2: name is not "pinnule-analysis"']],
      [front(named, described, "c: d"), ['S.md:4: unexpected line "c: d"']],
      [front(named), ["S.md: no description in the front matter"]],
      [front(named, named, described),
        ["S.md: 2 name lines in the front matter"]],
      [front(named, described, described),
        ["S.md: 2 description lines in the front matter"]],
      [`---\n${named}`, ["S.md: front matter is not closed"]]]) {
      assert.deepEqual(markdown.frontMatterFindings("S.md", document), findings)
    }
    const sets = [{ name: "s", frontMatter: "S.md", files: [{ path: "S.md",
      text: "body\n" }] }, { name: "p", files: [] }]
    assert.deepEqual(sets.map((set) => examples.setFindings(set, runner)[0]),
      ["S.md: no front matter", "p: no documents"])
  })
  const skillIn = (base) => {
    const skill = join(base, "skills/pinnule-analysis")
    mkdirSync(skill, { recursive: true })
    writeFileSync(join(skill, "SKILL.md"), "See [more](more.md).\n")
    return skill
  }
  const missingIn = (set) => examples.coverageFindings("skill",
    markdown.scanSet(set.files).examples)
  it("reads the skill's directory as one set, and nothing outside", () => {
    const base = mkdtempSync(join(tmpdir(), "examples-"))
    writeFileSync(join(skillIn(base), "more.md"), adverb.join("\n") + "\n")
    writeFileSync(join(base, "other.md"), block("article", birds).join("\n"))
    const missing = missingIn(examples.documentSets(base)[0])
    assert.ok(!missing.includes('skill: no example named "adverb"'))
    assert.ok(missing.includes('skill: no example named "article"'))
  })
  it("refuses a symbolic link in a set and does not read through it", () => {
    const base = mkdtempSync(join(tmpdir(), "examples-"))
    const [outside, link] = [join(base, "outside.md"),
      join(skillIn(base), "more.md")]
    writeFileSync(outside, adverb.join("\n") + "\n")
    symlinkSync(outside, link)
    const skill = examples.documentSets(base)[0]
    assert.ok(missingIn(skill).includes('skill: no example named "adverb"'))
    assert.ok(examples.setFindings(skill, runner)
      .includes(`${link}: symbolic link, not read`))
  })
  it("passes the committed skill, primer and README, naming what it found",
    () => {
      const output = String(execFileSync("node", ["scripts/examples.mjs"]))
      const names = (set) =>
        new RegExp(`^${set}: (.*)$`, "m").exec(output)?.[1] ?? ""
      assert.deepEqual(["skill", "primer"].map((set) => examples
        .requiredNames.filter((name) => !names(set).split(", ")
          .includes(name))), [[], []])
      assert.equal(names("readme"), "love-conquers")
      assert.match(output, /^examples: PASS \(3 sets\)$/m)
    })
})
