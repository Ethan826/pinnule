// Tests for scripts/tier-scripts.mjs (P2-T04e ruling 2; skill
// gate-integrity): a `verify` without the slow tier, or with a step that
// stops the chain or lets a step be skipped, fails; a `test` without the
// gates' own tests or the import check, or one that imports Test.Main
// before that check, fails, and so does such a `test:slow`; a `format` or
// `gallery` without its steps, with a step out of order, or with a glob
// in any step, or with whitespace other than single spaces around `&&`
// or at either end (round 2, F4), fails (P2-T04f), and so does a glob in a
// step of `test`
// other than its own test runner; the repository's scripts pass; and
// Test.Main refuses a run that names no tier.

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
  format: "node scripts/format.mjs",
  gallery: "node scripts/build.mjs && node scripts/gallery-write.mjs",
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

describe("tier gate, the format and gallery scripts (P2-T04f)", () => {
  it("reports a missing format or gallery script", () => {
    const scripts = { ...goodScripts, format: undefined, gallery: undefined }
    assert.deepEqual(scriptFindings(scripts), [
      "format does not run node scripts/format.mjs",
      "gallery does not run node scripts/build.mjs",
      "gallery does not run node scripts/gallery-write.mjs",
    ])
  })

  it("reports a format that runs purs-tidy itself", () => {
    const format = "purs-tidy format-in-place src test negative"
    assert.deepEqual(scriptFindings({ ...goodScripts, format }), [
      `format: the step ${JSON.stringify(format)} is not \`npm run ` +
        "<name>` or `node <arguments>`, so the steps after it may not run",
      "format does not run node scripts/format.mjs",
    ])
  })

  it("reports a gallery that redirects output into a drawing", () => {
    const step = "node bin/pinnule.mjs render a.json > docs/gallery/a.svg"
    const gallery = `node scripts/build.mjs && ${step} && ` +
      "node scripts/gallery-write.mjs"
    assert.deepEqual(scriptFindings({ ...goodScripts, gallery }), [
      `gallery: the step ${JSON.stringify(step)} has shell syntax beyond ` +
        "`&&`, so the steps after it may not run",
    ])
  })

  it("reports a glob in an otherwise allowed node step (round 1, F3)", () => {
    const globFinding = (script, step) =>
      `${script}: the step ${JSON.stringify(step)} has shell syntax ` +
      "beyond `&&`, so the steps after it may not run"
    for (const step of ["node scratch/*.mjs", "node scripts/gallery?.mjs",
      "node --test scripts/*.test.mjs"]) {
      for (const script of ["format", "gallery"]) {
        const scripts = { ...goodScripts,
          [script]: `${goodScripts[script]} && ${step}` }
        assert.deepEqual(scriptFindings(scripts),
          [globFinding(script, step)], `${script}: ${step}`)
      }
    }
    const test = `${goodScripts.test} && node scratch/*.mjs`
    assert.deepEqual(scriptFindings({ ...goodScripts, test }),
      [globFinding("test", "node scratch/*.mjs")])
  })

  it("reports whitespace around && other than single spaces (round 2, F4)",
    () => {
      const steps = (script) => `${goodScripts[script]} && node a.mjs`
        .split(" && ")
      const malformed = (script) => [
        ...["\n&& ", " &&\n", "  && ", " &&\t", "&&"]
          .map((joint) => steps(script).join(joint)),
        ` ${goodScripts[script]}`, `${goodScripts[script]}\n`]
      for (const script of ["format", "gallery"]) {
        for (const command of malformed(script)) {
          assert.deepEqual(scriptFindings({ ...goodScripts,
            [script]: command }), [`${script} is not its steps joined by ` +
            "` && `, so /bin/sh may not run it as the gate reads it"],
          JSON.stringify(command))
        }
      }
    })

  it("reports a gallery that writes before it builds", () => {
    const gallery = "node scripts/gallery-write.mjs && node scripts/build.mjs"
    assert.deepEqual(scriptFindings({ ...goodScripts, gallery }), [
      "gallery runs node scripts/gallery-write.mjs before " +
        "node scripts/build.mjs",
    ])
  })
})

describe("Test.Main, the tier it runs", () => {
  const mainUrl = pathToFileURL(resolve("output/Test.Main/index.js")).href
  const runMain = (tier) => {
    const environment = { ...process.env }
    delete environment.PINNULE_TEST_TIER
    delete environment.PINNULE_TEST_PART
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
