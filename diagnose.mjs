// Patch the compiled scan to say what each step comes to, and time it.
import { readFileSync, writeFileSync } from "node:fs"
import { spawnSync } from "node:child_process"
const file = "output/Features.Layout.CoordinationDepth/index.js"
let text = readFileSync(file, "utf8")
const swap = (from, to) => { if (text.split(from).length !== 2) throw new Error("no single match: " + from); text = text.replace(from, () => to) }
const say = (o) => `process.stderr.write("DIAG " + ${o} + "\\n")`
swap("            return new Ruled(scan.objects);\n", `            ${say('"blocked " + scan.step')};\n            return new Ruled(scan.objects);\n`)
swap("                return new Ruled(known.objects);\n", `                ${say('"bound " + scan.step')};\n                return new Ruled(known.objects);\n`)
swap("            return steppedHung(scanning)(hungFrom(scanning)(scan)(known.objects));", `            const t = performance.now(); const h = hungFrom(scanning)(scan)(known.objects); const ms = performance.now() - t;
            ${say('"hung " + scan.step + " known " + known.value.constructor.name + " atLeast " + (known.value.value0 ? scanning.gaps.atLeast(known.value.value0) : "-") + " gap " + (h.value0.value ? scanning.gaps.gapOf(h.value0.value) : "failed") + " sought " + soughtWidth(scanning)(scan) + " landed " + (h.value0.value ? h.value0.value.junctions[0] : "-") + " ms " + ms.toFixed(1)')};
            return steppedHung(scanning)(h);`)
swap("            return new Ended(settledOn(scanning)(scan));", `            ${say('"end " + scan.step + " last " + scanning.last + " earliest " + scan.earliest.constructor.name + " settled " + scanning.settled')};\n            return new Ended(settledOn(scanning)(scan));`)
writeFileSync(file, text)
for (const f of ["docs/corpus/held-out/H09.json", "docs/corpus/held-out/H06.json"]) {
  const r = spawnSync("node", ["bin/pinnule.mjs", "render", f, "--font", "eb-garamond"], { encoding: "utf8", maxBuffer: 1 << 28 })
  console.log("FILE", f, r.status); console.log(r.stderr)
}
