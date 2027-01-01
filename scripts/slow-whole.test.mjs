// Tests for scripts/slow-whole.mjs (CI-1; skill gate-integrity). A small
// list of five tests in four parts, the jobs' outcomes and the four files
// pass; each case then puts one defect in them and must give exactly its
// one finding, whole: a part that failed, was skipped or was canceled; a
// part missing from `needs`, a job there that is no part, and `needs`
// unset or not an object; a file missing, empty, without its final
// newline, with a blank line or a name twice; a name missing, one the
// list does not hold, and one in another part's file; and the list's own
// faults. The script itself runs once on a directory that passes and once
// on one that does not. The repository's list has no fault and is sorted
// by name.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync }
  from "node:fs"
import { tmpdir } from "node:os"
import { join, resolve } from "node:path"
import { after, describe, it } from "node:test"
import {
  listPath,
  needsVariable,
  readList,
  wholeFindings,
} from "./slow-whole.mjs"

const goodList = [
  "2\tb » one",
  "1\tb » two",
  "1\tc » three",
  "3\td » four",
  "4\te » five",
].map((line) => `${line}\n`).join("")

const goodFiles = {
  1: "b » two\nc » three\n",
  2: "b » one\n",
  3: "d » four\n",
  4: "e » five\n",
}

/** The results GitHub gives a job in `needs`, quoted in a fixture: JSON
 * holds data as GitHub spells it, and the spelling gate does not read it. */
const jobResults = JSON.parse(
  readFileSync("test/fixtures/job-results.json", "utf8"))

const job = (result) => ({ result, outputs: {} })

const goodNeeds = {
  "slow-1": job("success"),
  "slow-2": job("success"),
  "slow-3": job("success"),
  "slow-4": job("success"),
}

/** The findings for the good inputs with the changes given. */
const findingsWith = ({ needs = JSON.stringify(goodNeeds), list = goodList,
  files = {} } = {}) =>
  wholeFindings({ needs, list, files: { ...goodFiles, ...files } })

describe("slow-whole, the jobs' outcomes", () => {
  it("passes four parts that succeeded with the files the list gives", () => {
    assert.deepEqual(findingsWith(), [])
  })

  it("knows GitHub's three results other than success", () => {
    assert.equal(jobResults.passed, "success")
    assert.equal(jobResults.refused.length, 3)
  })

  for (const result of jobResults.refused) {
    it(`refuses a part whose result is ${result}`, () => {
      const needs = JSON.stringify({ ...goodNeeds, "slow-3": job(result) })
      assert.deepEqual(findingsWith({ needs }),
        [`slow-3 ended as ${result}, not success`])
    })
  }

  it("refuses a part missing from needs", () => {
    const { "slow-4": _, ...rest } = goodNeeds
    assert.deepEqual(findingsWith({ needs: JSON.stringify(rest) }),
      ["slow-4 is not among the jobs slow-whole needs"])
  })

  it("refuses a job in needs that is no part", () => {
    const needs = JSON.stringify({ ...goodNeeds, test: job("success") })
    assert.deepEqual(findingsWith({ needs }),
      ["slow-whole needs test, which is not a part"])
  })

  it("refuses needs that is unset or not an object of jobs", () => {
    assert.deepEqual(
      wholeFindings({ needs: undefined, list: goodList, files: goodFiles }),
      [`${needsVariable} is not set, so the parts' outcomes are unknown`])
    for (const needs of ["not json", "[]", "null", "\"success\""]) {
      assert.deepEqual(findingsWith({ needs }),
        [`${needsVariable} is not a JSON object of jobs`], needs)
    }
  })
})

