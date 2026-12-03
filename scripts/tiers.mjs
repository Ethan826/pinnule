// Tier gate (P2-T04e rulings 1 and 2). The PureScript specs run in two
// tiers: `npm run test` runs the fast one and `npm run test:slow` the slow
// one, each through Test.Main, whose `tierSpec` gives the spec a tier name
// runs. It decides from the compiled program (scripts/corefn.mjs), never
// from matched text:
//
// - which spec each tier name runs: it loads the compiled Test.Main and
//   requires `tierSpec "fast"` to be Test.Tier.Fast's `fastSpec` itself,
//   `tierSpec "slow"` Test.Tier.Slow's `slowSpec`, a name of no tier to
//   give none, and Test.Main's `main` to reach `tierSpec`;
// - which spec modules each tier registers. A spec module is a test
//   module with a top-level binding that calls a function of Test.Spec
//   that declares tests (`it`, `describe`, `pending` and their variants),
//   through a re-export too. It is in a tier when such a binding is
//   reachable from the tier's root binding; a helper taken from it does
//   not put it there. Every spec module must be in exactly one tier;
// - that the slow tier runs every sampled property at its full size: each
//   exported binding of a property module (one that calls Test.Sampled's
//   `property`, `sampled` or `laws`) that leads to such a call must be
//   reachable from the slow root;
// - the npm scripts, as scripts/tier-scripts.mjs states.
//
// Needs a test build first (output/ with corefn.json); `npm run test`
// runs it after building the fast tier.
//
// Blind spots: reachability is of bindings, not of runs, so a spec behind
// a branch that never runs (`when false`) counts as in its tier; which
// size each tier's runner gives a sampled property is not checked here
// (Test.Tier.FastSampled takes `small`, Test.Tier.Slow `full`); and those
// of scripts/corefn.mjs and scripts/tier-scripts.mjs.
//
//   node scripts/tiers.mjs

import { readdirSync, readFileSync, statSync } from "node:fs"
import { join, resolve } from "node:path"
import { pathToFileURL } from "node:url"
import {
  bindingsIn,
  callsAny,
  qualified,
  reachableFrom,
  readProgram,
} from "./corefn.mjs"
import { readGraph } from "./imports.mjs"
import { scriptFindings } from "./tier-scripts.mjs"

/** Where the entry point and the tiers' roots are, by module and name. */
export const repositoryLayout = {
  entry: { module: "Test.Main", main: "main", tierSpec: "tierSpec" },
  roots: {
    fast: { module: "Test.Tier.Fast", value: "fastSpec" },
    slow: { module: "Test.Tier.Slow", value: "slowSpec" },
  },
}

/** A name no tier has, for which `tierSpec` must give no spec. */
export const unknownTierName = "medium"

/** Test.Spec's functions that declare tests. */
export const declaringFunctions = ["it", "itOnly", "describe",
  "describeOnly", "pending", "pending'"].map((name) => `Test.Spec.${name}`)

/** The module defining sampled properties, and its functions that do. */
export const sampledModule = "Test.Sampled"
export const propertyFunctions = ["property", "sampled", "laws"]
  .map((name) => qualified(sampledModule, name))

/** Sources of every module the specs import outside the test root. */
export const dependencyGlobs = ["src/**/*.purs", ".spago/p/*/src/**/*.purs"]

/** The fewest spec modules the repository's scan must find. */
export const minimumSpecModules = 75

const filesUnder = (root) =>
  statSync(root).isDirectory()
    ? readdirSync(root).flatMap((name) => filesUnder(join(root, name)))
    : root.endsWith(".purs") ? [root] : []

/** The compiler's module graph for a test root and its dependencies. */
export const readTestGraph = (testRoot, globs) => readGraph(testRoot, globs)

/** The modules under the test root, sorted. */
export const testModulesOf = (graph, testRoot) =>
  Object.keys(graph)
    .filter((name) => graph[name].path.startsWith(`${testRoot}/`))
    .sort()

const declaringBindings = (program, module) =>
  bindingsIn(program, module)
    .filter((binding) => callsAny(binding, declaringFunctions))

/** Spec modules: those with a binding that declares tests. */
export const specModulesOf = (program, modules) =>
  modules.filter((module) => declaringBindings(program, module).length > 0)

const membershipFindings = (program, modules, reached) =>
  specModulesOf(program, modules).flatMap((module) => {
    const declaring = declaringBindings(program, module)
    const tiers = Object.keys(reached).filter((tier) =>
      declaring.some((binding) => reached[tier].has(binding.name)))
    if (tiers.length === 0) return [`${module} is in neither tier`]
    return tiers.length > 1 ? [`${module} is in both tiers`] : []
  })

