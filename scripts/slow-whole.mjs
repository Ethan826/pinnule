// Slow-whole gate (CI-1). The slow tier runs in four parts, the CI jobs
// slow-1 to slow-4, each choosing its tests from the list
// test/fixtures/slow-tests.txt (Test.SlowParts) and writing the names of
// the tests that ran and passed to .build/tests/slow-<part>.txt, which the
// job uploads as the artifact named for the job. The job slow-whole runs
// after them whatever their outcome, downloads each artifact into a
// directory of its own, named for the artifact (parts/slow-1/slow-1.txt
// and so on), and passes this script the outcomes, GitHub's
// `toJSON(needs)`, in the environment variable PINNULE_NEEDS, and the
// directory holding the four. It requires:
//
// - the list to have no fault: each line a part from 1 to 4, a tab and a
//   name, with a final newline, no name twice and no part empty;
// - exactly the four parts among the jobs it needs, each `success`, so a
//   part that failed, was skipped or was canceled fails it;
// - the directory to hold the four jobs' directories and nothing else, and
//   each job's directory to hold its own part's file and nothing else. Part
//   N's file is read only from the directory of the job slow-N, so a job
//   that ran another part and uploaded that part's file fails by name, and
//   the file of the merged layout, beside the jobs' directories, is refused;
// - each part's file to be there, not empty, one name a line with a final
//   newline and no name twice, and to hold exactly the names the list
//   gives that part: a name missing, one the list does not hold and one
//   the list gives another part are each a finding. So a job that ran
//   another part and named the file for its own fails too.
//
// With Test.SlowParts, which refuses a part whose list and spec differ,
// this shows from what ran that no slow test was lost.
//
// Blind spots: that an artifact came from the job it is named for, which
// the workflow's `name:` of each upload decides (two jobs that exchanged
// their part, their file and their artifact's name would pass); that the
// files are what the parts wrote; that the list matches the spec, which
// Test.SlowParts checks in each part; and what a test checks once it runs.
//
//   PINNULE_NEEDS='<toJSON(needs)>' node scripts/slow-whole.mjs <directory>

import { existsSync, readdirSync, readFileSync } from "node:fs"
import { join } from "node:path"

/** The four parts, by label. */
export const parts = ["1", "2", "3", "4"]

/** Where the list of slow tests is, from the repository's root. */
export const listPath = "test/fixtures/slow-tests.txt"

/** The environment variable holding the jobs' outcomes. */
export const needsVariable = "PINNULE_NEEDS"

const jobOf = (part) => `slow-${part}`

const fileOf = (part) => `slow-${part}.txt`

/** A text's lines, without the empty text after its final newline. */
const linesOf = (text) => {
  const lines = text.split("\n")
  return lines.at(-1) === "" ? lines.slice(0, -1) : lines
}

/** Each text that occurs more than once, once, in sorted order. */
const duplicates = (texts) =>
  [...new Set(texts.filter((text, index) => texts.indexOf(text) !== index))]
    .sort()

const entryOf = (line) => {
  const fields = line.split("\t")
  return fields.length === 2 && fields[1] !== ""
    ? { part: fields[0], name: fields[1] }
    : undefined
}

const lineFaults = (line, index) => {
  const lineName = `line ${index + 1} of the list`
  const entry = entryOf(line)
  if (entry === undefined) {
    return [`${lineName} is not a part, a tab and a name: ` +
      JSON.stringify(line)]
  }
  return parts.includes(entry.part)
    ? []
    : [`${lineName} gives part ${JSON.stringify(entry.part)}, not 1 to 4`]
}

/** The list's entries and its faults, with the messages Test.SlowParts
 * gives. */
export const readList = (text) => {
  const lines = linesOf(text)
  const entries = lines.map(entryOf).filter((entry) => entry !== undefined)
  const faults = [
    ...(text === "" || text.endsWith("\n")
      ? []
      : ["the list does not end in a newline"]),
    ...lines.flatMap(lineFaults),
    ...duplicates(entries.map((entry) => entry.name))
      .map((name) => `the list gives ${name} more than once`),
    ...parts
      .filter((part) => !entries.some((entry) => entry.part === part))
      .map((part) => `the list gives part ${part} no test`),
  ]
  return { faults, entries }
}

const isObject = (value) =>
  typeof value === "object" && value !== null && !Array.isArray(value)

const parsed = (text) => {
  try {
    return JSON.parse(text)
  } catch {
    return undefined
  }
}

