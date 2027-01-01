// Throwaway: draw each analysis with two built trees and time each, one process per tree.
// render-shard.mjs TREE OUT SHARD OF
import { readdirSync, writeFileSync } from "node:fs"
import fs from "node:fs"
const [tree, out, shard, of] = process.argv.slice(2); process.chdir(tree)
const { main } = await import(tree + "/output/Facade.Main/index.js")
const files = ["docs/corpus/phase-2", "docs/corpus/phase-3", "docs/corpus/held-out", "docs/gallery", "docs/previews"]
  .flatMap((d) => { try { return readdirSync(d).filter((f) => f.endsWith(".json")).map((f) => `${d}/${f}`) } catch { return [] } })
  .filter((_, i) => i % Number(of) === Number(shard))
const result = {}; let text = ""
const write = process.stdout.write, err = process.stderr.write, ws = fs.writeSync
process.stdout.write = (c) => { text += c; return true }; process.stderr.write = (c) => { text += c; return true }
const { syncBuiltinESMExports } = await import("node:module")
fs.writeSync = (fd, d, ...r) => { if (fd === 1 || fd === 2) { text += typeof d === "string" ? d : Buffer.from(d).toString(); return typeof d === "string" ? Buffer.byteLength(d) : d.length } return ws(fd, d, ...r) }
syncBuiltinESMExports()
const draw = async (f) => { text = ""; process.argv = [process.argv[0], "pinnule", "render", f, "--font", "eb-garamond"]; await main(); await new Promise((r) => setImmediate(r)); return text }
await draw(files[0])
for (const f of files) { const t = process.cpuUsage(); const svg = await draw(f); const u = process.cpuUsage(t); result[f] = [svg, (u.user + u.system) / 1000] }
process.stdout.write = write; process.stderr.write = err; process.exitCode = 0
writeFileSync(out, JSON.stringify(result)); console.log(files.length, Object.values(result).filter((t) => t[0].startsWith("<svg")).length, "svg")
