// Style gate: runs the PureScript style checker (tools/style, rules 1, 3,
// 4, 5, 6, 8, 9 and 11 of readable-functional-code) over every module in
// the given roots. A module under test/ is a test module. Needs a build
// first (scripts/build.mjs), since it loads the compiled checker.
//
// Blind spots: the rules each module states, and every rule the skill
// marks for review (2 and 10).
//
//   node scripts/style.mjs [root ...]   (default: src test tools/style/src)

import { readdirSync, readFileSync, statSync } from "node:fs"
import { join, resolve } from "node:path"
import { pathToFileURL } from "node:url"

const checkerPath = resolve("output/Style.Check/index.js")

const filesUnder = (root) =>
  statSync(root).isDirectory()
    ? readdirSync(root).flatMap((name) => filesUnder(join(root, name)))
    : root.endsWith(".purs") ? [root] : []

/** Whether a path is a test module. */
export const isTestPath = (path) => path.startsWith("test/")

/** The compiled checker: (testModule) => (source) => findings. */
export const loadChecker = async () =>
  (await import(pathToFileURL(checkerPath).href)).check

/** Every finding under the roots, as `path:line: rule: message`. */
export const scan = (check, roots) => {
  const files = roots.flatMap(filesUnder)
  const findings = files.flatMap((path) =>
    check(isTestPath(path))(readFileSync(path, "utf8")).map((finding) =>
      `${path}:${finding.line}: ${finding.rule}: ${finding.message}`
    )
  )
  return { files: files.length, findings }
}

if (import.meta.main) {
  const args = process.argv.slice(2)
  const roots = args.length > 0 ? args : ["src", "test", "tools/style/src"]
  const { files, findings } = scan(await loadChecker(), roots)
  for (const finding of findings) console.error(finding)
  console.log(
    findings.length === 0
      ? `style: PASS (${files} modules)`
      : `style: FAIL (${findings.length} findings in ${files} modules)`
  )
  process.exit(findings.length === 0 ? 0 : 1)
}