/** A module's bindings that call a property function, or lead within
 * the module to one that does. */
const propertyBindingsOf = (program, module) => {
  const own = bindingsIn(program, module)
  const marked = new Set(own
    .filter((binding) => callsAny(binding, propertyFunctions))
    .map((binding) => binding.name))
  const leadsOn = (binding) => !marked.has(binding.name) &&
    [...binding.references].some((name) => marked.has(name))
  let added = own.filter(leadsOn)
  while (added.length > 0) {
    for (const binding of added) marked.add(binding.name)
    added = own.filter(leadsOn)
  }
  return marked
}

const fullSizeFindings = (program, modules, slowReached) =>
  modules
    .filter((module) => module !== sampledModule)
    .flatMap((module) => {
      const defining = propertyBindingsOf(program, module)
      return (program.exports.get(module) ?? [])
        .map((name) => qualified(module, name))
        .filter((name) => defining.has(name) && !slowReached.has(name))
        .map((name) => `${name} defines properties the slow tier does not run`)
    })

const rootName = (root) => qualified(root.module, root.value)

const entryFindings = (program, layout) => {
  const { module, main, tierSpec } = layout.entry
  const reached = reachableFrom(program, qualified(module, main))
  return reached.has(qualified(module, tierSpec))
    ? []
    : [`${qualified(module, main)} does not run through ` +
      `${qualified(module, tierSpec)}`]
}

const loadCompiled = (outputRoot, module) =>
  import(pathToFileURL(resolve(outputRoot, module, "index.js")).href)

/** Findings about the spec each tier name runs, read from the compiled
 * entry point. */
export const routingFindings = async (outputRoot, layout) => {
  const { module, tierSpec } = layout.entry
  const specFor = (await loadCompiled(outputRoot, module))[tierSpec]
  if (typeof specFor !== "function") return [`${module} has no ${tierSpec}`]
  const findings = []
  for (const [tier, root] of Object.entries(layout.roots)) {
    const rootModule = await loadCompiled(outputRoot, root.module)
    if (specFor(tier)?.value0 !== rootModule[root.value]) {
      findings.push(`${module} does not run ${rootName(root)} for ${tier}`)
    }
  }
  if (specFor(unknownTierName)?.value0 !== undefined) {
    findings.push(`${module} runs a spec for ${unknownTierName}, ` +
      "which names no tier")
  }
  return findings
}

/** Every finding about tiers for the test modules of a graph. */
export const programFindings = async (graph, testRoot, outputRoot, layout) => {
  const modules = testModulesOf(graph, testRoot)
  const program = readProgram(outputRoot, modules)
  if (program.missing.length > 0) {
    return program.missing.map((module) =>
      `${module} has no compiled corefn; build the tests first`)
  }
  const reached = Object.fromEntries(Object.entries(layout.roots)
    .map(([tier, root]) => [tier, reachableFrom(program, rootName(root))]))
  return [
    ...await routingFindings(outputRoot, layout),
    ...entryFindings(program, layout),
    ...membershipFindings(program, modules, reached),
    ...fullSizeFindings(program, modules, reached.slow),
  ]
}

/** Findings and the spec module count for a test root. */
export const scan = async (testRoot, globs, outputRoot = "output",
  layout = repositoryLayout) => {
  if (filesUnder(testRoot).length === 0) {
    return { modules: 0, findings: [`${testRoot}: no test modules`] }
  }
  const graph = readTestGraph(testRoot, globs)
  const modules = testModulesOf(graph, testRoot)
  const program = readProgram(outputRoot, modules)
  return {
    modules: specModulesOf(program, modules).length,
    findings: await programFindings(graph, testRoot, outputRoot, layout),
  }
}

if (import.meta.main) {
  const { modules, findings } = await scan("test", dependencyGlobs)
  const scripts = JSON.parse(readFileSync("package.json", "utf8")).scripts
  const all = [...findings, ...scriptFindings(scripts)]
  if (modules < minimumSpecModules) {
    all.push(`read ${modules} spec modules, fewer than ${minimumSpecModules}`)
  }
  for (const finding of all) console.error(finding)
  console.log(
    all.length === 0
      ? `tiers: PASS (${modules} spec modules)`
      : `tiers: FAIL (${all.length} findings in ${modules} spec modules)`
  )
  process.exit(all.length === 0 ? 0 : 1)
}
