// The measurement the module-load gate (scripts/module-load.mjs, P2-T04e
// ruling 6) takes in a child process: how long a test module's own load
// took, and which functions it called, counted by V8's precise coverage
// after the modules it imports are loaded and the counts reset; and which
// of those calls are work: calls into a working layer, other than to a
// data constructor or to apply a function to a type-class dictionary.
//
// Blind spots: those of scripts/module-load.mjs; a function V8 names
// with a capital letter is taken for a constructor; work a function does
// on being given only its dictionary is not counted.

import { readFileSync } from "node:fs"
import { resolve } from "node:path"

/** The child's descriptor for its measurement, apart from its output. */
export const measurementDescriptor = 3

/** The layers whose functions do work; a call to one at load is one. */
export const workingLayers = ["Features", "Format", "Program", "Runtime",
  "Facade"]

/** The child's program: loads the dependencies, resets the call counts,
 * loads the target, and writes { milliseconds, calls } to the
 * measurement descriptor. */
export const importScript = [
  "import { writeSync } from \"node:fs\"",
  "import { Session } from \"node:inspector/promises\"",
  "const { target, dependencies } = JSON.parse(process.argv[1])",
  "const session = new Session()",
  "session.connect()",
  "await session.post(\"Profiler.enable\")",
  "await session.post(\"Profiler.startPreciseCoverage\",",
  "  { callCount: true, detailed: false })",
  "for (const dependency of dependencies) await import(dependency)",
  "await session.post(\"Profiler.takePreciseCoverage\")",
  "const start = performance.now()",
  "await import(target)",
  "const milliseconds = performance.now() - start",
  "const { result } = await session.post(\"Profiler.takePreciseCoverage\")",
  "const calls = result.flatMap((script) => script.functions",
  "  .filter((f) => f.ranges[0].count > 0)",
  "  .map((f) => [script.url, f.functionName, f.ranges[0].startOffset]))",
  `writeSync(${measurementDescriptor}, `,
  "  JSON.stringify({ milliseconds, calls }))",
].join("\n")

const isCall = (call) => Array.isArray(call) && call.length === 3 &&
  typeof call[0] === "string" && typeof call[1] === "string" &&
  Number.isInteger(call[2]) && call[2] >= 0

const isMeasurement = (value) =>
  value !== null && typeof value === "object" &&
  Object.keys(value).sort().join() === "calls,milliseconds" &&
  Number.isFinite(value.milliseconds) && value.milliseconds >= 0 &&
  Array.isArray(value.calls) && value.calls.every(isCall)

/** The measurement a child's text gives ({ milliseconds, calls }), or
 * undefined when it is missing or is not that record. */
export const measurementOf = (text) => {
  try {
    const value = JSON.parse(text)
    return isMeasurement(value) ? value : undefined
  } catch {
    return undefined
  }
}

const compiledModule = /\/output\/([^/]+)\/index\.js$/

/** The compiled module a script URL is, or undefined for another. */
export const moduleOfUrl = (url) => url.match(compiledModule)?.[1]

/** A data constructor's compiled function (`Placed`, `Placed.create`):
 * building a value, not work. */
const isConstructor = (functionName) => /^[A-Z]/.test(functionName)

const isWorkingModule = (module) =>
  module !== undefined && workingLayers.includes(module.split(".")[0])

const dictionaryParameter = /^function\s*\(dict[A-Z]\w*\)/

/** Whether the compiled function at the offset of the module's source
 * takes a type-class dictionary first (`function (dictEq) {`). The
 * compiler applies such a function to its dictionary where the module
 * that uses it loads (`eqDecoded(eqA)`, `run(monadMemory)`), which no
 * source can defer; the application gives back a dictionary or the
 * function's next stage, not work. The work, if any, is in the next
 * stage, an anonymous function, which is still counted. */
export const takesDictionary = (module, offset) => {
  const source = readFileSync(resolve("output", module, "index.js"), "utf8")
  return dictionaryParameter.test(source.slice(offset, offset + 80))
}

const isExempt = (dictionaryFirst, module, functionName, offset) =>
  isConstructor(functionName) || dictionaryFirst(module, offset)

/** The calls ([url, function, offset]) into a working layer, other than
 * to a data constructor or to apply a function to its dictionary, as
 * Module.function; an anonymous function (an inner function of a curried
 * one) as Module.(anonymous). */
export const workingCalls = (calls, dictionaryFirst = takesDictionary) =>
  calls.flatMap(([url, functionName, offset]) => {
    const module = moduleOfUrl(url)
    return isWorkingModule(module) &&
      !isExempt(dictionaryFirst, module, functionName, offset)
      ? [`${module}.${functionName === "" ? "(anonymous)" : functionName}`]
      : []
  })
