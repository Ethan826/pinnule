// The running package's own directory, and the process's output streams.
// The compiled module sits at output/Runtime.Process/foreign.js, two levels
// below the package root, whatever the working directory.

import { fileURLToPath } from "node:url"

export const packageRoot = () =>
  fileURLToPath(new URL("../..", import.meta.url))

export const writeStdout = (text) => () => {
  process.stdout.write(text)
}

export const writeStderr = (text) => () => {
  process.stderr.write(text)
}
