// Tests for scripts/build.mjs. Plain `spago build` with `strict` fails on
// a warning only the first time; the second build reuses the output and
// passes (seen 2026-11-30 in an isolated copy: exit 1, then exit 0). The
// wrapper must fail every time. Plain `spago test` never applies `strict`
// to test modules (seen 2026-11-30: two warnings, exit 0), so the test run
// goes through the same wrapper with the test strict flag. `run <tier>`
// runs a tier over the output a build has just made and does not prune
// it; `test` does. A part of the slow tier that Test.Main would refuse is
// refused here with status 2 and the same words, in a root that does not
// exist, so that Spago, which would make the status 1, cannot be what
// refused (CI-1 review, F1).
//
// Each case runs in a fixture workspace (scripts/fixture-workspace.mjs)
// that builds offline, asserts the warning it planted is the reason for
// the failure, and passes once that warning is removed: a build that
// fails for another reason (no network, an unused dependency) proves
// nothing, and both happened (2026-11-30).

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import {
  existsSync,
  mkdirSync,
  mkdtempSync,
  readFileSync,
  rmSync,
} from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { describe, it } from "node:test"
import { build, outputsToRemove, tierEnvironment } from "./build.mjs"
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

/** A root that does not exist, so that Spago cannot be what refused. */
const missing = join(tmpdir(), "pinnule-no-such-root")

/** Runs the script with PINNULE_TEST_PART set, by default in the missing
 * root. */
const withPart = (command, tier, part, root = missing) =>
  spawnSync("node", ["scripts/build.mjs", root, command, tier]
    .filter((arg) => arg !== undefined),
  { encoding: "utf8", env: { ...process.env, PINNULE_TEST_PART: part } })

const refusedBeforeSpago = (result, message) => {
  assert.equal(result.stderr, message)
  assert.equal(result.stdout, "")
  assert.equal(result.status, 2, result.stderr)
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

  it("names the tier and part in PINNULE_TEST_TIER and _PART", () => {
    assert.deepEqual(tierEnvironment("slow", "2"),
      { PINNULE_TEST_TIER: "slow", PINNULE_TEST_PART: "2" })
    assert.deepEqual(tierEnvironment("slow"),
      { PINNULE_TEST_TIER: "slow", PINNULE_TEST_PART: undefined })
    assert.deepEqual(tierEnvironment(undefined),
      { PINNULE_TEST_PART: undefined })
  })

  it("refuses an unknown tier, or a tier for a build, before building", () => {
    assert.equal(build(missing, "test", "medium"), 2)
    assert.equal(build(missing, "build", "fast"), 2)
    assert.equal(build(missing, "run"), 2)
    assert.equal(build(missing, "run", "medium"), 2)
  })

  for (const [command, value] of [["run", ""], ["run", "0"], ["run", "5"],
    ["run", "1x"], ["test", "5"]]) {
    it(`refuses the slow part ${JSON.stringify(value)} to ${command}, ` +
      "exit 2", () => {
      refusedBeforeSpago(withPart(command, "slow", value),
        "Set PINNULE_TEST_PART to 1, 2, 3 or 4, or unset it to run the " +
        `whole slow tier; it is ${JSON.stringify(value)}.\n`)
    })
  }

  it("refuses a part with the fast tier, exit 2", () => {
    for (const [command, value] of [["run", "1"], ["test", "1"],
      ["run", "5"]]) {
      refusedBeforeSpago(withPart(command, "fast", value),
        "PINNULE_TEST_PART names a part of the slow tier; unset it to run " +
        "the fast tier.\n")
    }
  })

  it("lets a good part, or a part with a build, reach Spago", () => {
    for (const args of [["run", "slow", "1"], ["test", "slow", "4"],
      ["build", undefined, "5"]]) {
      const root = mkdtempSync(join(tmpdir(), "pinnule-part-"))
      try {
        const result = withPart(...args, root)
        assert.doesNotMatch(result.stderr, /PINNULE_TEST_PART/)
        assert.ok(existsSync(join(root, ".build/home")),
          `${args.join(" ")} did not reach Spago: ${result.stderr}`)
      } finally {
        rmSync(root, { recursive: true, force: true })
      }
    }
  })

  it("runs a tier over the built output, and a test prunes it", () => {
    const root = mkdtempSync(join(tmpdir(), "pinnule-run-"))
    const built = join(root, "output", "Test.Main")
    try {
      mkdirSync(built, { recursive: true })
      build(root, "run", "fast")
      assert.ok(existsSync(built), "run pruned the output")
      build(root, "test", "fast")
      assert.ok(!existsSync(built), "test kept the output")
    } finally {
      rmSync(root, { recursive: true, force: true })
    }
  })

  it("prunes project output and keeps dependency output", () => {
    const existing = ["Domain.Grammar", "Features.Layout", "Test.Main",
      "Data.Maybe", "Prelude", "Effect", "Format.Svg", "cache-db.json"]
    assert.deepEqual(outputsToRemove(existing),
      ["Domain.Grammar", "Features.Layout", "Test.Main", "Format.Svg"])
  })
})
