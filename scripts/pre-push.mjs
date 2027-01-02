// The pre-push hook's checks (CI-2), run by .githooks/pre-push with the
// remote's name and URL as arguments and, on its input, one line for each
// ref being pushed: `<local ref> <local hash> <remote ref> <remote hash>`
// (git's `githooks` manual, "pre-push"). It reads every line.
//
// - refs/heads/main: the four checks of scripts/landing-checks.mjs on the
//   commit being pushed, whatever local main is, with the remote's old
//   hash, which must be the one fetched, and the URL git pushes to, which
//   must be origin's one push URL. It refuses a deletion of main and a
//   main pushed to any remote but origin.
// - refs/notes/second-reader, as the local or the remote ref, by name or
//   by a mirror push: refused. The note stays on this machine.
// - Any other branch or a tag: check 2 alone, on every commit beyond
//   origin/main, the tip's files and an annotated tag's message, even with
//   no commit beyond origin/main (owner, 2027-01-01). Deleting one passes.
// - Any other ref: refused, since nothing else is pushed here.
//
// Blind spots: `git push --no-verify` skips the hook, and a clone without
// `core.hooksPath` has none; and those of scripts/landing-checks.mjs.

import { readFileSync } from "node:fs"
import { checkBranch, checkMain } from "./landing-checks.mjs"
import { isZeroHash } from "./landing-git.mjs"
import { notesRef } from "./second-reader-note.mjs"

const mainRef = "refs/heads/main"

/** The hook's input as updates: `{ localRef, local, remoteRef, remote }`,
 * or a finding for a line it cannot read. */
export const updatesOf = (text) =>
  text.split("\n").filter((line) => line !== "").map((line) => {
    const fields = line.split(" ")
    if (fields.length !== 4) {
      return { finding: `git gave the hook a line it cannot read: ` +
        JSON.stringify(line) }
    }
    const [localRef, local, remoteRef, remote] = fields
    return { localRef, local, remoteRef, remote }
  })

const isPublished = (ref) =>
  ref.startsWith("refs/heads/") || ref.startsWith("refs/tags/")

const mainResult = async ({ cwd, environment, remoteName, remoteUrl,
  update }) => {
  if (remoteName !== "origin") {
    return { findings: [`main is pushed only to origin, not ${remoteName}`],
      found: [] }
  }
  if (isZeroHash(update.local)) {
    return { findings: ["the hook refuses to delete main"], found: [] }
  }
  return checkMain({ cwd, environment, commit: update.local,
    given: update.remote, destination: remoteUrl ?? "" })
}

const updateResult = async (context, update) => {
  if (update.finding !== undefined) {
    return { findings: [update.finding], found: [] }
  }
  if (update.localRef === notesRef || update.remoteRef === notesRef) {
    return { findings: [`the hook refuses to push ${notesRef}`], found: [] }
  }
  if (update.remoteRef === mainRef) return mainResult({ ...context, update })
  if (!isPublished(update.remoteRef)) {
    return { findings: [`the hook pushes only branches and tags, not ` +
      update.remoteRef], found: [] }
  }
  if (isZeroHash(update.local)) {
    return { findings: [], found: [`deleting ${update.remoteRef}`] }
  }
  return checkBranch({ cwd: context.cwd, name: update.local })
}

/** The hook's checks on its input; returns the exit status. */
export const prePush = async ({ cwd, environment, remoteName, remoteUrl,
  input }) => {
  const updates = updatesOf(input)
  const findings = []
  for (const update of updates) {
    const result = await updateResult(
      { cwd, environment, remoteName, remoteUrl }, update)
    for (const line of result.found) console.log(line)
    findings.push(...result.findings)
  }
  for (const finding of findings) console.error(finding)
  console.log(findings.length === 0
    ? `pre-push: PASS (${updates.length} refs)`
    : `pre-push: FAIL (${findings.length} finding` +
      `${findings.length === 1 ? "" : "s"})`)
  return findings.length === 0 ? 0 : 1
}

if (import.meta.main) {
  process.exit(await prePush({
    cwd: process.cwd(),
    environment: process.env,
    remoteName: process.argv[2],
    remoteUrl: process.argv[3],
    input: readFileSync(0, "utf8"),
  }))
}
