// Tests for scripts/negative.mjs. The verdict rules are tested directly;
// one run over a fixture workspace shows the whole gate telling a case
// that fails as expected from one that compiles and one that fails for
// another reason.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { copyFileSync, mkdirSync, mkdtempSync, rmSync, writeFileSync }
  from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { describe, it } from "node:test"
import * as negative from "./negative.mjs"

const hiddenModule = [
  "module Fixture.Hidden (T, make) where", "",
  "data T = T Int", "",
  "make ∷ Int → T", "make = T", "",
].join("\n")

const caseText = (expected, body) => [
  `-- expect: ${expected}`,
  "module Negative.Case where", "",
  "import Fixture.Hidden as Hidden", "",
  ...body, "",
].join("\n")

const constructorCase = caseText("Unknown data constructor Hidden.T",
  ["bad ∷ Hidden.T → Hidden.T", "bad (Hidden.T n) = Hidden.T n"])

const compilingCase = caseText("Unknown data constructor Hidden.T",
  ["fine ∷ Hidden.T → Hidden.T", "fine t = t"])

const wrongErrorCase = caseText("Unknown data constructor Hidden.T",
  ["wrong ∷ Int → Hidden.T", "wrong n = Hidden.make \"n\""])

const fixtureWith = (cases) => {
  const root = mkdtempSync(join(tmpdir(), "pinnule-negative-"))
  for (const name of ["spago.yaml", "spago.lock"]) {
    copyFileSync(name, join(root, name))
  }
  mkdirSync(join(root, "src/Fixture"), { recursive: true })
  mkdirSync(join(root, "test"), { recursive: true })
  mkdirSync(join(root, "negative"), { recursive: true })
  writeFileSync(join(root, "src/Fixture/Hidden.purs"), hiddenModule)
  for (const [name, text] of Object.entries(cases)) {
    writeFileSync(join(root, "negative", `${name}.purs`), text)
  }
  return root
}

const runGate = (root) =>
  spawnSync("node", ["scripts/negative.mjs", root], { encoding: "utf8" })

describe("negative gate: verdicts", () => {
  it("reads the expected error from the first expect line", () => {
    assert.equal(negative.expectationOf("-- expect: No instance\nmodule X"),
      "No instance")
    assert.equal(negative.expectationOf("module X where\n"), undefined)
  })

  it("passes a case that failed with the expected error", () => {
    assert.equal(negative.verdictOf("A", "Unknown data constructor",
      { status: 1, output: "Unknown data constructor X.T" }), undefined)
  })

  it("fails a case that compiled", () => {
    assert.equal(negative.verdictOf("A", "Unknown",
      { status: 0, output: "" }), "A: COMPILED, and must not")
  })

  it("fails a case that failed with another error", () => {
    assert.match(negative.verdictOf("A", "Unknown data constructor",
      { status: 1, output: "Could not match type" }),
    /^A: failed, but not with "Unknown data constructor"/)
  })

  it("fails a case with no expect line", () => {
    assert.equal(negative.verdictOf("A", undefined,
      { status: 1, output: "anything" }), "A: no '-- expect:' line")
  })

  it("matches through terminal color codes", () => {
    assert.equal(negative.verdictOf("A", "Unknown data constructor",
      { status: 1, output: "\u001b[33mUnknown data\u001b[0m constructor" }),
    undefined)
  })

  it("recognizes a compiler crash, and nothing else, as a crash", () => {
    assert.ok(negative.isCrash(
      "purs exited with non-ok status code: BySignal \"SIGSEGV\""))
    assert.ok(!negative.isCrash("Unknown data constructor"))
  })

  it("fails when source modules exist and there are no cases", () => {
    assert.deepEqual(negative.emptyFindings({ cases: 0, sources: 3 }),
      ["negative/ has no cases, and src/ has 3 modules"])
    assert.deepEqual(negative.emptyFindings({ cases: 0, sources: 0 }), [])
  })
})

describe("negative gate: a fixture workspace", () => {
  it("passes only the case that fails with its expected error", () => {
    const root = fixtureWith({ Constructor: constructorCase,
      Compiles: compilingCase, WrongError: wrongErrorCase })
    try {
      const result = runGate(root)
      assert.equal(result.status, 1)
      assert.match(result.stderr, /Compiles: COMPILED, and must not/)
      assert.match(result.stderr, /WrongError: failed, but not with/)
      assert.doesNotMatch(result.stderr, /Constructor:/)
      assert.match(result.stdout, /negative: FAIL \(2 findings in 3 cases\)/)
    } finally {
      rmSync(root, { recursive: true, force: true })
    }
  })

  it("passes when every case fails with its expected error", () => {
    const root = fixtureWith({ Constructor: constructorCase })
    try {
      const result = runGate(root)
      assert.equal(result.status, 0, result.stderr)
      assert.match(result.stdout, /negative: PASS \(1 cases\)/)
    } finally {
      rmSync(root, { recursive: true, force: true })
    }
  })
})
