// Tests of Test.Main's choice of a part of the slow tier (CI-1), through
// the compiled Test.Main itself: every value of PINNULE_TEST_PART but 1 to
// 4, and a part with the fast tier, is refused with status 2 and its whole
// message, before any test runs (the console reporter prints nothing); so
// is a part whose list is missing or refused. A part is never run here:
// each case is refused before the first test. Needs a test build first,
// as `npm run test` makes before it runs these.
//
// The list case runs in a directory of its own, which holds the
// repository's list with one line taken out: Test.Main reads the list
// from its working directory. That the one refusal is the missing line's
// test also shows that the rest of the list names the slow tier's tests
// exactly, or there would be more.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { mkdirSync, mkdtempSync, readFileSync, rmSync, writeFileSync }
  from "node:fs"
import { tmpdir } from "node:os"
import { join, resolve } from "node:path"
import { pathToFileURL } from "node:url"
import { after, describe, it } from "node:test"

const mainUrl = pathToFileURL(resolve("output/Test.Main/index.js")).href

const listPath = "test/fixtures/slow-tests.txt"

const work = mkdtempSync(join(tmpdir(), "slow-parts-"))

after(() => rmSync(work, { recursive: true, force: true }))

/** Runs Test.Main's main with the tier and part given, in a directory. */
const runMain = (tier, part, directory = process.cwd()) => {
  const environment = { ...process.env }
  delete environment.PINNULE_TEST_TIER
  delete environment.PINNULE_TEST_PART
  environment.PINNULE_TEST_TIER = tier
  if (part !== undefined) environment.PINNULE_TEST_PART = part
  return spawnSync(process.execPath, ["--input-type=module", "-e",
    `(await import(${JSON.stringify(mainUrl)})).main()`],
  { encoding: "utf8", env: environment, cwd: directory, timeout: 60000 })
}

/** A directory holding a list of slow tests with the text given. */
const withList = (name, text) => {
  const directory = join(work, name)
  mkdirSync(join(directory, "test/fixtures"), { recursive: true })
  if (text !== undefined) writeFileSync(join(directory, listPath), text)
  return directory
}

const partMessage = (value) =>
  "Set PINNULE_TEST_PART to 1, 2, 3 or 4, or unset it to run the whole " +
  `slow tier; it is ${JSON.stringify(value)}.\n`

const fastPartMessage = "PINNULE_TEST_PART names a part of the slow " +
  "tier; unset it to run the fast tier.\n"

const refused = (result, message) => {
  assert.equal(result.stdout, message, result.stderr)
  assert.equal(result.status, 2, result.stderr)
}

describe("Test.Main, a part of the slow tier", () => {
  for (const value of ["", "0", "5", "1x", " 1", "01", "+1", "1.0"]) {
    it(`refuses the part ${JSON.stringify(value)}, exit 2`, () => {
      refused(runMain("slow", value), partMessage(value))
    })
  }

  it("refuses a part with the fast tier, exit 2", () => {
    for (const value of ["1", "1x"]) {
      refused(runMain("fast", value), fastPartMessage)
    }
  })

  it("refuses a part when there is no list, exit 2", () => {
    refused(runMain("slow", "1", withList("none", undefined)),
      `There is no list of slow tests at ${listPath}.\n`)
  })

  it("refuses a part whose list has a malformed line, exit 2", () => {
    const malformed = `bad\n${readFileSync(listPath, "utf8")}`
    refused(runMain("slow", "1", withList("malformed", malformed)),
      "line 1 of the list is not a part, a tab and a name: \"bad\"\n")
  })

  it("refuses every part when a slow test is not in the list, exit 2",
    () => {
      const [first, ...rest] = readFileSync(listPath, "utf8").split("\n")
      const name = first.split("\t")[1]
      const directory = withList("unlisted", rest.join("\n"))
      for (const part of ["1", "2", "3", "4"]) {
        refused(runMain("slow", part, directory),
          `the spec has ${name}, which the list does not hold\n`)
      }
    })
})
