// Runs the real command as a user would, with standard input: `node
// bin/pinnule.mjs` in a fresh temporary directory holding the given
// files, the input piped to it.

import { spawnSync } from "node:child_process"
import { mkdtempSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join, resolve } from "node:path"

export const runPinnuleWithInputImpl = (files) => (input) => (args) => () => {
  const directory = mkdtempSync(join(tmpdir(), "pinnule-conllu-"))
  try {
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
  } finally {
    rmSync(directory, { recursive: true, force: true })
  }
}
