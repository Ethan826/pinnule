// Tests for scripts/module-load.mjs (P2-T04e ruling 6; skill
// gate-integrity): a planted module that builds layouts at load fails the
// import check, both by its time and by its calls; one that draws once at
// load, quickly, fails it by its calls; the same work deferred to a
// function passes; a slow module that prints to stdout still fails it; a
// spoiled measurement is a finding; only calls into a working layer, other
// than to a data constructor, count. `npm run test` runs the check itself
// over every compiled test module, right after compiling.

import assert from "node:assert/strict"
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join, resolve } from "node:path"
import { pathToFileURL } from "node:url"
import { after, describe, it } from "node:test"
import * as load from "./module-load.mjs"

const plants = mkdtempSync(join(tmpdir(), "module-load-"))

after(() => rmSync(plants, { recursive: true, force: true }))

const compiledPath = (name) => resolve("output", name, "index.js")

const compiled = (name) => pathToFileURL(compiledPath(name)).href

/** The modules the layout plants import, loaded before them. */
const layoutDependencies = ["Test.LayoutFixtures", "Test.Analyses"]
  .map(compiledPath)

const layoutImports = [
  `import { drawn, fixtureSettings } from "${compiled("Test.LayoutFixtures")}"`,
  `import { loveConquers } from "${compiled("Test.Analyses")}"`,
]

/** Lays out "Love conquers." with the fixed metric for 1.5 s. */
const layouts = [
  ...layoutImports,
  "const layoutFor = () => {",
  "  const drawings = []",
  "  const start = performance.now()",
  "  while (performance.now() - start < 1500) {",
  "    drawings.push(drawn(fixtureSettings)(loveConquers))",
  "  }",
  "  return drawings",
  "}",
]

const plant = (name, lines, dependencies = []) => {
  const path = join(plants, `${name}.mjs`)
  writeFileSync(path, lines.join("\n") + "\n")
  return { name, path, dependencies }
}

const callsAtLoad = /^\w+ does work at load: it calls .*Features\.Layout\./

describe("module-load gate", () => {
  it("reports a module that builds layouts at load", async () => {
    const atLoad = plant("AtLoad",
      [...layouts, "export const drawings = layoutFor()"],
      layoutDependencies)
    const findings = await load.loadFindings([atLoad])
    assert.equal(findings.length, 2)
    assert.match(findings[0],
      /^AtLoad took \d+ ms to import \(limit 1000 ms\)$/)
    assert.match(findings[1], callsAtLoad)
  })

  it("reports a module that draws once at load, however quickly", async () => {
    const once = plant("Once", [...layoutImports,
      "export const drawing = drawn(fixtureSettings)(loveConquers)"],
    layoutDependencies)
    const findings = await load.loadFindings([once])
    assert.equal(findings.length, 1, findings.join("\n"))
    assert.match(findings[0], callsAtLoad)
  })

  it("passes the same work deferred to a function", async () => {
    const deferred = plant("Deferred",
      [...layouts, "export const drawings = () => layoutFor()"],
      layoutDependencies)
    assert.deepEqual(await load.loadFindings([deferred]), [])
  })

  it("reports a slow module that prints to stdout as it loads", async () => {
    const printing = plant("Printing", [
      "console.log('loading')",
      "const start = performance.now()",
      "while (performance.now() - start < 1100) {}",
      "console.log(12)",
    ])
    const findings = await load.loadFindings([printing])
    assert.equal(findings.length, 1)
    assert.match(findings[0],
      /^Printing took \d+ ms to import \(limit 1000 ms\)$/)
  })

  it("reports an import whose measurement is spoiled", async () => {
    const spoiling = plant("Spoiling", [
      "import { writeSync } from \"node:fs\"",
      `writeSync(${load.measurementDescriptor}, "x")`,
    ])
    const findings = await load.loadFindings([spoiling])
    assert.equal(findings.length, 1)
    assert.match(findings[0],
      /^Spoiling did not import: gave no valid measurement \("x\{/)
  })

  it("takes only the measurement record", () => {
    const valid = "{\"milliseconds\":12.5,\"calls\":[[\"u\",\"f\",7]]}"
    assert.deepEqual(load.measurementOf(valid),
      { milliseconds: 12.5, calls: [["u", "f", 7]] })
    for (const text of ["", "12", "NaN", `x${valid}`, `${valid}${valid}`,
      "{\"milliseconds\":-1,\"calls\":[]}",
      "{\"milliseconds\":1}",
      "{\"milliseconds\":1,\"calls\":[[\"u\"]]}",
      "{\"milliseconds\":1,\"calls\":[[\"u\",2,7]]}",
      "{\"milliseconds\":1,\"calls\":[[\"u\",\"f\"]]}",
      "{\"milliseconds\":1,\"calls\":[[\"u\",\"f\",-1]]}",
      "{\"milliseconds\":1,\"calls\":[],\"more\":1}"]) {
      assert.equal(load.measurementOf(text), undefined, text)
    }
  })

  it("counts calls into a working layer, not to a constructor", () => {
    const url = (name) => `file:///repo/output/${name}/index.js`
    const dictionaryAt = 7
    const dictionaryFirst = (module, offset) =>
      module === "Format.Json" && offset === dictionaryAt
    assert.deepEqual(load.workingCalls([
      [url("Features.Layout"), "layout", 0],
      [url("Features.Layout.Style"), "", 0],
      [url("Format.Json"), "decoded", 0],
      [url("Program.Command"), "run", 0],
      [url("Runtime.Files"), "read", 0],
      [url("Facade.Cli"), "main", 0],
      [url("Domain.Geometry"), "fromInt", 0],
      [url("Test.LayoutFixtures"), "drawn", 0],
      [url("Data.Array"), "filter", 0],
      [url("Features.Layout"), "Placed", 0],
      [url("Features.Layout"), "Placed.create", 0],
      [url("Format.Json"), "eqDecoded", dictionaryAt],
      [url("Format.Svg"), "eqDecoded", dictionaryAt],
      ["node:internal/modules/esm/loader", "import", 0],
    ], dictionaryFirst), [
      "Features.Layout.layout",
      "Features.Layout.Style.(anonymous)",
      "Format.Json.decoded",
      "Program.Command.run",
      "Runtime.Files.read",
      "Facade.Cli.main",
      "Format.Svg.eqDecoded",
    ])
  })

  it("knows a compiled function that takes a dictionary first", () => {
    const module = "Format.Json.Decoded"
    const source = readFileSync(compiledPath(module), "utf8")
    const offsetOf = (name) =>
      source.indexOf("function", source.indexOf(`var ${name} = `))
    assert.equal(load.takesDictionary(module, offsetOf("eqDecoded")), true)
    assert.equal(load.takesDictionary(module, offsetOf("andThen")), false)
  })

  it("reports a module that fails to import", async () => {
    const broken = plant("Broken", ["throw new Error('planted')"])
    const findings = await load.loadFindings([broken])
    assert.equal(findings.length, 1)
    assert.match(findings[0], /^Broken did not import: .*planted/)
  })

  it("finds every compiled test module and what each imports", () => {
    const modules = load.compiledTestModules("test")
    const byName = new Map(modules.map((module) => [module.name, module]))
    assert.ok(modules.length >= load.minimumTestModules,
      `${modules.length} test modules`)
    assert.ok(byName.has("Test.Corpus"))
    assert.ok(byName.get("Test.Main").dependencies
      .includes(compiledPath("Test.Tier.Fast")))
    assert.ok(byName.get("Test.Features.Layout").dependencies
      .includes(compiledPath("Test.LayoutFixtures")))
  })
})
