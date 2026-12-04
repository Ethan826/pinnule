// Test helper for the scripts that write files (P2-T04f ruling 3): a
// scratch copy of the project to run an npm script in, and a snapshot of
// every file under a root, by its path from the root, with its bytes and
// its write times, so a test can name each file a script changed, added,
// removed, or rewrote with the same bytes (round 1, F4). Tested by
// scripts/scratch.test.mjs.
//
// The copy holds every file git would commit (tracked, or untracked and
// not ignored), so a script's every step runs against the whole tree; a
// built copy also holds the build's output and spago's home and packages,
// copied, not linked, as scripts/fixture-workspace.mjs does, so it builds
// offline and shares nothing with the checkout.
//
// Blind spot: a write that restores a file's times as well as its bytes,
// and a write outside the copy, through an absolute path.

import { execFileSync } from "node:child_process"
import { cpSync, existsSync, lstatSync, mkdirSync, mkdtempSync,
  readdirSync, readFileSync, readlinkSync, statSync, symlinkSync }
  from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join } from "node:path"

/** What a build reads from an earlier build: its output, spago's home and
 * the package sources. */
const buildProducts = ["output", ".build/home", ".spago"]

/** The directories a build writes, which a snapshot of a built copy
 * leaves out. */
export const buildDirectories = ["output", ".build", ".spago"]

/** Every path git would commit here that is present. */
const projectFiles = () => execFileSync("git",
  ["ls-files", "-z", "--cached", "--others", "--exclude-standard"],
  { encoding: "utf8" }).split("\0")
  .filter((path) => path !== "" && existsSync(path))

/** Copies a file, or a link as the same link. */
const copyInto = (root) => (path) => {
  const target = join(root, path)
  mkdirSync(dirname(target), { recursive: true })
  if (lstatSync(path).isSymbolicLink()) {
    symlinkSync(readlinkSync(path), target)
  } else {
    cpSync(path, target)
  }
}

/** A scratch copy of the project, with the build's products if `built`. */
export const projectCopy = ({ built = false } = {}) => {
  const root = mkdtempSync(join(tmpdir(), "pinnule-scratch-"))
  projectFiles().forEach(copyInto(root))
  for (const path of built ? buildProducts : []) {
    if (!existsSync(path)) {
      throw new Error(`${path} is missing; build the project once first`)
    }
    cpSync(path, join(root, path), { recursive: true })
  }
  return root
}

/** A file's bytes and the times of its last write and status change. */
const recordOf = (path) => {
  const { mtimeNs, ctimeNs } = statSync(path, { bigint: true })
  return { bytes: readFileSync(path), written: `${mtimeNs} ${ctimeNs}` }
}

/** The files under a directory at any depth, by path from it. */
const filesUnder = (directory) =>
  readdirSync(directory, { recursive: true, withFileTypes: true })
    .filter((entry) => entry.isFile())
    .map((entry) => join(entry.parentPath, entry.name))

/** Every file under root, at any depth, but in the top-level entries
 * `skipped`: its path from root, its bytes and write times. */
export const snapshot = (root, skipped = []) => new Map(
  readdirSync(root, { withFileTypes: true })
    .filter((entry) => !skipped.includes(entry.name))
    .flatMap((entry) => entry.isDirectory()
      ? filesUnder(join(root, entry.name))
      : entry.isFile() ? [join(root, entry.name)] : [])
    .map((path) => [path.slice(root.length + 1), recordOf(path)]))

const sameBytes = (left, right) => left.bytes.equals(right.bytes)

const sameRecord = (left, right) =>
  sameBytes(left, right) && left.written === right.written

/** The paths, sorted, that only one snapshot has, or whose records are
 * not the same. */
const differingBy = (same) => (before, after) =>
  [...new Set([...before.keys(), ...after.keys()])]
    .filter((path) => !before.has(path) || !after.has(path) ||
      !same(before.get(path), after.get(path)))
    .sort()

/** The paths, sorted, that only one snapshot has, or whose bytes or write
 * times differ: every file written, added or removed. */
export const changedPaths = differingBy(sameRecord)

/** The paths, sorted, that only one snapshot has, or whose bytes differ:
 * every file whose content changed. */
export const changedContent = differingBy(sameBytes)
