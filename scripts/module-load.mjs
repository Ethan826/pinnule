// Module-load gate (P2-T04e ruling 6): every spec does its work inside its
// tests, never while its module loads or its spec tree is built. It
// imports each compiled test module alone, in a fresh process, after
// loading the modules it imports, and reports one that
//
// - calls a function of a production layer that does work (Features,
//   Format, Program, Runtime, Facade) while it loads: a drawing, a style,
//   a notation, a decoded analysis, even a partial application;
// - takes over a second to load (the P2-T04b round 3 stall: a module that
//   computed its oracle at load and printed nothing for 30 minutes);
// - fails to import, or gives no valid measurement.
//
// A spec in Identity builds its whole tree when its module loads, so the
// import covers both. The calls are counted by V8's precise coverage
// (node:inspector, Profiler.takePreciseCoverage with call counts), which
// counts every call (scripts/module-load-calls.mjs takes the measurement
// and sorts the calls); the modules it imports are loaded first and the
// counts reset, so only the module's own load is counted. Domain is not
// counted: its smart constructors and arithmetic build a test's constant
// values (`fromInt 400`), which are not work; nor is a call to a data
// constructor or one that applies a function to a type-class dictionary
// (`eqDecoded(eqA)`, which builds an instance's dictionary): the
// compiler makes those applications where a module loads, whatever its
// source says. The test modules come from the compiler's module graph of
// the test root. `npm run test` and
// `npm run test:slow` run it right after compiling, before anything
// imports Test.Main (scripts/tier-scripts.mjs requires that order).
//
// The child writes its measurement to its own channel, file descriptor
// 3, which the parent reads apart from stdout and stderr, so what a
// module prints cannot change it; a measurement that is missing, or is
// not the expected record, is a finding, never a pass.
//
// Blind spots: work at load that calls no production function (a large
// array built from Domain values or test helpers alone) is caught only
// by the time limit; the limit is a ceiling for stalls, not a measure,
// since a busy machine slows every import; work at load inside a module
// the checked module imports is counted against that module, which is
// checked in its own turn when it is under the test root, but not when
// it is a dependency outside it; a module that itself writes to
// descriptor 3 spoils its measurement, which is then reported as
// invalid; an import that does not finish within stallMilliseconds is
// stopped and reported; work a function does when given only its
// dictionary is not counted.

import { spawn } from "node:child_process"
import { resolve } from "node:path"
import { pathToFileURL } from "node:url"
import {
  importScript,
  measurementDescriptor,
  measurementOf,
  workingCalls,
} from "./module-load-calls.mjs"
import { dependencyGlobs, readTestGraph } from "./tiers.mjs"

export {
  measurementDescriptor,
  measurementOf,
  takesDictionary,
  workingCalls,
  workingLayers,
} from "./module-load-calls.mjs"

/** How long one module's import may take. */
export const loadLimitMilliseconds = 1000

/** When to stop waiting for an import that does not finish. */
export const stallMilliseconds = 30000

/** How many imports run at once. */
export const concurrency = 4

/** How many of a module's calls at load a finding names. */
const namedCalls = 5

/** The import's measurement, or why there is none. */
const importOutcome = ({ path, dependencies = [] }) =>
  new Promise((settle) => {
    const request = JSON.stringify({
      target: pathToFileURL(path).href,
      dependencies: dependencies.map((dependency) =>
        pathToFileURL(dependency).href),
    })
    const child = spawn(process.execPath,
      ["--input-type=module", "-e", importScript, request],
      { timeout: stallMilliseconds,
        stdio: ["ignore", "pipe", "pipe", "pipe"] })
    let measurement = ""
    let errors = ""
    child.stdio[measurementDescriptor].on("data",
      (chunk) => { measurement += chunk })
    child.stdout.resume()
    child.stderr.on("data", (chunk) => { errors += chunk })
    child.on("close", (status, signal) => settle(
      status === 0
        ? measuredOutcome(measurement)
        : { error: reasonOf(signal, errors) }
    ))
  })

const measuredOutcome = (text) =>
  measurementOf(text) ??
    { error: `gave no valid measurement (${JSON.stringify(text)})` }

const reasonOf = (signal, errors) => {
  if (signal !== null) return `stopped by ${signal} after the stall limit`
  const lines = errors.trim().split("\n")
  return lines.find((line) => /^[A-Za-z]*Error\b/.test(line)) ?? lines.at(-1)
}

const callFinding = (name, calls) => {
  const distinct = [...new Set(calls)].sort()
  const shown = distinct.slice(0, namedCalls).join(", ")
  const more = distinct.length > namedCalls
    ? ` and ${distinct.length - namedCalls} more`
    : ""
  return `${name} does work at load: it calls ${shown}${more}`
}

const findingsOf = (name, outcome) => {
  if (outcome.error !== undefined) {
    return [`${name} did not import: ${outcome.error}`]
  }
  const calls = workingCalls(outcome.calls)
  const slow = outcome.milliseconds > loadLimitMilliseconds
    ? [`${name} took ${Math.round(outcome.milliseconds)} ms to import ` +
      `(limit ${loadLimitMilliseconds} ms)`]
    : []
  return [...slow, ...(calls.length > 0 ? [callFinding(name, calls)] : [])]
}

/** Findings for compiled modules ({ name, path, dependencies }), each
 * dependency a compiled path loaded before the module, in the order
 * given. */
export const loadFindings = async (modules) => {
  const findings = new Array(modules.length)
  let next = 0
  const worker = async () => {
    while (next < modules.length) {
      const index = next
      next += 1
      findings[index] = findingsOf(modules[index].name,
        await importOutcome(modules[index]))
    }
  }
  await Promise.all(Array.from({ length: concurrency }, worker))
  return findings.flat()
}

const compiledPath = (name) => resolve("output", name, "index.js")

/** Each module under the test root, with its compiled path and those of
 * the modules it imports. */
export const compiledTestModules = (testRoot) => {
  const graph = readTestGraph(testRoot, dependencyGlobs)
  return Object.keys(graph)
    .filter((name) => graph[name].path.startsWith(`${testRoot}/`))
    .sort()
    .map((name) => ({
      name,
      path: compiledPath(name),
      dependencies: graph[name].depends
        .filter((dependency) => dependency in graph)
        .map(compiledPath),
    }))
}

/** The fewest test modules the repository's check must find: 118 when
 * the gate was written (P2-T04e); the floor stays below it. */
export const minimumTestModules = 110

/** Checks every compiled test module; returns the exit status. */
export const main = async (testRoot = "test") => {
  const modules = compiledTestModules(testRoot)
  if (modules.length < minimumTestModules) {
    console.error(`module-load: FAIL, ${modules.length} test modules, ` +
      `fewer than ${minimumTestModules}`)
    return 1
  }
  const findings = await loadFindings(modules)
  for (const finding of findings) console.error(finding)
  console.log(findings.length === 0
    ? `module-load: PASS (${modules.length} modules)`
    : `module-load: FAIL (${findings.length} findings)`)
  return findings.length === 0 ? 0 : 1
}

if (import.meta.main) process.exit(await main())
