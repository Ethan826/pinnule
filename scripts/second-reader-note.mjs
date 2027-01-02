// The second reader's verdict (CI-2; the `retrospective` skill, "The
// second reader"), as scripts/second-reader.mjs records it and check 4 of
// the landing reads it again. The note, under refs/notes/second-reader
// (git's `git-notes` manual), is JSON: the commit, the verdict, the
// report's absolute path and SHA-256, and what the verdict needs: nothing
// for NOTHING; for LESSON ONLY, `recordedIn`, the absolute path of a file
// that exists, and `lesson`, the words of the lesson, which the file holds
// word for word (owner, 2027-01-01; the file need not be in the commit);
// `ownerApproved` and `date` for FAILURE STANDS (the owner's words
// approving the landing after being told of the failure, and the day). The
// report's last two lines are `Commit: <full hash>` and `Verdict: <one of
// the three>`, and each of `Commit:` and `Verdict:` appears once in it.
//
// The check trusts none of the note: it reads the report and the lesson's
// file again and requires the same hash, commit and verdict, the lesson's
// words in its file, and each field the verdict needs, so a note written or
// edited by hand gets no further.
//
// Blind spots: the coordinator writes the note. It shows that a report
// gave that verdict, and cannot show that the reader was given everything,
// or that the words recorded are the lesson the reader meant.

import { createHash } from "node:crypto"
import { readFileSync } from "node:fs"
import { isAbsolute } from "node:path"
import { gitText } from "./landing-git.mjs"

/** The ref the notes live under. */
export const notesRef = "refs/notes/second-reader"

/** What each verdict needs beyond the commit, verdict and report. */
export const verdictNeeds = {
  NOTHING: [],
  "LESSON ONLY": ["recordedIn", "lesson"],
  "FAILURE STANDS": ["ownerApproved", "date"],
}

const verdicts = Object.keys(verdictNeeds)

const baseFields = ["commit", "verdict", "report", "sha256"]

/** A file's SHA-256, in hexadecimal. */
export const sha256Of = (buffer) =>
  createHash("sha256").update(buffer).digest("hex")

const occurrences = (text, word) => text.split(word).length - 1

const lastLines = (text) => {
  const lines = text.split("\n")
  return lines.at(-1) === "" ? lines.slice(0, -1) : lines
}

/** A report's commit and verdict, from its last two lines:
 * `{ commit, verdict, findings }`. */
export const readReport = (text) => {
  const counted = ["Commit:", "Verdict:"].flatMap((word) => {
    const times = occurrences(text, word)
    return times === 1
      ? []
      : [`the report holds "${word}" ${times} times, not once`]
  })
  const lines = lastLines(text)
  const commit = /^Commit: ([0-9a-f]{40}|[0-9a-f]{64})$/
    .exec(lines.at(-2) ?? "")?.[1]
  const verdict = /^Verdict: (.*)$/.exec(lines.at(-1) ?? "")?.[1]
  const findings = [
    ...counted,
    ...(commit === undefined
      ? ["the report's last line but one is not \"Commit: <full hash>\""]
      : []),
    ...(verdicts.includes(verdict)
      ? []
      : [`the report's last line is not "Verdict: " and one of ` +
        verdicts.join(", ")]),
  ]
  return { commit, verdict, findings }
}

/** The note on a commit, as its text, or `undefined`. */
export const noteOf = (cwd, commit) =>
  gitText(cwd, ["notes", `--ref=${notesRef}`, "show", commit])

const isDay = (text) => {
  if (!/^\d{4}-\d{2}-\d{2}$/.test(text)) return false
  const day = new Date(`${text}T00:00:00Z`)
  return !Number.isNaN(day.getTime()) &&
    day.toISOString().slice(0, 10) === text
}

const twoDigits = (number) => String(number).padStart(2, "0")

/** Today, on this machine's clock and in its time zone. */
const today = () => {
  const now = new Date()
  return `${now.getFullYear()}-${twoDigits(now.getMonth() + 1)}-` +
    twoDigits(now.getDate())
}

