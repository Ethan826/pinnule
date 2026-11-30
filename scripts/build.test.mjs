// Tests for scripts/build.mjs. Plain `spago build` with `strict` fails on
// a warning only the first time; the second build reuses the output and
// passes (seen 2026-11-30 in an isolated copy: exit 1, then exit 0). The
// wrapper must fail every time.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { copyFileSync, mkdirSync, mkdtempSync, rmSync, writeFileSync }
  from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { describe, it } from "node:test"
import { outputsToRemove } from "./build.mjs"

const warningModule = "module Domain.Warn where\n\nanswer = 1\n"

const copyWithWarning = () => {
  const root = mkdtempSync(join(tmpdir(), "pinnule-build-"))
  for (const name of ["spago.yaml", "spago.lock"]) {
    copyFileSync(name, join(root, name))
  }
  mkdirSync(join(root, "src/Domain"), { recursive: true })
  writeFileSync(join(root, "src/Domain/Warn.purs"), warningModule)
  return root
}

const buildStatus = (root) =>
  spawnSync("node", ["scripts/build.mjs", root], { stdio: "pipe" }).status

describe("strict build", () => {
  it("fails on a warning on two consecutive builds", () => {
    const root = copyWithWarning()
    try {
      assert.equal(buildStatus(root), 1)
      assert.equal(buildStatus(root), 1)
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
