// Test helper: a minimal spago workspace in a temporary directory, for the
// gates' tests that run a real build. It never copies the project's own
// spago.yaml, whose dependencies a tiny fixture would leave unused and
// fail the pedantic check on. It builds offline, as the tarlatan sandbox
// requires: spago.lock comes from scripts/fixtures/workspace (generated
// once online for the configuration below; spago skips a download only for
// a locked package), and spago's home and the package sources are copied
// from the project's .build/home and .spago, which a build of the project
// fills. Copies, not links, so fixtures running at once share nothing.
//
// If the project's package set changes, regenerate the lock: write
// fixtureSpagoYaml into an empty directory and run spago there online.

import { cpSync, existsSync, mkdirSync, mkdtempSync, readFileSync,
  writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join, resolve } from "node:path"

const lockPath = resolve("scripts/fixtures/workspace/spago.lock")
const warmedPaths = [".build/home", ".spago"]

/** The registry package set version a spago.yaml names. */
export const registryOf = (yaml) =>
  /^\s+registry:\s*(\S+)\s*$/m.exec(yaml)?.[1]

/** The fixture's spago.yaml, which its committed lock was generated for. */
export const fixtureSpagoYaml = [
  "package:",
  "  name: fixture",
  "  dependencies: []",
  "  test:",
  "    main: Test.Main",
  "    dependencies:",
  "      - effect",
  "      - prelude",
  "    strict: true",
  "  build:",
  "    pedanticPackages: true",
  "    strict: true",
  "workspace:",
  "  packageSet:",
  "    registry: 81.0.0",
  "",
].join("\n")

const copyWarmed = (root) => {
  for (const path of warmedPaths) {
    if (!existsSync(path)) {
      throw new Error(`${path} is missing; build the project once first`)
    }
    cpSync(path, join(root, path), { recursive: true })
  }
}

/** A fixture workspace holding `files` ({ relative path: text }). */
export const fixtureWorkspace = (files) => {
  const root = mkdtempSync(join(tmpdir(), "pinnule-fixture-"))
  writeFileSync(join(root, "spago.yaml"), fixtureSpagoYaml)
  writeFileSync(join(root, "spago.lock"), readFileSync(lockPath))
  mkdirSync(join(root, ".build"), { recursive: true })
  copyWarmed(root)
  for (const [path, text] of Object.entries(files)) {
    mkdirSync(join(root, dirname(path)), { recursive: true })
    writeFileSync(join(root, path), text)
  }
  return root
}