describe("slow-whole, the parts' files", () => {
  it("refuses a missing file", () => {
    assert.deepEqual(findingsWith({ files: { 2: undefined } }),
      ["slow-2 wrote no slow-2.txt"])
  })

  it("refuses an empty file", () => {
    assert.deepEqual(findingsWith({ files: { 2: "" } }),
      ["slow-2.txt is empty"])
  })

  it("refuses a file without its final newline", () => {
    assert.deepEqual(findingsWith({ files: { 2: "b » one" } }),
      ["slow-2.txt does not end in a newline"])
  })

  it("refuses a blank line", () => {
    assert.deepEqual(findingsWith({ files: { 2: "b » one\n\n" } }),
      ["line 2 of slow-2.txt is not a test's name: \"\""])
  })

  it("refuses a name written twice", () => {
    assert.deepEqual(findingsWith({ files: { 4: "e » five\ne » five\n" } }),
      ["slow-4.txt names e » five more than once"])
  })

  it("refuses a name the part did not run", () => {
    assert.deepEqual(findingsWith({ files: { 1: "b » two\n" } }),
      ["slow-1 did not run c » three"])
  })

  it("refuses a name the list does not hold", () => {
    const text = `${goodFiles[1]}z » six\n`
    assert.deepEqual(findingsWith({ files: { 1: text } }),
      ["slow-1 ran z » six, which the list does not hold"])
  })

  it("refuses a name in another part's file", () => {
    const text = `${goodFiles[3]}b » one\n`
    assert.deepEqual(findingsWith({ files: { 3: text } }),
      ["slow-3 ran b » one, which the list gives part 2"])
  })
})

describe("slow-whole, the list", () => {
  const lines = goodList.split("\n").slice(0, -1)
  const listWith = (index, line) => lines
    .map((original, at) => at === index ? line : original)
    .filter((text) => text !== undefined)
    .map((text) => `${text}\n`).join("")

  it("refuses a line that is not a part, a tab and a name", () => {
    assert.deepEqual(findingsWith({ list: listWith(1, "1b » two") }),
      ["line 2 of the list is not a part, a tab and a name: \"1b » two\""])
  })

  it("refuses a part outside 1 to 4", () => {
    assert.deepEqual(findingsWith({ list: listWith(1, "5\tb » two") }),
      ["line 2 of the list gives part \"5\", not 1 to 4"])
  })

  it("refuses a name listed twice", () => {
    assert.deepEqual(findingsWith({ list: `${goodList}3\tb » one\n` }),
      ["the list gives b » one more than once"])
  })

  it("refuses a part the list gives no test", () => {
    assert.deepEqual(findingsWith({ list: listWith(4, undefined) }),
      ["the list gives part 4 no test"])
  })

  it("refuses a list without its final newline", () => {
    assert.deepEqual(findingsWith({ list: goodList.slice(0, -1) }),
      ["the list does not end in a newline"])
  })

  it("reads the repository's list with no fault, sorted by name", () => {
    const { faults, entries } = readList(readFileSync(listPath, "utf8"))
    assert.deepEqual(faults, [])
    const names = entries.map((entry) => entry.name)
    assert.deepEqual(names, [...names].sort())
  })
})

describe("slow-whole, the script", () => {
  const work = mkdtempSync(join(tmpdir(), "slow-whole-"))
  after(() => rmSync(work, { recursive: true, force: true }))
  const script = resolve("scripts/slow-whole.mjs")

  const runIn = (name, files) => {
    const root = join(work, name)
    mkdirSync(join(root, "test/fixtures"), { recursive: true })
    mkdirSync(join(root, "parts"))
    writeFileSync(join(root, listPath), goodList)
    for (const [part, text] of Object.entries(files)) {
      writeFileSync(join(root, "parts", `slow-${part}.txt`), text)
    }
    return spawnSync(process.execPath, [script, "parts"], {
      cwd: root,
      encoding: "utf8",
      env: { ...process.env, [needsVariable]: JSON.stringify(goodNeeds) },
    })
  }

  it("passes a directory with every part's file, exit 0", () => {
    const result = runIn("good", goodFiles)
    assert.equal(result.stderr, "")
    assert.equal(result.stdout, "slow-whole: PASS (5 tests in 4 parts)\n")
    assert.equal(result.status, 0)
  })

  it("fails a directory with a part's file missing, exit 1", () => {
    const { 3: _, ...files } = goodFiles
    const result = runIn("missing", files)
    assert.equal(result.stderr, "slow-3 wrote no slow-3.txt\n")
    assert.equal(result.stdout, "slow-whole: FAIL (1 finding)\n")
    assert.equal(result.status, 1)
  })
})
