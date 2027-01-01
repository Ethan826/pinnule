// Throwaway, for a ci/ branch only. Runs every mutant of mutants.json in one job, after a control of each suite.
import { spawnSync } from "node:child_process"
import { readFileSync, writeFileSync, globSync } from "node:fs"
const sh = (c, a, env = {}) => spawnSync(c, a, { encoding: "utf8", maxBuffer: 1 << 28, env: { ...process.env, ...env } })
const plain = (r) => ((r.stdout ?? "") + (r.stderr ?? "")).replace(/\x1b\[[0-9;]*m/g, "")
const sources = ["src/**/*.purs", "test/**/*.purs", ...globSync([".spago/p/*/src", ".spago/p/*/*/src"]).map((d) => `${d}/**/*.purs`)]
const compile = () => sh("purs", ["compile", ...sources, "--output", "output"])
const suites = {
  spec: () => sh("node", ["-e", "import(process.cwd()+'/output/Test.Main/index.js').then(m=>m.main())", "x", "-E", "Test.SlowParts"], { PINNULE_TEST_TIER: "fast" }),
  main: () => sh("node", ["--test", "--test-reporter=spec", "scripts/slow-parts.test.mjs"]),
  build: () => sh("node", ["--test", "--test-reporter=spec", "scripts/build.test.mjs"]),
  whole: () => sh("node", ["--test", "--test-reporter=spec", "scripts/slow-whole.test.mjs"]),
}
const read = (suite) => {
  const text = plain(suites[suite]())
  const done = suite === "spec" ? /\d+\/\d+ tests passed/.test(text) : /ℹ tests [1-9]/.test(text)
  const failed = text.split("\n").filter((l) => /^\s+[✗✖] /.test(l)).map((l) => l.trim().slice(2).replace(/^\uFE0E? ?/, "").replace(/ \([\d.]+ms\)$/, "").replace(/:$/, "").trim())
  return { text, done, failed: [...new Set(failed)] }
}
const messageOf = (text, name) => { const at = text.lastIndexOf(name); return text.slice(at, at + 420).split("\n").slice(1, 9).map((l) => l.trim()).filter(Boolean).join(" | ") }
let bad = 0
const say = (line, ok) => { console.log(`RESULT ${line}`); if (!ok) bad += 1 }
const first = compile(); if (first.status !== 0) { console.log(plain(first).slice(-3000)); process.exit(1) }
for (const suite of ["build", "main"]) { const r = read(suite); say(`control ${suite}: ${r.done && r.failed.length === 0 ? "PASS" : "FAIL " + r.failed.join("; ") + r.text.slice(-1500)}`, r.done && r.failed.length === 0) }
for (const { suite, name, edits, expect } of JSON.parse(readFileSync("mutants.json", "utf8"))) {
  const before = new Map(edits.map(([f]) => [f, readFileSync(f, "utf8")]))
  const counts = edits.map(([f, a]) => before.get(f).split(a).length - 1)
  if (counts.some((n) => n !== 1)) { say(`${suite} ${name}: NOT APPLIED ${counts}`, false); continue }
  for (const [f, a, b] of edits) writeFileSync(f, before.get(f).split(a).join(b))
  const built = ["whole", "build"].includes(suite) ? { status: 0 } : compile()
  if (built.status !== 0) say(`${suite} ${name}: DOES NOT COMPILE ${plain(built).slice(-900)}`, false)
  else {
    const r = read(suite), hit = r.failed.includes(expect)
    say(`${suite} ${name}: ${!r.done ? "CRASHED " + r.text.slice(-600) : hit ? "CAUGHT by " + JSON.stringify(expect) + " :: " + messageOf(r.text, expect) : r.failed.length ? "CAUGHT BY ANOTHER " + r.failed.join("; ") : "SURVIVED"}`, r.done && hit)
  }
  for (const [f, text] of before) writeFileSync(f, text)
}
console.log(`RESULT total bad ${bad}`); process.exit(bad === 0 ? 0 : 1)
