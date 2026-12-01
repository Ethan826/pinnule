// Runs the real command once, as a user would: `node bin/pinnule.mjs` in a
// fresh temporary directory, so the fonts root must be found from the
// package and not from the working directory.

import { spawnSync } from "node:child_process"
import { mkdtempSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join, resolve } from "node:path"

export const runPinnuleImpl = (fileName) => (contents) => (args) => () => {
  const directory = mkdtempSync(join(tmpdir(), "pinnule-cli-"))
  try {
    writeFileSync(join(directory, fileName), contents)
    const result = spawnSync(
      process.execPath,
      [resolve("bin/pinnule.mjs"), ...args],
      { cwd: directory, encoding: "utf8" },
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
