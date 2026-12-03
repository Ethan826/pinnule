// Tests for scripts/tier-scripts.mjs (P2-T04e ruling 2; skill
// gate-integrity): a `verify` without the slow tier, or with a step that
// stops the chain or lets a step be skipped, fails; a `test` without the
// gates' own tests or the import check, or one that imports Test.Main
// before that check, fails, and so does such a `test:slow`; the repository's
// scripts pass; and Test.Main refuses a run that names no tier.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { readFileSync } from "node:fs"
import { resolve } from "node:path"
import { pathToFileURL } from "node:url"
import { describe, it } from "node:test"
import { scriptFindings } from "./tier-scripts.mjs"
import { unknownTierName } from "./tiers.mjs"

const leading = "node scripts/build.mjs && node scripts/module-load.mjs"

const testSteps = [leading, "node scripts/build.mjs . run fast",
  "node scripts/tiers.mjs", "node --test scripts/*.test.mjs"]

const goodScripts = {
  check: "node scripts/build.mjs",
  test: testSteps.join(" && "),
  "test:slow": `${leading} && node scripts/build.mjs . run slow`,
  verify: "npm run check && npm run test && npm run test:slow",
}

const withVerify = (verify) => ({ ...goodScripts, verify })

const withTest = (steps) => ({ ...goodScripts, test: steps.join(" && ") })

const leadingFinding = (script) =>
  `${script} does not begin with ${leading}, so a test module's import ` +
  "may not be checked alone before Test.Main is imported"

describe("tier gate, the npm scripts", () => {
  it("passes a verify that runs check and both tiers", () => {
    assert.deepEqual(scriptFindings(goodScripts), [])
  })

  it("passes the repository's scripts", () => {
    const scripts = JSON.parse(readFileSync("package.json", "utf8")).scripts
    assert.deepEqual(scriptFindings(scripts), [])
  })

  it("reports a verify without the slow tier", () => {
    assert.deepEqual(
      scriptFindings(withVerify("npm run check && npm run test")),
      ["verify does not run npm run test:slow"])
  })

  it("reports a step that stops the chain before the slow tier", () => {
    const verify = "npm run check && npm run test && exit 0 && " +
      "npm run test:slow"
    assert.deepEqual(scriptFindings(withVerify(verify)), [
      "verify: the step \"exit 0\" is not `npm run <name>` or " +
        "`node <arguments>`, so the steps after it may not run",
    ])
  })

  it("reports shell syntax that lets a step be skipped or ignored", () => {
    for (const verify of [
      "npm run check && npm run test || true && npm run test:slow",
      "npm run check && npm run test; exit 0 && npm run test:slow",
      "npm run check && npm run test && npm run test:slow &",
      "npm run check && npm run test && (npm run test:slow)",
      "npm run check && npm run test\nexit 0 && npm run test:slow",
      "npm run check && npm run test | cat && npm run test:slow",
      "npm run check && npm run test > /dev/null && npm run test:slow",
      "npm run check && node -e \"process.exit(0)\" && npm run test:slow",
    ]) {
      const findings = scriptFindings(withVerify(verify))
      assert.ok(findings.some((finding) => finding.startsWith("verify: ") &&
        finding.endsWith("so the steps after it may not run")), verify)
      assert.ok(findings.every((finding) => finding.startsWith("verify")),
        verify)
    }
  })

  it("does not take a near miss or an echo for the slow tier", () => {
    for (const verify of [
      "npm run check && npm run test && npm run test:slower",
      "npm run check && npm run test && echo npm run test:slow",
    ]) {
      assert.ok(scriptFindings(withVerify(verify))
        .includes("verify does not run npm run test:slow"), verify)
    }
  })

  it("reports tier scripts that do not run their tiers", () => {
    const scripts = { ...goodScripts,
      test: `${leading} && node scripts/build.mjs . run && ` +
        "node --test scripts/*.test.mjs",
      "test:slow": undefined }
    assert.deepEqual(scriptFindings(scripts), [
      "test does not run node scripts/build.mjs . run fast",
      "test does not run node scripts/tiers.mjs",
      "test:slow does not run node scripts/build.mjs",
      "test:slow does not run node scripts/module-load.mjs",
      "test:slow does not run node scripts/build.mjs . run slow",
      leadingFinding("test:slow"),
    ])
  })

  it("reports a test without the gates' own tests", () => {
    assert.deepEqual(scriptFindings(withTest(testSteps.slice(0, 3))),
      ["test does not run node --test scripts/*.test.mjs"])
  })

  it("reports a test or test:slow without the import check", () => {
    const unchecked = testSteps.map((step) =>
      step === leading ? "node scripts/build.mjs" : step)
    assert.deepEqual(scriptFindings(withTest(unchecked)), [
      "test does not run node scripts/module-load.mjs",
      leadingFinding("test"),
    ])
    const slow = { ...goodScripts,
      "test:slow": "node scripts/build.mjs && node scripts/build.mjs . " +
        "run slow" }
    assert.deepEqual(scriptFindings(slow), [
      "test:slow does not run node scripts/module-load.mjs",
      leadingFinding("test:slow"),
    ])
  })

  it("reports a step that imports Test.Main before the import check", () => {
    const early = ["node scripts/build.mjs", "node scripts/tiers.mjs",
      "node scripts/module-load.mjs", "node scripts/build.mjs . run fast",
      "node --test scripts/*.test.mjs"]
    assert.deepEqual(scriptFindings(withTest(early)), [
      "test runs node scripts/tiers.mjs before node scripts/build.mjs . " +
        "run fast",
      leadingFinding("test"),
    ])
    const tierFirst = ["node scripts/build.mjs . test fast", ...testSteps]
    assert.deepEqual(scriptFindings(withTest(tierFirst)),
      [leadingFinding("test")])
  })

  it("reports the import check run before the build", () => {
    const reversed = ["node scripts/module-load.mjs",
      "node scripts/build.mjs", ...testSteps.slice(1)]
    assert.deepEqual(scriptFindings(withTest(reversed)), [
      "test runs node scripts/module-load.mjs before node scripts/build.mjs",
      leadingFinding("test"),
    ])
  })
})

describe("Test.Main, the tier it runs", () => {
  const mainUrl = pathToFileURL(resolve("output/Test.Main/index.js")).href
  const runMain = (tier) => {
    const environment = { ...process.env }
    delete environment.PINNULE_TEST_TIER
    if (tier !== undefined) environment.PINNULE_TEST_TIER = tier
    return spawnSync(process.execPath, ["--input-type=module", "-e",
      `(await import(${JSON.stringify(mainUrl)})).main()`],
    { encoding: "utf8", env: environment, timeout: 60000 })
  }

  it("refuses a run with no tier, or one it does not know, exit 2", () => {
    for (const tier of [undefined, unknownTierName]) {
      const result = runMain(tier)
      assert.equal(result.status, 2, `${tier}: ${result.stdout}`)
      assert.match(result.stdout, /^Set PINNULE_TEST_TIER to fast or slow/)
    }
  })
})
