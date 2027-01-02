// Throwaway, for a ci/ branch only. mutants.mjs SHARD OF: a control of each suite, then this shard's mutants.
// Caught only if the named test fails on its own assertion, and no script under test crashed.
import { spawnSync } from "node:child_process"
import { readFileSync, writeFileSync } from "node:fs"
const [shard, of] = process.argv.slice(2).map(Number)
const mine = JSON.parse(readFileSync("mutants.json", "utf8")).filter((_, i) => i % of === shard)
const read = (suite) => {
  const r = spawnSync("node", ["--test", "--test-reporter=spec", `scripts/${suite}`], { encoding: "utf8", maxBuffer: 1 << 28 })
  const text = (r.stdout + r.stderr).replace(/\x1b\[[0-9;]*m/g, "")
  const blocks = (text.split("✖ failing tests:")[1] ?? "").split(/\ntest at /).slice(1).map((b) => {
    const lines = b.split("\n"); return { name: lines[1].replace(/^✖ /, "").replace(/ \([\d.]+ms\)$/, ""), body: lines.slice(2).join("\n") } })
  return { done: /ℹ tests [1-9]/.test(text), blocks, text }
}
let bad = 0
const say = (line, ok) => { console.log(`RESULT ${line}`); if (!ok) bad += 1 }
for (const suite of new Set(mine.map((m) => m.suite))) { const r = read(suite), ok = r.done && r.blocks.length === 0; say(`control ${suite}: ${ok ? "PASS" : "FAIL " + r.text.slice(-800)}`, ok) }
for (const { suite, name, edits, expect } of mine) {
  const before = new Map(edits.map(([f]) => [f, readFileSync(f, "utf8")])), now = new Map(before)
  let applied = true
  for (const [f, x, y] of edits) { if (now.get(f).split(x).length !== 2) applied = false; now.set(f, now.get(f).split(x).join(y)) }
  if (!applied) { say(`${suite} | ${name}: NOT APPLIED`, false); continue }
  for (const [f, t] of now) writeFileSync(f, t)
  const r = read(suite), hit = r.blocks.find((b) => b.name === expect)
  const first = (hit?.body ?? "").split("\n").map((l) => l.trim()).filter((l) => l && !/^at |^generatedMessage|^code:|^operator|^diff/.test(l)).slice(0, 7).join(" | ")
  const crash = /(?:Type|Reference|Syntax|Range)Error|ENOENT/.test(hit?.body ?? ""), asserted = /^\s*AssertionError/.test(hit?.body ?? "")
  say(`${suite} | ${name}: ${!r.done ? "DID NOT RUN" : !hit ? (r.blocks.length ? "CAUGHT BY ANOTHER " + r.blocks.map((b) => b.name).join("; ") : "SURVIVED") : crash ? "CRASHED :: " + first : asserted ? `CAUGHT by "${expect}" :: ${first}` : "NOT AN ASSERTION :: " + first}`, r.done && hit && asserted && !crash)
  for (const [f, t] of before) writeFileSync(f, t)
}
console.log(`RESULT shard ${shard}: ${mine.length} mutants, bad ${bad}`); process.exit(bad ? 1 : 0)
