// Check 2 of the landing (CI-2): the denylist, read from git's objects
// and never from the checkout. It reads every file of the tip's tree, the
// files each commit being landed adds or changes, and each commit's
// message (and an annotated tag's, when one is pushed), so text added in
// one commit and removed in the next is still found. The matching, the
// messages (a name and a line, never the text) and the skipping of binary
// files are scripts/denylist.mjs's own.
//
// It refuses a missing or empty list, an object it cannot read whole, an
// entry that is not a file (a submodule), and a reading of no file or no
// message.
//
// Blind spots: binary files are not searched, as in scripts/denylist.mjs;
// a string split across lines or spelled differently is not found; the
// commits' authors and other headers are not read.

import { findingsIn, listPath, readEntries, textOf } from "./denylist.mjs"
import { changedEntries, messageOf, readBlobs, treeEntries }
  from "./landing-git.mjs"

const named = (commit, entries) =>
  entries.map((entry) => ({ ...entry, name: `${commit}:${entry.path}` }))

/** The files to read, each once by name, and findings for the trees and
 * diffs that could not be read. */
const filesToRead = (cwd, tip, commits) => {
  const tree = treeEntries(cwd, tip)
  const changes = commits.map((commit) =>
    ({ commit, entries: changedEntries(cwd, commit) }))
  const findings = [
    ...(tree === undefined ? [`the tree of ${tip} could not be read`] : []),
    ...changes.filter(({ entries }) => entries === undefined)
      .map(({ commit }) => `the changes of ${commit} could not be read`),
  ]
  const all = [...named(tip, tree ?? []), ...changes.flatMap(
    ({ commit, entries }) => named(commit, entries ?? []))]
  const byName = new Map(all.map((file) => [file.name, file]))
  return { files: [...byName.values()], findings }
}

const fileFindings = (cwd, files, entries) => {
  const blobs = readBlobs(cwd,
    files.filter((file) => file.type === "blob").map((file) => file.oid))
  return files.flatMap((file) => {
    if (file.type !== "blob") {
      return [`${file.name} is a ${file.type}, not a file the denylist reads`]
    }
    const buffer = blobs.get(file.oid)
    return buffer === undefined
      ? [`${file.name} could not be read`]
      : findingsIn(file.name, textOf(buffer), entries)
        .map((finding) => `denylisted text at ${finding}`)
  })
}

const messageFindings = (cwd, messages, entries) =>
  messages.flatMap(({ type, hash }) => {
    const name = `the message of ${hash}`
    const text = messageOf(cwd, type, hash)
    return text === undefined
      ? [`${name} could not be read`]
      : findingsIn(name, text, entries)
        .map((finding) => `denylisted text at ${finding}`)
  })

const countFindings = (files, messages) => [
  ...(files === 0 ? ["the denylist read no file"] : []),
  ...(messages === 0 ? ["the denylist read no message"] : []),
]

/** Check 2 for a tip and the commits being landed (full hashes), with the
 * annotated tags pushed: `{ findings, found }`. */
export const denylistCheck = ({ cwd, tip, commits, tags = [] }) => {
  const entries = readEntries()
  if (entries.length === 0) {
    return { findings: [`the denylist has no entries at ${listPath}`],
      found: [] }
  }
  const { files, findings } = filesToRead(cwd, tip, commits)
  const messages = [
    ...commits.map((hash) => ({ type: "commit", hash })),
    ...tags.map((hash) => ({ type: "tag", hash })),
  ]
  return {
    findings: [
      ...findings,
      ...fileFindings(cwd, files, entries),
      ...messageFindings(cwd, messages, entries),
      ...countFindings(files.length, messages.length),
    ],
    found: [`denylist: read ${files.length} files and ` +
      `${messages.length} messages against ${entries.length} entries`],
  }
}
