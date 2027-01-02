// Records the second reader's verdict on a commit (CI-2), as a git note
// under refs/notes/second-reader that check 4 of the landing reads again
// (scripts/second-reader-note.mjs gives the note's form and the check).
//
//   node scripts/second-reader.mjs record COMMIT REPORT
//     [--recorded-in FILE --lesson WORDS]  LESSON ONLY: the absolute path
//                                          of the file holding the lesson,
//                                          and its words
//     [--owner-approved WORDS --date DAY]  FAILURE STANDS
//
// It reads the reader's saved report, whose last two lines are
// `Commit: <full hash>` and `Verdict: <one of the three>`, and refuses a
// report on another commit, an option the verdict does not take and one
// it needs that is missing. The note it would write must pass the
// landing's own check before it is written; an earlier note on the commit
// is replaced.
//
// Blind spots: the coordinator writes the note, so it shows that a report
// gave that verdict, not that the reader was given everything. The hook
// refuses to push the note, which stays on this machine.

import { readFileSync } from "node:fs"
import { resolve } from "node:path"
import { parseArgs } from "node:util"
import { commitOf, git } from "./landing-git.mjs"
import {
  notesRef,
  noteFindings,
  readReport,
  sha256Of,
  verdictNeeds,
} from "./second-reader-note.mjs"

const usage = "usage: node scripts/second-reader.mjs record COMMIT REPORT " +
  "[--recorded-in FILE --lesson WORDS] " +
  "[--owner-approved WORDS --date YYYY-MM-DD]"

/** Each option, by the note's field it gives. */
const optionOf = {
  recordedIn: "recorded-in",
  lesson: "lesson",
  ownerApproved: "owner-approved",
  date: "date",
}

const readIfThere = (path) => {
  try {
    return readFileSync(path)
  } catch {
    return undefined
  }
}

const optionFindings = (verdict, values) => {
  const needs = verdictNeeds[verdict]
  return Object.entries(optionOf).flatMap(([field, option]) => {
    const given = values[option] !== undefined
    if (needs.includes(field) && !given) {
      return [`${verdict} needs --${option}`]
    }
    return !needs.includes(field) && given
      ? [`${verdict} takes no --${option}`]
      : []
  })
}

/** The note for a report, or `{ findings }`. */
const noteFor = (commit, path, values) => {
  const buffer = readIfThere(path)
  if (buffer === undefined) return { findings: [`cannot read ${path}`] }
  const report = readReport(buffer.toString("utf8"))
  if (report.findings.length > 0) return { findings: report.findings }
  if (report.commit !== commit) {
    return { findings: [`the report is on ${report.commit}, not ${commit}`] }
  }
  const options = optionFindings(report.verdict, values)
  if (options.length > 0) return { findings: options }
  const needed = Object.fromEntries(verdictNeeds[report.verdict]
    .map((field) => [field, values[optionOf[field]]]))
  return { note: { commit, verdict: report.verdict, report: path,
    sha256: sha256Of(buffer), ...needed } }
}

/** The arguments after `record`: `{ values, positionals }`, or
 * `undefined` when they are not a commit, a report and known options. */
const parsed = (args) => {
  try {
    const result = parseArgs({
      args,
      allowPositionals: true,
      options: Object.fromEntries(Object.values(optionOf)
        .map((option) => [option, { type: "string" }])),
    })
    return result.positionals.length === 2 ? result : undefined
  } catch {
    return undefined
  }
}

/** Records a verdict; returns the exit status. */
export const record = (cwd, args) => {
  const { values, positionals } = parsed(args)
  const [name, reportPath] = positionals
  const commit = commitOf(cwd, name)
  if (commit === undefined) return refuse([`${name} names no commit`])
  const path = resolve(cwd, reportPath)
  const { note, findings } = noteFor(commit, path, values)
  if (findings !== undefined) return refuse(findings)
  const text = JSON.stringify(note)
  const check = noteFindings(cwd, commit, text)
  if (check.length > 0) return refuse(check)
  const written = git(cwd, ["notes", `--ref=${notesRef}`, "add", "-f",
    "-F", "-", commit], `${text}\n`)
  if (written.status !== 0) return refuse([`git could not write the note`])
  console.log(`second reader: recorded ${note.verdict} on ${commit} ` +
    `from ${path}`)
  return 0
}

const refuse = (findings) => {
  for (const finding of findings) console.error(finding)
  console.log(`second reader: FAIL (${findings.length} finding` +
    `${findings.length === 1 ? "" : "s"})`)
  return 1
}

if (import.meta.main) {
  const [command, ...args] = process.argv.slice(2)
  if (command !== "record" || parsed(args) === undefined) {
    console.error(usage)
    process.exit(2)
  }
  process.exit(record(process.cwd(), args))
}
