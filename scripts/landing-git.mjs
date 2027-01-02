// Git for the landing checks (CI-2; scripts/landing-checks.mjs). Every
// function runs git in the repository at `cwd` and reads only git's
// objects and refs, never the checkout's files. A command that fails, or
// an answer that cannot be read whole, gives `undefined`, which each check
// turns into a refusal by name: nothing read never counts as nothing found.
//
// Blind spot: git itself is trusted, with the configuration of the
// repository it runs in.

import { spawnSync } from "node:child_process"

const newline = 10

/** Runs git; returns its status and its output as buffers. */
export const git = (cwd, args, input) => {
  const result = spawnSync("git", args, {
    cwd,
    input,
    encoding: "buffer",
    maxBuffer: 1 << 30,
  })
  return { status: result.status ?? 1, stdout: result.stdout,
    stderr: result.stderr }
}

/** Git's output as text without its final newline, or `undefined` when it
 * failed. */
export const gitText = (cwd, args, input) => {
  const result = git(cwd, args, input)
  return result.status === 0
    ? result.stdout.toString("utf8").replace(/\n$/, "")
    : undefined
}

/** Whether a git command succeeded. */
export const gitSucceeds = (cwd, args, input) =>
  git(cwd, args, input).status === 0

/** Whether an object name is git's name for nothing: a deletion. */
export const isZeroHash = (name) => /^0+$/.test(name)

/** The full hash of the commit a name gives, or `undefined`. */
export const commitOf = (cwd, name) =>
  gitText(cwd, ["rev-parse", "--verify", "--quiet", "--end-of-options",
    `${name}^{commit}`])

/** The full hash a ref holds, or `undefined`. */
export const refOf = (cwd, ref) =>
  gitText(cwd, ["rev-parse", "--verify", "--quiet", "--end-of-options",
    ref])

/** Whether `ancestor` is `descendant` or one of its ancestors. */
export const isAncestor = (cwd, ancestor, descendant) =>
  gitSucceeds(cwd, ["merge-base", "--is-ancestor", ancestor, descendant])

/** Whether the clone is shallow. */
export const isShallow = (cwd) =>
  gitText(cwd, ["rev-parse", "--is-shallow-repository"]) !== "false"

/** A remote's fetch and push URLs, each `undefined` when there is none. */
export const remoteUrls = (cwd, remote) => ({
  fetch: gitText(cwd, ["remote", "get-url", remote]),
  push: gitText(cwd, ["remote", "get-url", "--push", remote]),
})

/** Fetches origin's main into refs/remotes/origin/main now, and gives the
 * hash fetched, or `undefined` when the fetch failed. Without a `+`, a
 * main that is not a fast-forward of the last one fetched fails too. */
export const fetchMain = (cwd) =>
  gitSucceeds(cwd, ["fetch", "--quiet", "--no-tags", "origin",
    "refs/heads/main:refs/remotes/origin/main"])
    ? refOf(cwd, "refs/remotes/origin/main")
    : undefined

/** The commits reachable from `commit` and not from `base` (from all of
 * history when there is no base), newest first, each with its parents. */
export const commitsBeyond = (cwd, commit, base) => {
  const text = gitText(cwd, ["rev-list", "--parents", commit,
    ...(base === undefined ? [] : ["--not", base])])
  if (text === undefined) return undefined
  return text.split("\n").filter((line) => line !== "").map((line) => {
    const [hash, ...parents] = line.split(" ")
    return { hash, parents }
  })
}

const nulFields = (text) => text.split("\0").filter((field) => field !== "")

/** Every entry of a commit's tree: `{ mode, type, oid, path }`. */
export const treeEntries = (cwd, commit) => {
  const text = gitText(cwd, ["ls-tree", "-r", "-z", "--full-tree", commit])
  if (text === undefined) return undefined
  return nulFields(text).map((field) => {
    const tab = field.indexOf("\t")
    const [mode, type, oid] = field.slice(0, tab).split(" ")
    return { mode, type, oid, path: field.slice(tab + 1) }
  })
}

const addedOrChanged = new Set(["A", "M", "T"])

/** The entries a commit adds or changes against its parent (against
 * nothing for a root commit): `{ mode, type, oid, path }`. */
export const changedEntries = (cwd, commit) => {
  const text = gitText(cwd, ["diff-tree", "-r", "-z", "--root",
    "--no-renames", "--no-commit-id", commit])
  if (text === undefined) return undefined
  // Each entry is a header, `:<old mode> <new mode> <old> <new> <status>`,
  // then its path; with --no-renames no entry has two paths.
  const fields = nulFields(text)
  const headers = fields.filter((_, index) => index % 2 === 0)
  return headers.flatMap((header, index) => {
    const [, mode, , oid, status] = header.slice(1).split(" ")
    return addedOrChanged.has(status)
      ? [{ mode, type: mode === "160000" ? "commit" : "blob", oid,
        path: fields[2 * index + 1] }]
      : []
  })
}

/** The message of a commit, or of an annotated tag, or `undefined`. */
export const messageOf = (cwd, type, hash) => {
  const text = gitText(cwd, ["cat-file", type, hash])
  if (text === undefined) return undefined
  const start = text.indexOf("\n\n")
  return start === -1 ? "" : text.slice(start + 2)
}

/** An object's type, or `undefined`. */
export const typeOf = (cwd, name) =>
  gitText(cwd, ["cat-file", "-t", "--end-of-options", name])

const parsedBatch = (output, oids) => {
  const objects = new Map()
  let at = 0
  for (const oid of oids) {
    const end = output.indexOf(newline, at)
    if (end === -1) return objects
    const header = output.subarray(at, end).toString("utf8").split(" ")
    at = end + 1
    if (header.length === 2 && header[1] === "missing") continue
    // Anything else unforeseen leaves the rest unread, and so refused.
    if (header.length !== 3 || header[0] !== oid) return objects
    const size = Number(header[2])
    if (!Number.isSafeInteger(size) || at + size >= output.length ||
      output[at + size] !== newline) {
      return objects
    }
    if (header[1] === "blob") {
      objects.set(oid, output.subarray(at, at + size))
    }
    at += size + 1
  }
  return objects
}

/** Each blob that can be read whole, by its object name. A name missing
 * from the map could not be read. */
export const readBlobs = (cwd, oids) => {
  const unique = [...new Set(oids)]
  if (unique.length === 0) return new Map()
  const result = git(cwd, ["cat-file", "--batch"],
    unique.map((oid) => `${oid}\n`).join(""))
  return result.status === 0 ? parsedBatch(result.stdout, unique) : new Map()
}

/** The checkout that holds a branch, as its path, or `undefined`. */
export const checkoutHolding = (cwd, ref) => {
  const text = gitText(cwd, ["worktree", "list", "--porcelain"])
  if (text === undefined) return undefined
  const holder = text.split("\n\n").map((block) => block.split("\n"))
    .find((lines) => lines.includes(`branch ${ref}`))
  return holder?.find((line) => line.startsWith("worktree "))
    ?.slice("worktree ".length)
}
