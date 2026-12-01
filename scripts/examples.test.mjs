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
  const analysis = (sentence, ...alternatives) => JSON.stringify({ sentence,
    alternatives: alternatives.map(([subject, verb, modifiers = []]) =>
      ({ subject, predicate: { verb, modifiers, directObject: null } })) })
  const flight = [{ head: { word: "Birds", category: "noun" }, modifiers: [] },
    ["fly"]]
  const birds = analysis("Birds fly.", flight)
  const readings = analysis("Birds fly.", flight, flight)
  const south = analysis("Birds fly south.",
    [...flight, [{ word: "south", category: "adverb" }]])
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
  const misses = [...hiding,
    [["  ```text", "x", "  ```"], "1: indented or block-quoted fence",
      textBlock],
    [["> ```text", "> x", "> ```"], "1: indented or block-quoted fence",
      textBlock],
    [["``` json", "{}", fence], "1: whitespace around the language tag"],
    [["```json ", "{}", fence], "1: whitespace around the language tag"],
    [["```json5", "{}", fence], '1: language tag "json5" is not exactly json'],
    [adverb.slice(1), "1: json block without a marker line"],
    [[adverb[0], "x"], "1: marker not followed by a json fence"],
    [["```text", "```sh", fence], "2: fence line inside an open block",
      textBlock], [["```text", "x"], "1: unclosed fence", textBlock],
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
    assert.deepEqual([copies.length, findings.length], [10, 9])
    assert.ok(findings.every((finding) => !finding.includes('"noun-subject"')))
    assert.ok(examples.coverageFindings("s", copies.slice(1))
      .includes('s: no example named "noun-subject"'))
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
    ['{"sentence": "Birds fly."}', runner, /check exited 1: .*alternatives/],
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
  it("passes the committed skill and primer, naming what it found", () => {
    const output = String(execFileSync("node", ["scripts/examples.mjs"]))
    const names = (set) => new RegExp(`^${set}: (.*)$`, "m").exec(output)[1]
    assert.deepEqual(["skill", "primer"].map((set) => examples.requiredNames
      .filter((name) => !names(set).split(", ").includes(name))), [[], []])
  })
})
