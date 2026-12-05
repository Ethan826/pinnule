// Runs the real command as a user would, with standard input: `node
// bin/pinnule.mjs` in a fresh temporary directory holding the given
// files, the input piped to it. The second form also returns each file
// the command wrote in the named directory, by name, sorted.

import { spawnSync } from "node:child_process"
import {
  existsSync,
  mkdtempSync,
  readdirSync,
  readFileSync,
  rmSync,
  writeFileSync,
} from "node:fs"
import { tmpdir } from "node:os"
import { join, resolve } from "node:path"

const runIn = (directory, files, input, args) => {
  for (const file of files) {
    writeFileSync(join(directory, file.name), file.contents)
  }
  const result = spawnSync(
    process.execPath,
    [resolve("bin/pinnule.mjs"), ...args],
    { cwd: directory, encoding: "utf8", input },
  )
  return {
    stdout: result.stdout ?? "",
    stderr: result.stderr ?? "",
    exit: result.status ?? -1,
  }
}

const writtenIn = (directory) =>
  existsSync(directory)
    ? readdirSync(directory)
        .sort()
        .map((name) => ({
          name,
          contents: readFileSync(join(directory, name), "utf8"),
        }))
    : []

export const runPinnuleWithInputImpl = (files) => (input) => (args) => () => {
  const directory = mkdtempSync(join(tmpdir(), "pinnule-conllu-"))
  try {
    return runIn(directory, files, input, args)
  } finally {
    rmSync(directory, { recursive: true, force: true })
  }
}

export const runPinnuleWritingImpl =
  (files) => (args) => (outputDirectory) => () => {
    const directory = mkdtempSync(join(tmpdir(), "pinnule-conllu-"))
    try {
      const outcome = runIn(directory, files, "", args)
      return { outcome, written: writtenIn(join(directory, outputDirectory)) }
    } finally {
      rmSync(directory, { recursive: true, force: true })
    }
  }
