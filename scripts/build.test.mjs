// Tests for scripts/build.mjs. Plain `spago build` with `strict` fails on
// a warning only the first time; the second build reuses the output and
// passes (seen 2026-11-30 in an isolated copy: exit 1, then exit 0). The
// wrapper must fail every time. Plain `spago test` never applies `strict`
// to test modules (seen 2026-11-30: two warnings, exit 0), so the test run
// goes through the same wrapper with the test strict flag.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { copyFileSync, mkdirSync, mkdtempSync, rmSync, writeFileSync }
  from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join } from "node:path"
import { describe, it } from "node:test"
import { outputsToRemove } from "./build.mjs"

const warningModule = "module Domain.Warn where\n\nanswer = 1\n"

const warningTestModule = [
  "module Test.Main (main) where", "", "import Prelude", "",
  "import Effect (Effect)", "",
  "main ∷ Effect Unit", "main = pure unit", "",
  "unused ∷ Int → Int", "unused x = 1", "",
].join("\n")

const copyWithWarning = (path, text) => {
  const root = mkdtempSync(join(tmpdir(), "pinnule-build-"))
  for (const name of ["spago.yaml", "spago.lock"]) {
    copyFileSync(name, join(root, name))
  }
  mkdirSync(join(root, dirname(path)), { recursive: true })
  writeFileSync(join(root, path), text)
  return root
}

const runStatus = (root, command) =>
  spawnSync("node", ["scripts/build.mjs", root, command],
    { stdio: "pipe" }).status

const failsTwice = (command, path, text) => {
  const root = copyWithWarning(path, text)
  try {
    assert.equal(runStatus(root, command), 1)
    assert.equal(runStatus(root, command), 1)
  } finally {
    rmSync(root, { recursive: true, force: true })
  }
}

describe("strict build", () => {
  it("fails on a warning on two consecutive builds", () => {
    failsTwice("build", "src/Domain/Warn.purs", warningModule)
  })

  it("fails on a test-module warning on two consecutive test runs", () => {
    failsTwice("test", "test/Main.purs", warningTestModule)
  })

  it("prunes project output and keeps dependency output", () => {
    const existing = ["Domain.Grammar", "Features.Layout", "Test.Main",
      "Data.Maybe", "Prelude", "Effect", "Format.Svg", "cache-db.json"]
    assert.deepEqual(outputsToRemove(existing),
      ["Domain.Grammar", "Features.Layout", "Test.Main", "Format.Svg"])
  })
})