const lessonFileFindings = (path, lesson) => {
  if (!isAbsolute(path)) return [`the lesson's path ${path} is not absolute`]
  const buffer = readIfThere(path)
  if (buffer === undefined) return [`the lesson's file ${path} is gone`]
  return buffer.toString("utf8").includes(lesson) ? []
    : [`the lesson's file ${path} does not hold the lesson`]
}

const needFindings = (note) => ({
  recordedIn: () => lessonFileFindings(note.recordedIn, note.lesson),
  lesson: () => note.lesson.trim() === "" ? ["the lesson is empty"] : [],
  ownerApproved: () => note.ownerApproved.trim() === ""
    ? ["the owner's approval is empty"]
    : [],
  date: () => {
    if (!isDay(note.date)) {
      return [`the date ${note.date} is not a day written YYYY-MM-DD`]
    }
    return note.date > today() ? [`the date ${note.date} is after today`]
      : []
  },
})

const fieldFindings = (commit, note) => {
  if (!verdicts.includes(note.verdict)) {
    return [`the note on ${commit} gives the verdict ` +
      `${JSON.stringify(note.verdict)}, none of ${verdicts.join(", ")}`]
  }
  const fields = [...baseFields, ...verdictNeeds[note.verdict]]
  return [
    ...fields.filter((field) => !Object.hasOwn(note, field))
      .map((field) => `the note on ${commit} has no ${field}`),
    ...Object.keys(note).filter((field) => !fields.includes(field))
      .map((field) => `the note on ${commit} holds ${field}, which ` +
        `${note.verdict} does not take`),
    ...fields.filter((field) => Object.hasOwn(note, field) &&
      typeof note[field] !== "string")
      .map((field) => `the note's ${field} is not text`),
  ]
}

const readIfThere = (path) => {
  try {
    return readFileSync(path)
  } catch {
    return undefined
  }
}

const reportFindings = (commit, note) => {
  if (!isAbsolute(note.report)) {
    return [`the report's path ${note.report} is not absolute`]
  }
  const buffer = readIfThere(note.report)
  if (buffer === undefined) return [`the report ${note.report} is gone`]
  if (sha256Of(buffer) !== note.sha256) {
    return [`the report ${note.report} is not the one recorded: its ` +
      `SHA-256 is ${sha256Of(buffer)}, not ${note.sha256}`]
  }
  const report = readReport(buffer.toString("utf8"))
  if (report.findings.length > 0) return report.findings
  return [
    ...(report.commit === commit
      ? []
      : [`the report is on ${report.commit}, not ${commit}`]),
    ...(report.verdict === note.verdict
      ? []
      : [`the report's verdict is ${report.verdict}, not the note's ` +
        note.verdict]),
  ]
}

/** Findings about a note's text on a commit (full hash); none when the
 * report, read again, gives this verdict on this commit and the note holds
 * what the verdict needs. */
export const noteFindings = (cwd, commit, text) => {
  if (text === undefined) {
    return [`no verdict is recorded for ${commit} under ${notesRef}`]
  }
  let note
  try {
    note = JSON.parse(text)
  } catch {
    note = undefined
  }
  if (typeof note !== "object" || note === null || Array.isArray(note)) {
    return [`the note on ${commit} is not a JSON object`]
  }
  const fields = fieldFindings(commit, note)
  if (fields.length > 0) return fields
  const needs = needFindings(note)
  return [
    ...(note.commit === commit
      ? []
      : [`the note on ${commit} is about ${note.commit}`]),
    ...reportFindings(commit, note),
    ...verdictNeeds[note.verdict].flatMap((field) => needs[field]()),
  ]
}

/** Check 4 for a commit (full hash): `{ findings, found }`. */
export const secondReaderCheck = ({ cwd, commit }) => {
  const text = noteOf(cwd, commit)
  const findings = noteFindings(cwd, commit, text)
  const verdict = findings.length === 0 ? JSON.parse(text).verdict : "none"
  return { findings, found: [`second reader: ${verdict} on ${commit}`] }
}
