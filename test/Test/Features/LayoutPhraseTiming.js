// Runs one case of a timing-cases module (`Test.PhraseTimingCases`,
// `Test.CoordinatedTimingCases`) in a child Node process, counting the
// words it measures with `Test.Counted`, and killing the child at the
// limit given, so that a layout that never ends fails the test instead
// of hanging it (P3-T01b ruling 1).

import { spawnSync } from "node:child_process"
import { resolve } from "node:path"
import { pathToFileURL } from "node:url"

const moduleUrl = (module) =>
  pathToFileURL(resolve(`output/${module}/index.js`)).href

const scriptFor = (module, name) => `
import * as cases from ${JSON.stringify(moduleUrl(module))}
import { countedCalls } from ${JSON.stringify(moduleUrl("Test.Counted"))}
const counted = countedCalls(cases[${JSON.stringify(name)}])()
process.stdout.write(JSON.stringify(counted))
`

export const countedCaseImpl = (module) => (name) => (limit) => () => {
  const result = spawnSync(
    process.execPath,
    ["--input-type=module", "--eval", scriptFor(module, name)],
    { encoding: "utf8", timeout: limit },
  )
  if (result.status !== 0) {
    const reason = result.signal ?? result.stderr ?? "no output"
    return { finished: false, outcome: String(reason), calls: -1 }
  }
  const parsed = JSON.parse(result.stdout)
  return { finished: true, outcome: parsed.outcome, calls: parsed.calls }
}
