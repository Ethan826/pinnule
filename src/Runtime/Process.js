// The running package's own directory, and the process's output streams.
// The compiled module sits at output/Runtime.Process/foreign.js, two levels
// below the package root, whatever the working directory.

import { readFileSync } from "node:fs"
import { fileURLToPath } from "node:url"

// Standard input's whole text in UTF-8, read from file descriptor 0.
export const readStdinImpl = () => readFileSync(0, "utf8")

export const packageRoot = () =>
  fileURLToPath(new URL("../..", import.meta.url))

export const writeStdout = (text) => () => {
  process.stdout.write(text)
}

export const writeStderr = (text) => () => {
  process.stderr.write(text)
}
