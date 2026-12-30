// mutant.mjs INDEX: apply mutants.json[INDEX] (0 is the control, no edit),
// compile, run the fast tier. Exit 0 when the control passes, or when the
// expected spec is among the failures; anything else exits 1.
import { spawnSync } from "node:child_process"
import { readFileSync, writeFileSync, globSync } from "node:fs"
const index = Number(process.argv[2])
const mutant = JSON.parse(readFileSync("mutants.json", "utf8"))[index]
const stop = (line) => { console.log(`RESULT ${index} ${mutant.name}: ${line}`); process.exit(1) }
for (const { file, from, to } of mutant.edits) {
  const text = readFileSync(file, "utf8")
  const count = text.split(from).length - 1
  if (count !== 1) stop(`NOT APPLIED, ${count} matches`)
  writeFileSync(file, text.split(from).join(to))
}
const sources = ["src/**/*.purs", "test/**/*.purs",
  ...globSync([".spago/p/*/src", ".spago/p/*/*/src"]).map((d) => `${d}/**/*.purs`)]
const compiled = spawnSync("purs", ["compile", ...sources, "--output", "output"], { encoding: "utf8" })
if (compiled.status !== 0) stop(`DOES NOT COMPILE\n${(compiled.stdout + compiled.stderr).slice(-3000)}`)
const run = spawnSync("node", ["-e",
  "import(process.cwd()+'/output/Test.Main/index.js').then(m=>m.main())", "x", "--no-timeout"],
  { encoding: "utf8", maxBuffer: 1 << 28, env: { ...process.env, PINNULE_TEST_TIER: "fast" } })
const text = (run.stdout + run.stderr).replace(/\x1b\[[0-9;]*m/g, "")
const failed = [...new Set(text.split("\n").filter((l) => l.trim().startsWith("✗")).map((l) => l.trim().slice(1).trim()))]
const summary = /\d+\/\d+ tests passed/.exec(text)?.[0]
if (summary === undefined) stop(`CRASHED\n${text.slice(-2000)}`)
if (mutant.edits.length === 0) {
  if (failed.length > 0) stop(`CONTROL FAILED: ${failed.join("; ")}`)
  console.log(`RESULT ${index} control: PASS, ${summary}`)
  process.exit(0)
}
const hit = failed.some((name) => name.includes(mutant.expect))
if (!hit) stop(`${failed.length ? "KILLED BY ANOTHER" : "SURVIVED"} (${summary}): ${failed.join("; ")}`)
console.log(`RESULT ${index} ${mutant.name}: KILLED (${summary}): ${failed.join("; ")}`)
