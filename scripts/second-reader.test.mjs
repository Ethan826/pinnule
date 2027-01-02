// Tests for scripts/second-reader.mjs (CI-2): recording the verdict. A
// report whose last two lines give this commit and a verdict is recorded
// (scripts/land.test.mjs lands each verdict). Each case below has one
// defect, is refused with exactly its findings, and writes no note: a
// report on another commit; one with two `Verdict:` or two `Commit:`
// lines; one that only quotes them; each option a verdict needs, missing;
// an option it does not take; a lesson's file not in the commit's tree; a
// date that is no day, or after today.

import assert from "node:assert/strict"
import { after, before, describe, it } from "node:test"
import {
  commitWith,
  createWorld,
  record,
  removeWorld,
  reportText,
  writeReport,
} from "./landing-fixtures.mjs"
import { noteOf } from "./second-reader-note.mjs"

let world
let commit
before(async () => {
  world = await createWorld()
  commit = commitWith(world, world.base, { "README.md": "New.\n" },
    "A change\n")
})
after(() => removeWorld(world))

let reports = 0
const reportWith = (text) => {
  reports += 1
  return writeReport(world, `report-${reports}.md`, text)
}

const assertRefused = async (text, options, findings) => {
  const result = await record(world, commit, reportWith(text), options)
  assert.equal(result.status, 1, result.stdout)
  assert.deepEqual(result.errors, findings)
  assert.equal(noteOf(world.clone, commit), undefined)
}

const lastLines = "the report's last line is not \"Verdict: \" and one of " +
  "NOTHING, LESSON ONLY, FAILURE STANDS"

describe("second reader, the report", () => {
  it("refuses a report on another commit", async () => {
    await assertRefused(reportText(world.base, "NOTHING"), [],
      [`the report is on ${world.base}, not ${commit}`])
  })

  it("refuses a report with two Verdict: lines", async () => {
    await assertRefused(`Verdict: LESSON ONLY\n` +
      reportText(commit, "NOTHING"), [],
    ["the report holds \"Verdict:\" 2 times, not once"])
  })

  it("refuses a report with two Commit: lines", async () => {
    await assertRefused(`Commit: ${commit}\n` +
      reportText(commit, "NOTHING"), [],
    ["the report holds \"Commit:\" 2 times, not once"])
  })

  it("refuses a report that only quotes them", async () => {
    await assertRefused(`The form is:\n\n> Commit: ${commit}\n` +
      "> Verdict: NOTHING\n\nThat is all.\n", [], [
      "the report's last line but one is not \"Commit: <full hash>\"",
      lastLines,
    ])
  })

  it("refuses a verdict that is none of the three", async () => {
    await assertRefused(reportText(commit, "FINE"), [], [lastLines])
  })
})

describe("second reader, what each verdict needs", () => {
  const approval = ["--owner-approved", "Land it.", "--date", "2027-01-01"]

  it("refuses LESSON ONLY without --recorded-in", async () => {
    await assertRefused(reportText(commit, "LESSON ONLY"), [],
      ["LESSON ONLY needs --recorded-in"])
  })

  it("refuses FAILURE STANDS without --owner-approved", async () => {
    await assertRefused(reportText(commit, "FAILURE STANDS"),
      approval.slice(2), ["FAILURE STANDS needs --owner-approved"])
  })

  it("refuses FAILURE STANDS without --date", async () => {
    await assertRefused(reportText(commit, "FAILURE STANDS"),
      approval.slice(0, 2), ["FAILURE STANDS needs --date"])
  })

  it("refuses an option the verdict does not take", async () => {
    await assertRefused(reportText(commit, "NOTHING"),
      ["--recorded-in", "docs/lessons.md"],
      ["NOTHING takes no --recorded-in"])
  })

  it("refuses a lesson's file that is not in the commit's tree",
    async () => {
      await assertRefused(reportText(commit, "LESSON ONLY"),
        ["--recorded-in", "docs/none.md"],
        [`docs/none.md is not a file in the tree of ${commit}`])
    })

  it("refuses a date that is no day, or after today", async () => {
    for (const date of ["2027-02-30", "1 January 2027"]) {
      await assertRefused(reportText(commit, "FAILURE STANDS"),
        ["--owner-approved", "Land it.", "--date", date],
        [`the date ${date} is not a day written YYYY-MM-DD`])
    }
    await assertRefused(reportText(commit, "FAILURE STANDS"),
      ["--owner-approved", "Land it.", "--date", "9999-01-01"],
      ["the date 9999-01-01 is after today"])
  })

  it("refuses empty words of approval", async () => {
    await assertRefused(reportText(commit, "FAILURE STANDS"),
      ["--owner-approved", "  ", "--date", "2027-01-01"],
      ["the owner's approval is empty"])
  })

  it("records the verdict once nothing is missing", async () => {
    const result = await record(world, commit,
      reportWith(reportText(commit, "FAILURE STANDS")), approval)
    assert.equal(result.status, 0, result.stderr)
    const note = JSON.parse(noteOf(world.clone, commit))
    assert.deepEqual(Object.keys(note).sort(), ["commit", "date",
      "ownerApproved", "report", "sha256", "verdict"])
    assert.equal(note.commit, commit)
    assert.equal(note.date, "2027-01-01")
  })
})
