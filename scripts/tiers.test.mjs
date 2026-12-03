// Tests for scripts/tiers.mjs (P2-T04e ruling 2; skill gate-integrity).
// Each counterexample in scripts/tier-programs.mjs is compiled by purs
// with no warning, so every import is used: a spec module in neither
// tier or in both; one whose helper alone another spec takes; one that
// declares tests through a re-export of Test.Spec; an entry point that
// imports both roots but runs the fast one for both names; a main that
// bypasses `tierSpec`; and a property the slow tier does not run. The real
// tree passes with a floor on what it read. Needs a test build first: the
// programs compile against a copy of output/, so only they compile. The
// npm scripts' tests are in scripts/tier-scripts.test.mjs.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { cpSync, mkdirSync, mkdtempSync, rmSync, writeFileSync }
  from "node:fs"
import { tmpdir } from "node:os"
import { dirname, join } from "node:path"
import { after, before, describe, it } from "node:test"
import { readProgram } from "./corefn.mjs"
import { goodProgram, layoutOf, programs } from "./tier-programs.mjs"
import * as tiers from "./tiers.mjs"

const packageGlobs = [".spago/p/*/src/**/*.purs", "test/Test/Sampled.purs"]

const work = mkdtempSync(join(tmpdir(), "tiers-"))
const sourceRoot = join(work, "src")
const outputRoot = join(work, "output")
let graph

after(() => rmSync(work, { recursive: true, force: true }))

const writeProgram = (prefix, change) => {
  for (const [name, lines] of Object.entries({ ...goodProgram, ...change })) {
    const path = join(sourceRoot, prefix, ...name.split(".")) + ".purs"
    mkdirSync(dirname(path), { recursive: true })
    writeFileSync(path,
      lines.map((line) => line.replaceAll("@", prefix)).join("\n") + "\n")
  }
}

/** Writes every program, compiles them against a copy of output/, and
 * reads their module graph. */
const compilePrograms = () => {
  cpSync("output", outputRoot, { recursive: true, preserveTimestamps: true })
  for (const [prefix, { change }] of Object.entries(programs)) {
    writeProgram(prefix, change)
  }
  const result = spawnSync("purs", ["compile", "--codegen", "js,corefn",
    "--json-errors", "--output", outputRoot, ...packageGlobs,
    `${sourceRoot}/**/*.purs`], { encoding: "utf8", maxBuffer: 1 << 28 })
  const report = JSON.parse(result.stdout)
  const ours = (message) => message.filename?.startsWith(work)
  assert.deepEqual(
    [...report.errors, ...report.warnings.filter(ours)]
      .map((message) => `${message.filename}: ${message.message}`),
    [], "the programs compile with no error or warning")
  assert.equal(result.status, 0, result.stderr)
  graph = tiers.readTestGraph(sourceRoot, packageGlobs)
}

describe("tier gate, compiled programs", () => {
  before(compilePrograms)

  for (const [prefix, { findings }] of Object.entries(programs)) {
    it(`gives ${prefix} the findings it must`, async () => {
      assert.deepEqual(
        await tiers.programFindings(graph, join(sourceRoot, prefix),
          outputRoot, layoutOf(prefix)),
        findings)
    })
  }

  it("counts the spec modules a program declares tests in", () => {
    const modules = tiers.testModulesOf(graph, join(sourceRoot, "Reexport"))
    assert.deepEqual(
      tiers.specModulesOf(readProgram(outputRoot, modules), modules),
      ["Reexport.A", "Reexport.B", "Reexport.D", "Reexport.Tier.Fast",
        "Reexport.Tier.Slow"])
  })

  it("reports a test module with no compiled corefn", async () => {
    const lone = { "Lone.Main": { path: join(sourceRoot, "Lone/Main.purs") } }
    assert.deepEqual(
      await tiers.programFindings(lone, join(sourceRoot, "Lone"),
        outputRoot, layoutOf("Lone")),
      ["Lone.Main has no compiled corefn; build the tests first"])
  })

  it("reports a test root with no modules", async () => {
    const root = mkdtempSync(join(work, "empty-"))
    assert.deepEqual(await tiers.scan(root, []),
      { modules: 0, findings: [`${root}: no test modules`] })
  })
})

describe("tier gate, the repository", () => {
  it("passes the specs, reading every spec module", async () => {
    const { modules, findings } =
      await tiers.scan("test", tiers.dependencyGlobs)
    assert.deepEqual(findings, [])
    assert.ok(modules >= tiers.minimumSpecModules, `${modules} spec modules`)
  })

  it("counts Test.Corpus and Test.Program.FontFile among spec modules",
    () => {
      const repository = tiers.readTestGraph("test", tiers.dependencyGlobs)
      const modules = tiers.testModulesOf(repository, "test")
      const specs = tiers.specModulesOf(readProgram("output", modules),
        modules)
      assert.ok(specs.includes("Test.Corpus"))
      assert.ok(specs.includes("Test.Program.FontFile"))
    })
})
