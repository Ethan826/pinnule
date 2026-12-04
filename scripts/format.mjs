// `npm run format` (P2-T04f ruling 1): formats in place, with the
// project's .tidyrc.json, every PureScript source the check's
// `purs-tidy check` step checks, so that step passes afterwards. It runs
// purs-tidy itself, so the npm script stays a plain `node` step
// (scripts/tier-scripts.mjs) that a sandbox refusing globs can run.
// scripts/format.test.mjs requires these roots to be the check's.
//
// Blind spot: purs-tidy finds .tidyrc.json by itself, the nearest one
// above each file; a nested .tidyrc.json would override the project's.
//
//   node scripts/format.mjs

import { spawnSync } from "node:child_process"

/** The directories the check formats, in the check's order. */
export const formattedRoots = ["src", "test", "negative", "tools/style/src"]

if (import.meta.main) {
  const result = spawnSync("purs-tidy", ["format-in-place", ...formattedRoots],
    { stdio: "inherit" })
  if (result.error) console.error(result.error.message)
  process.exit(result.status ?? 1)
}
