// Strict build. Spago 1.0.4 reports a warning promoted by `strict` only on
// the build that compiles the module, so a second build over cached output
// passes a warning the first one failed on (found in Waxwing, its BACKLOG
// F004). This removes the output of every project module, and of any
// project-prefixed module whose source is gone, before building, so every
// build recompiles them. Dependency output stays cached.
//
// Spago has no cache override on macOS, and an agent's sandbox may not
// write the home directory, so spago runs with its home under .build/
// (scripts/spago-home.mjs).
//
//   node scripts/build.mjs [root]   (default: the current directory)

import { spawnSync } from "node:child_process"
import { existsSync, mkdirSync, readdirSync, rmSync } from "node:fs"
import { join, resolve } from "node:path"
import { fileURLToPath } from "node:url"
import { allowedEdges } from "./imports.mjs"

const projectPrefixes = [...Object.keys(allowedEdges), "Test"]
const homeShim = fileURLToPath(new URL("spago-home.mjs", import.meta.url))

const isProjectModule = (name) =>
  projectPrefixes.includes(name.split(".")[0])

/** Output directories to remove before a build. */
export const outputsToRemove = (existing) => existing.filter(isProjectModule)

/** Remove project output under a root's output directory. */
export const pruneOutput = (root) => {
  const outputRoot = join(root, "output")
  if (!existsSync(outputRoot)) return
  for (const name of outputsToRemove(readdirSync(outputRoot))) {
    rmSync(join(outputRoot, name), { recursive: true, force: true })
  }
}

/** Prune, then run the strict build in a root; returns its exit status. */
export const build = (root) => {
  pruneOutput(root)
  mkdirSync(join(root, ".build/home"), { recursive: true })
  const options = process.env.NODE_OPTIONS ?? ""
  const result = spawnSync("spago", ["build"], {
    cwd: root,
    stdio: "inherit",
    env: { ...process.env,
      NODE_OPTIONS: `${options} --import=${homeShim}` },
  })
  if (result.error) console.error(result.error.message)
  return result.status ?? 1
}

if (import.meta.main) {
  process.exit(build(resolve(process.argv[2] ?? ".")))
}
