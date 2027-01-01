// Strict build. Spago 1.0.4 reports a warning promoted by `strict` only on
// the build that compiles the module, so a second build over cached output
// passes a warning the first one failed on (found in Waxwing, its BACKLOG
// F004). This removes the output of every project module, and of any
// project-prefixed module whose source is gone, before building, so every
// build recompiles them. Dependency output stays cached.
//
// Spago runs with its home under .build/ (scripts/spago.mjs).
//
// Plain `spago test` never applies `strict` to test modules (seen
// 2026-11-30: two warnings, exit 0); spago.yaml sets `test.strict`, and the
// test run goes through this wrapper for the same pruning and home.
//
// A test run names its tier (P2-T04e ruling 1), fast or slow, which
// Test.Main reads from PINNULE_TEST_TIER and runs. `run <tier>` runs the
// tier over the output a strict build has just made, without pruning, so
// that a script can build, check each test module's import alone
// (scripts/module-load.mjs, ruling 6), and only then run Test.Main;
// scripts/tier-scripts.mjs requires a build and that check before it.
// Spago's test command recompiles only what changed, which after the
// build is nothing.
//
// PINNULE_TEST_PART, `1` to `4`, runs one part of the slow tier (CI-1).
// Test.Main refuses any other value, and a part with the fast tier, with
// status 2, but Spago 1.0.4 turns a test process's nonzero exit into its
// own status 1 (CI-1 review, F1). So a test run or a run of a tier refuses
// them here too, with status 2 and Test.Main's words, before Spago starts.
// The part is read from the environment only where this script is run as
// a program, and the test process is given the part `build` was given.
//
//   node scripts/build.mjs [root] [build | test [fast|slow] | run fast|slow]
//   (defaults: the current directory, build)

import { spawnSync } from "node:child_process"
import { existsSync, readdirSync, rmSync } from "node:fs"
import { join, resolve } from "node:path"
import { allowedEdges } from "./imports.mjs"
import { spagoEnvironment } from "./spago.mjs"

const projectPrefixes = [...Object.keys(allowedEdges), "Test"]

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

/** The tiers a test run may name (P2-T04e ruling 1). */
export const tiers = ["fast", "slow"]

/** The environment naming a test run's tier and part, which Test.Main
 * reads; a part not given is taken out of it. */
export const tierEnvironment = (tier, part = undefined) => ({
  ...(tier === undefined ? {} : { PINNULE_TEST_TIER: tier }),
  PINNULE_TEST_PART: part,
})

/** The parts of the slow tier a test run may name (CI-1). */
export const parts = ["1", "2", "3", "4"]

/** Why a tier may not run with the part given, in Test.Main's words. */
export const partRefusalOf = (tier, part) => {
  if (part === undefined) return undefined
  if (tier !== "slow") {
    return "PINNULE_TEST_PART names a part of the slow tier; unset it to " +
      "run the fast tier."
  }
  return parts.includes(part)
    ? undefined
    : "Set PINNULE_TEST_PART to 1, 2, 3 or 4, or unset it to run the " +
      `whole slow tier; it is ${JSON.stringify(part)}.`
}

/** The spago command each of this script's commands runs. */
const spagoCommands = { build: "build", test: "test", run: "test" }

const refusalOf = (command, tier, part) => {
  if (!Object.hasOwn(spagoCommands, command)) {
    return `unknown command ${command}; expected build, test or run`
  }
  if (command === "run" && tier === undefined) return "run needs a tier"
  if (tier === undefined) return undefined
  if (command === "build") return "a tier names a test run, not a build"
  return tiers.includes(tier)
    ? partRefusalOf(tier, part)
    : `unknown tier ${tier}; expected ${tiers.join(" or ")}`
}

/** Prune, unless running a tier over a fresh build, then run a strict
 * spago command in a root; returns its status. A test run's part, if
 * any, is the last argument. */
export const build = (root, command = "build", tier = undefined,
  part = undefined) => {
  const refusal = refusalOf(command, tier, part)
  if (refusal !== undefined) {
    console.error(refusal)
    return 2
  }
  if (command !== "run") pruneOutput(root)
  const result = spawnSync("spago", [spagoCommands[command]], {
    cwd: root,
    stdio: "inherit",
    env: { ...spagoEnvironment(root), ...tierEnvironment(tier, part) },
  })
  if (result.error) console.error(result.error.message)
  return result.status ?? 1
}

if (import.meta.main) {
  process.exit(build(resolve(process.argv[2] ?? "."), process.argv[3],
    process.argv[4], process.env.PINNULE_TEST_PART))
}
