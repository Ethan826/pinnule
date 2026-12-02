// Tests for the style checker. Each fixture in tools/style/fixtures marks
// every line that must be reported with `-- expect: rule[, rule]`; the
// checker's findings must be exactly those, rule and line. A fixture with
// `-- style: test-module` is checked as a test module. Needs a build.

import assert from "node:assert/strict"
import { readdirSync, readFileSync } from "node:fs"
import { join } from "node:path"
import { describe, it } from "node:test"
import { loadChecker, scan } from "./style.mjs"

const fixtureRoot = "tools/style/fixtures"
const minimumFixtures = 14
const requiredFixtures = ["rebuild.purs"]
const check = await loadChecker()

const expectedIn = (source) =>
  source.split("\n").flatMap((line, index) => {
    const marker = line.match(/-- expect: (.*)$/)
    return marker === null
      ? []
      : marker[1].split(",").map((rule) => `${rule.trim()} ${index + 1}`)
  })

const actualIn = (source) =>
  check(source.includes("-- style: test-module"))(source)
    .map((finding) => `${finding.rule} ${finding.line}`)

const fixtures = readdirSync(fixtureRoot).filter((name) =>
  name.endsWith(".purs")
)

describe("style checker fixtures", () => {
  it(`has at least ${minimumFixtures} fixtures`, () => {
    assert.ok(fixtures.length >= minimumFixtures, `${fixtures.length}`)
  })

  for (const name of requiredFixtures) {
    it(`has the fixture ${name}`, () => {
      assert.ok(fixtures.includes(name), name)
    })
  }

  for (const name of fixtures) {
    it(name, () => {
      const source = readFileSync(join(fixtureRoot, name), "utf8")
      assert.deepEqual(actualIn(source).sort(), expectedIn(source).sort())
    })
  }
})

describe("style gate", () => {
  it("reads the checker's own modules and finds nothing", () => {
    const { files, findings } = scan(check, ["tools/style/src"])
    assert.ok(files >= 10, `${files}`)
    assert.deepEqual(findings, [])
  })
})
