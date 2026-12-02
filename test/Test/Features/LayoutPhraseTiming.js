// Runs one of `Test.PhraseTimingCases`'s cases in a child Node process,
// timing the case alone, after its modules are loaded, and killing the
// child at the limit given, so that a layout whose time grows as a power
// of the depth fails the test instead of hanging it.

import { spawnSync } from "node:child_process"
import { resolve } from "node:path"
import { pathToFileURL } from "node:url"

const casesModule = () =>
  pathToFileURL(resolve("output/Test.PhraseTimingCases/index.js")).href

const scriptFor = (name) => `
import * as cases from ${JSON.stringify(casesModule())}
const start = performance.now()
const outcome = cases[${JSON.stringify(name)}]()
const milliseconds = performance.now() - start
process.stdout.write(JSON.stringify({ outcome, milliseconds }))
`

export const timedCaseImpl = (name) => (limit) => () => {
  const result = spawnSync(
    process.execPath,
    ["--input-type=module", "--eval", scriptFor(name)],
    { encoding: "utf8", timeout: limit },
  )
  if (result.status !== 0) {
    const reason = result.signal ?? result.stderr ?? "no output"
    return { finished: false, outcome: String(reason), milliseconds: -1 }
  }
  const parsed = JSON.parse(result.stdout)
  return {
    finished: true,
    outcome: parsed.outcome,
    milliseconds: parsed.milliseconds,
  }
}