/** Findings about the jobs' outcomes, given as `toJSON(needs)`. */
export const needsFindings = (text) => {
  if (text === undefined) {
    return [`${needsVariable} is not set, so the parts' outcomes are unknown`]
  }
  const needs = parsed(text)
  if (!isObject(needs)) {
    return [`${needsVariable} is not a JSON object of jobs`]
  }
  const jobs = parts.map(jobOf)
  return [
    ...jobs.flatMap((job) => {
      if (!Object.hasOwn(needs, job)) {
        return [`${job} is not among the jobs slow-whole needs`]
      }
      const result = needs[job]?.result
      return result === "success"
        ? []
        : [`${job} ended as ${result}, not success`]
    }),
    ...Object.keys(needs).filter((job) => !jobs.includes(job))
      .map((job) => `slow-whole needs ${job}, which is not a part`),
  ]
}

const formFindings = (part, text) => {
  if (text === undefined) return [`${jobOf(part)} wrote no ${fileOf(part)}`]
  if (text === "") return [`${fileOf(part)} is empty`]
  if (!text.endsWith("\n")) {
    return [`${fileOf(part)} does not end in a newline`]
  }
  return linesOf(text).flatMap((line, index) =>
    line === "" || /[\t\r]/.test(line)
      ? [`line ${index + 1} of ${fileOf(part)} is not a test's name: ` +
        JSON.stringify(line)]
      : [])
}

/** Findings about one part's file against the list's entries. */
export const fileFindings = (part, text, entries) => {
  const form = formFindings(part, text)
  if (form.length > 0) return form
  const names = linesOf(text)
  const expected = entries.filter((entry) => entry.part === part)
    .map((entry) => entry.name)
  const listed = new Map(entries.map((entry) => [entry.name, entry.part]))
  const job = jobOf(part)
  return [
    ...duplicates(names)
      .map((name) => `${fileOf(part)} names ${name} more than once`),
    ...expected.filter((name) => !names.includes(name))
      .map((name) => `${job} did not run ${name}`),
    ...[...new Set(names)].filter((name) => !expected.includes(name))
      .map((name) => listed.has(name)
        ? `${job} ran ${name}, which the list gives part ${listed.get(name)}`
        : `${job} ran ${name}, which the list does not hold`),
  ]
}

/** Findings about one job's directory, given as a tree (see
 * wholeFindings), followed by those about the part's file in it. */
const partFindings = (part, directory, entries) => {
  const job = jobOf(part)
  if (!isObject(directory)) {
    return [`there is no directory ${job}, so ${job} uploaded nothing`]
  }
  const file = directory[fileOf(part)]
  return [
    ...Object.keys(directory).sort()
      .filter((name) => name !== fileOf(part))
      .map((name) => `${job}'s directory holds ${name}, ` +
        `which is not ${fileOf(part)}`),
    ...fileFindings(part, typeof file === "string" ? file : undefined,
      entries),
  ]
}

/** Findings about what the parts' directory holds beside the four jobs'
 * directories. */
const strayFindings = (tree) => {
  const jobs = parts.map(jobOf)
  return Object.keys(tree).sort()
    .filter((name) => !(jobs.includes(name) && isObject(tree[name])))
    .map((name) =>
      `the parts' directory holds ${name}, which is no job's directory`)
}

/** Every finding for the jobs' outcomes, the list's text and the parts'
 * directory, given as a tree: an object from each name in a directory to
 * the file's text, or to an object of the same kind for a directory. */
export const wholeFindings = ({ needs, list, tree }) => {
  const { faults, entries } = readList(list)
  if (faults.length > 0) return [...faults, ...needsFindings(needs)]
  return [
    ...needsFindings(needs),
    ...strayFindings(tree),
    ...parts.flatMap((part) =>
      partFindings(part, tree[jobOf(part)], entries)),
  ]
}

const readIfThere = (path) =>
  existsSync(path) ? readFileSync(path, "utf8") : undefined

/** A directory on disk as a tree (see wholeFindings). */
const readTree = (directory) =>
  Object.fromEntries(readdirSync(directory, { withFileTypes: true })
    .map((entry) => {
      const path = join(directory, entry.name)
      return [entry.name, entry.isDirectory()
        ? readTree(path)
        : readFileSync(path, "utf8")]
    }))

/** Checks the parts' directory; returns the exit status. */
export const main = (directory, environment = process.env) => {
  const list = readIfThere(listPath) ?? ""
  const tree = existsSync(directory) ? readTree(directory) : {}
  const findings = existsSync(listPath)
    ? wholeFindings({ needs: environment[needsVariable], list, tree })
    : [`there is no list of slow tests at ${listPath}`]
  for (const finding of findings) console.error(finding)
  const tests = readList(list).entries.length
  console.log(findings.length === 0
    ? `slow-whole: PASS (${tests} tests in ${parts.length} parts)`
    : `slow-whole: FAIL (${findings.length} finding` +
      `${findings.length === 1 ? "" : "s"})`)
  return findings.length === 0 ? 0 : 1
}

if (import.meta.main) {
  if (process.argv.length !== 3) {
    console.error("usage: node scripts/slow-whole.mjs <directory>")
    process.exit(2)
  }
  process.exit(main(process.argv[2]))
}
