// The environment every spago call runs in. Spago 1.0.4 has no cache
// override on macOS, and an agent's sandbox may not write the home
// directory, so spago runs with scripts/spago-home.mjs preloaded, which
// points its home at .build/home under the working directory. Every
// script that runs spago takes its environment from here; a call without
// it writes the user's home and fails in the sandbox (seen 2026-11-30 in
// the imports gate).

import { mkdirSync } from "node:fs"
import { join } from "node:path"
import { fileURLToPath } from "node:url"

const homeShim = fileURLToPath(new URL("spago-home.mjs", import.meta.url))

/** Make root's .build/home and return the environment for spago there. */
export const spagoEnvironment = (root) => {
  mkdirSync(join(root, ".build/home"), { recursive: true })
  const options = process.env.NODE_OPTIONS ?? ""
  return { ...process.env, NODE_OPTIONS: `${options} --import=${homeShim}` }
}
