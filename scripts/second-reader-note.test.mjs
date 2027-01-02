// Tests for check 4 of the landing (CI-2; scripts/second-reader-note.mjs):
// the check trusts none of the note. Each verdict is recorded by the real
// script and passes; each case then changes one thing and must give
// exactly its findings: the report, or the lesson's file, changed or
// deleted after it was recorded; a note on the parent only; the note edited
// by hand, for each field (the lesson's file another that exists, or named
// by a relative path, and the lesson's words other or empty), with a field
// removed, one added, one not text, and not JSON.

import assert from "node:assert/strict"
import {
  appendFileSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs"
import { after, before, describe, it } from "node:test"
import {
  commitWith,
  createWorld,
  gitIn,
  record,
  removeWorld,
  reportText,
  writeReport,
} from "./landing-fixtures.mjs"
import {
  noteFindings,
  noteOf,
  notesRef,
  sha256Of,
} from "./second-reader-note.mjs"

let world
before(async () => {
  world = await createWorld()
})
after(() => removeWorld(world))

const words = "Keep the lease."

/** The options for a verdict, with a lesson's file of its own. */
const optionsOf = {
  NOTHING: () => [],
  "LESSON ONLY": (name) => ["--recorded-in", writeReport(world, name,
    `Lessons.\n${words}\n`), "--lesson", words],
  "FAILURE STANDS": () =>
    ["--owner-approved", "Land it.", "--date", "2027-01-01"],
}

let commits = 0
/** A new commit with the verdict recorded: `{ commit, report }`. */
const recorded = async (verdict) => {
  commits += 1
  const commit = commitWith(world, world.base,
    { "README.md": `Change ${commits}.\n` }, `Change ${commits}\n`)
  const report = writeReport(world, `report-${commits}.md`,
    reportText(commit, verdict))
  const result = await record(world, commit, report,
    optionsOf[verdict](`lessons-${commits}.md`))
  assert.equal(result.status, 0, result.stderr)
  return { commit, report }
}

const findingsOn = (commit) =>
  noteFindings(world.clone, commit, noteOf(world.clone, commit))

const writeNote = (commit, text) =>
  gitIn(world, world.clone, ["notes", `--ref=${notesRef}`, "add", "-f",
    "-F", "-", commit], `${text}\n`)

/** Edits the note on a new commit with this verdict; gives the findings. */
const edited = async (verdict, change) => {
  const { commit, report } = await recorded(verdict)
  const note = JSON.parse(noteOf(world.clone, commit))
  change(note, { commit, report })
  writeNote(commit, JSON.stringify(note))
  return { commit, report, findings: findingsOn(commit) }
}

describe("second reader's note, the report read again", () => {
  for (const verdict of Object.keys(optionsOf)) {
    it(`passes ${verdict} as recorded`, async () => {
      const { commit } = await recorded(verdict)
      assert.deepEqual(findingsOn(commit), [])
    })
  }

  it("refuses a report changed after it was recorded", async () => {
    const { commit, report } = await recorded("NOTHING")
    const before = sha256Of(readFileSync(report))
    appendFileSync(report, "A late line.\n")
    assert.deepEqual(findingsOn(commit), [`the report ${report} is not ` +
      `the one recorded: its SHA-256 is ${sha256Of(readFileSync(report))}` +
      `, not ${before}`])
  })

  it("refuses a report deleted after it was recorded", async () => {
    const { commit, report } = await recorded("NOTHING")
    rmSync(report)
    assert.deepEqual(findingsOn(commit), [`the report ${report} is gone`])
  })

  it("refuses a lesson's file changed or deleted after the recording",
    async () => {
      const { commit } = await recorded("LESSON ONLY")
      const path = JSON.parse(noteOf(world.clone, commit)).recordedIn
      writeFileSync(path, "Lessons.\n")
      assert.deepEqual(findingsOn(commit),
        [`the lesson's file ${path} does not hold the lesson`])
      rmSync(path)
      assert.deepEqual(findingsOn(commit),
        [`the lesson's file ${path} is gone`])
    })

  it("refuses a commit whose parent alone has a note", async () => {
    const { commit: parent } = await recorded("NOTHING")
    const child = commitWith(world, parent, { "docs/child.md": "Child.\n" },
      "Child\n")
    assert.deepEqual(findingsOn(child),
      [`no verdict is recorded for ${child} under ${notesRef}`])
  })
})

describe("second reader's note, edited by hand", () => {
  it("refuses another commit", async () => {
    const { commit, findings } = await edited("NOTHING", (note) => {
      note.commit = world.base
    })
    assert.deepEqual(findings,
      [`the note on ${commit} is about ${world.base}`])
  })

  it("refuses another verdict, with or without what it needs", async () => {
    const bare = await edited("NOTHING", (note) => {
      note.verdict = "LESSON ONLY"
    })
    assert.deepEqual(bare.findings, [`the note on ${bare.commit} has no ` +
      "recordedIn", `the note on ${bare.commit} has no lesson`])
    const full = await edited("NOTHING", (note, { report }) => {
      note.verdict = "LESSON ONLY"
      note.recordedIn = report
      note.lesson = "Verdict: NOTHING"
    })
    assert.deepEqual(full.findings,
      ["the report's verdict is NOTHING, not the note's LESSON ONLY"])
    const unknown = await edited("NOTHING", (note) => {
      note.verdict = "FINE"
    })
    assert.deepEqual(unknown.findings, [`the note on ${unknown.commit} ` +
      "gives the verdict \"FINE\", none of NOTHING, LESSON ONLY, " +
      "FAILURE STANDS"])
  })

  it("refuses another report, or one not named by an absolute path",
    async () => {
      const gone = `${world.root}/no-report.md`
      const moved = await edited("NOTHING", (note) => {
        note.report = gone
      })
      assert.deepEqual(moved.findings, [`the report ${gone} is gone`])
      const relative = await edited("NOTHING", (note) => {
        note.report = "report.md"
      })
      assert.deepEqual(relative.findings,
        ["the report's path report.md is not absolute"])
    })

  it("refuses another SHA-256", async () => {
    const other = "0".repeat(64)
    const { report, findings } = await edited("NOTHING", (note) => {
      note.sha256 = other
    })
    assert.deepEqual(findings, [`the report ${report} is not the one ` +
      `recorded: its SHA-256 is ${sha256Of(readFileSync(report))}, ` +
      `not ${other}`])
  })

  it("refuses another lesson's file that exists", async () => {
    const { findings, report } = await edited("LESSON ONLY",
      (note, { report: path }) => {
        note.recordedIn = path
      })
    assert.deepEqual(findings,
      [`the lesson's file ${report} does not hold the lesson`])
  })

  it("refuses other words for the lesson, or empty ones", async () => {
    const other = await edited("LESSON ONLY", (note) => {
      note.lesson = "Read the lease."
    })
    const path = JSON.parse(noteOf(world.clone, other.commit)).recordedIn
    assert.deepEqual(other.findings,
      [`the lesson's file ${path} does not hold the lesson`])
    const empty = await edited("LESSON ONLY", (note) => {
      note.lesson = "\n"
    })
    assert.deepEqual(empty.findings, ["the lesson is empty"])
  })

  it("refuses a lesson's path that is relative", async () => {
    const { findings } = await edited("LESSON ONLY", (note) => {
      note.recordedIn = "lessons.md"
    })
    assert.deepEqual(findings,
      ["the lesson's path lessons.md is not absolute"])
  })

  it("refuses empty words of approval", async () => {
    const { findings } = await edited("FAILURE STANDS", (note) => {
      note.ownerApproved = " "
    })
    assert.deepEqual(findings, ["the owner's approval is empty"])
  })

  it("refuses a date that is no day, or after today", async () => {
    const bad = await edited("FAILURE STANDS", (note) => {
      note.date = "2027-13-01"
    })
    assert.deepEqual(bad.findings,
      ["the date 2027-13-01 is not a day written YYYY-MM-DD"])
    const late = await edited("FAILURE STANDS", (note) => {
      note.date = "9999-12-31"
    })
    assert.deepEqual(late.findings, ["the date 9999-12-31 is after today"])
  })

  it("refuses a field removed, one added and one not text", async () => {
    const removed = await edited("FAILURE STANDS", (note) => {
      delete note.date
    })
    assert.deepEqual(removed.findings,
      [`the note on ${removed.commit} has no date`])
    const added = await edited("NOTHING", (note) => {
      note.recordedIn = "docs/lessons.md"
    })
    assert.deepEqual(added.findings, [`the note on ${added.commit} holds ` +
      "recordedIn, which NOTHING does not take"])
    const number = await edited("NOTHING", (note) => {
      note.sha256 = 5
    })
    assert.deepEqual(number.findings, ["the note's sha256 is not text"])
  })

  it("refuses a note that is not a JSON object", async () => {
    const { commit } = await recorded("NOTHING")
    for (const text of ["not json", "[]", "null"]) {
      writeNote(commit, text)
      assert.deepEqual(findingsOn(commit),
        [`the note on ${commit} is not a JSON object`], text)
    }
  })
})
