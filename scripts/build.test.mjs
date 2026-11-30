// Tests for scripts/build.mjs. Plain `spago build` with `strict` fails on
// a warning only the first time; the second build reuses the output and
// passes (seen 2026-11-30 in an isolated copy: exit 1, then exit 0). The
// wrapper must fail every time. Plain `spago test` never applies `strict`
// to test modules (seen 2026-11-30: two warnings, exit 0), so the test run
// goes through the same wrapper with the test strict flag.
//
// Each case runs in a fixture workspace (scripts/fixture-workspace.mjs)
// that builds offline, asserts the warning it planted is the reason for
// the failure, and passes once that warning is removed: a build that
// fails for another reason (no network, an unused dependency) proves
// nothing, and both happened (2026-11-30).

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { readFileSync, rmSync } from "node:fs"
import { describe, it } from "node:test"
import { outputsToRemove } from "./build.mjs"
import { fixtureSpagoYaml, fixtureWorkspace, registryOf }
  from "./fixture-workspace.mjs"

const warningModule = "module Domain.Warn where\n\nanswer = 1\n"
const cleanModule = "module Domain.Warn where\n\nanswer ∷ Int\nanswer = 1\n"

const warningTestModule = [
  "module Test.Main (main) where", "", "import Prelude", "",
  "import Effect (Effect)", "",
  "main ∷ Effect Unit", "main = pure unit", "",
  "unused ∷ Int → Int", "unused x = 1", "",
].join("\n")

const cleanTestModule = warningTestModule.replace(
  "unused ∷ Int → Int\nunused x = 1\n", "")

const run = (root, command) => {
  const result = spawnSync("node", ["scripts/build.mjs", root, command],
    { encoding: "utf8" })
  return { status: result.status, output: result.stdout + result.stderr }
}

const failsTwiceOnlyFor = (command, path, { warned, clean, code }) => {
  const root = fixtureWorkspace({ [path]: warned })
  const cleanRoot = fixtureWorkspace({ [path]: clean })
  try {
    for (const attempt of [run(root, command), run(root, command)]) {
      assert.equal(attempt.status, 1, attempt.output)
      assert.match(attempt.output, new RegExp(code))
    }
    const passing = run(cleanRoot, command)
    assert.equal(passing.status, 0, passing.output)
  } finally {
    rmSync(root, { recursive: true, force: true })
    rmSync(cleanRoot, { recursive: true, force: true })
  }
}

describe("strict build", () => {
  it("fails on a warning on two consecutive builds", () => {
    failsTwiceOnlyFor("build", "src/Domain/Warn.purs", { warned:
      warningModule, clean: cleanModule, code: "MissingTypeDeclaration" })
  })

  it("fails on a test-module warning on two consecutive test runs", () => {
    failsTwiceOnlyFor("test", "test/Main.purs", { warned:
      warningTestModule, clean: cleanTestModule, code: "UnusedName" })
  })

  it("uses a fixture on the project's package set", () => {
    assert.equal(registryOf(fixtureSpagoYaml),
      registryOf(readFileSync("spago.yaml", "utf8")))
  })

  it("prunes project output and keeps dependency output", () => {
    const existing = ["Domain.Grammar", "Features.Layout", "Test.Main",
      "Data.Maybe", "Prelude", "Effect", "Format.Svg", "cache-db.json"]
    assert.deepEqual(outputsToRemove(existing),
      ["Domain.Grammar", "Features.Layout", "Test.Main", "Format.Svg"])
  })
})
