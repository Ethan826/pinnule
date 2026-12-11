// Import-direction gate (decision-core-architecture, "The layers"). Reads
// the module graph from `purs graph`, a parse by the compiler, and checks
// every module under the source root against the layer rules below.
//
// Facts it checks: every source module belongs to a layer; each import of
// another source module stays on an allowed edge; the pure layers import
// no effect or foreign module; a private module (`privateModules`) is
// imported only by its own family. Blind spot: it sees imports, not
// foreign (`.js`) files, so a pure module with an FFI file passes; the FFI
// rule is enforced by `foreignFiles` below instead.
//
//   node scripts/imports.mjs [sourceRoot [dependencyGlob ...]]

import { execFileSync } from "node:child_process"
import { readdirSync, statSync } from "node:fs"
import { join } from "node:path"
import { spagoEnvironment } from "./spago.mjs"

/** Which layers each layer may import, besides itself. */
export const allowedEdges = {
  Domain: [],
  Features: ["Domain"],
  Format: ["Domain"],
  Runtime: ["Domain"],
  Program: ["Domain", "Features", "Format", "Runtime"],
  Facade: ["Domain", "Features", "Format", "Program"],
}

/** Layers that must stay pure: no effects, no foreign code. */
export const pureLayers = ["Domain", "Features", "Format"]

/** Library modules a pure layer may not import, by name or prefix. */
export const effectModules = ["Effect", "Node", "Web", "Unsafe"]

/**
 * Modules whose exported constructors only their family may see, each with
 * the family's root: the root itself and the modules under it. The grammar
 * tree exports the constructors the public grammar modules hide behind
 * smart constructors (P3-T02b, owner ruling R4).
 */
export const privateModules = {
  "Domain.Grammar.Tree": "Domain.Grammar",
}

const inFamily = (moduleName, root) =>
  moduleName === root || moduleName.startsWith(`${root}.`)

const privacyFindings = (moduleName, depends) =>
  depends.flatMap((target) => {
    const root = privateModules[target]
    const outside = Object.hasOwn(privateModules, target) &&
      !inFamily(moduleName, root)
    return outside
      ? [`${moduleName} imports ${target}, private to ${root}`]
      : []
  })

const layerOf = (moduleName) => {
  const head = moduleName.split(".")[0]
  return Object.hasOwn(allowedEdges, head) ? head : undefined
}

const isEffectModule = (moduleName) =>
  effectModules.some((name) =>
    moduleName === name || moduleName.startsWith(`${name}.`)
  )

const edgeFindings = (moduleName, layer, depends, sourceModules) =>
  depends.flatMap((target) => {
    const targetLayer = layerOf(target)
    if (sourceModules.has(target)) {
      const allowed = targetLayer === layer ||
        allowedEdges[layer].includes(targetLayer)
      return allowed ? [] : [`${moduleName} (${layer}) imports ${target}`]
    }
    const impure = pureLayers.includes(layer) && isEffectModule(target)
    return impure ? [`${moduleName} (pure ${layer}) imports ${target}`] : []
  })

/** Every finding in a graph, given which modules are the project's own. */
export const findingsIn = (graph, sourceModules) =>
  [...sourceModules].sort().flatMap((moduleName) => {
    const layer = layerOf(moduleName)
    const depends = graph[moduleName].depends
    return layer === undefined
      ? [`${moduleName} belongs to no layer`]
      : [
        ...edgeFindings(moduleName, layer, depends, sourceModules),
        ...privacyFindings(moduleName, depends),
      ]
  })

const filesUnder = (root, suffix) =>
  statSync(root).isDirectory()
    ? readdirSync(root).flatMap((name) => filesUnder(join(root, name), suffix))
    : root.endsWith(suffix) ? [root] : []

/** Foreign files beside modules of a pure layer. */
export const foreignFiles = (sourceRoot) =>
  filesUnder(sourceRoot, ".js")
    .filter((path) =>
      pureLayers.some((layer) =>
        path.startsWith(join(sourceRoot, layer))
      )
    )
    .map((path) => `${path} is foreign code in a pure layer`)

/** The compiler's module graph for the source root and dependencies. */
export const readGraph = (sourceRoot, dependencyGlobs) =>
  JSON.parse(execFileSync("purs", [
    "graph",
    `${sourceRoot}/**/*.purs`,
    ...dependencyGlobs,
  ], { encoding: "utf8" }))

const sourceModulesOf = (graph, sourceRoot) =>
  new Set(Object.keys(graph).filter((name) =>
    graph[name].path.startsWith(`${sourceRoot}/`)
  ))

const spagoGlobs = () =>
  execFileSync("spago", ["sources", "--quiet"],
    { encoding: "utf8", env: spagoEnvironment(".") })
    .split("\n")
    .filter((line) => line.startsWith(".spago/"))

/** Every finding for a source root, and how many modules were read. */
export const scan = (sourceRoot, dependencyGlobs) => {
  const sources = filesUnder(sourceRoot, ".purs")
  if (sources.length === 0) return { modules: 0, findings: [] }
  const graph = readGraph(sourceRoot, dependencyGlobs)
  const modules = sourceModulesOf(graph, sourceRoot)
  const findings = [
    ...findingsIn(graph, modules),
    ...foreignFiles(sourceRoot),
  ]
  return { modules: modules.size, findings }
}

if (import.meta.main) {
  const [root = "src", ...globs] = process.argv.slice(2)
  const dependencyGlobs = root === "src" && globs.length === 0
    ? spagoGlobs()
    : globs
  const { modules, findings } = scan(root, dependencyGlobs)
  for (const finding of findings) console.error(finding)
  console.log(
    findings.length === 0
      ? `imports: PASS (${modules} modules)`
      : `imports: FAIL (${findings.length} findings in ${modules} modules)`
  )
  process.exit(findings.length === 0 ? 0 : 1)
}
