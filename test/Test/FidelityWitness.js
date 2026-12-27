// Test.FidelityWitness.factOf: draws one sentence of the fidelity check
// as the check draws it and measures it with the check's own code
// (scripts/fidelity.mjs), and returns each measurement of the fact given
// as "part | measure | verdict". It changes nothing in the check.

import { readFileSync } from "node:fs"
import { measureDrawing, paths, render } from "../../scripts/fidelity.mjs"

const read = (path) => JSON.parse(readFileSync(path, "utf8"))

export const factOfImpl = (id) => (fact) => () => {
  const [targets, glyphs, parts] =
    [paths.targets, paths.glyphs, paths.parts].map(read)
  const sentence = parts.sentences.find((one) => one.id === id)
  if (sentence === undefined) return [`no sentence ${id}`]
  const measured = measureDrawing(render(sentence.analysis), sentence.parts,
    glyphs, targets)
  return measured.filter((one) => one.fact === fact)
    .map((one) => `${one.part} | ${one.measure} | ${one.verdict}`)
}
