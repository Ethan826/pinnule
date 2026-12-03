// A compiled program's top-level bindings, read from the corefn the
// compiler writes beside each module's JavaScript (output/<Module>/
// corefn.json), and which bindings each refers to. Corefn names every
// reference by the module that defines it, so a reference through a
// re-export names the defining module. scripts/tiers.mjs decides with it.
//
// Blind spot: a binding's references are every name its expression
// mentions, on every branch, whether or not that branch runs.

import { readFileSync } from "node:fs"
import { join } from "node:path"

/** A binding's name, qualified by its module. */
export const qualified = (moduleName, identifier) =>
  `${moduleName}.${identifier}`

/** Every qualified name an expression of corefn refers to. */
const referencesIn = (expression) => {
  const found = new Set()
  const pending = [expression]
  while (pending.length > 0) {
    const node = pending.pop()
    if (node === null || typeof node !== "object") continue
    if (node.type === "Var" && Array.isArray(node.value?.moduleName)) {
      found.add(qualified(node.value.moduleName.join("."),
        node.value.identifier))
    }
    pending.push(...Object.values(node))
  }
  return found
}

/** A module's top-level bindings, each with the names it refers to. */
const bindingsOf = (corefn) => {
  const module = corefn.moduleName.join(".")
  return corefn.decls
    .flatMap((decl) => decl.bindType === "Rec" ? decl.binds : [decl])
    .map((bind) => ({
      name: qualified(module, bind.identifier),
      module,
      references: referencesIn(bind.expression),
    }))
}

const corefnOf = (outputRoot, module) => {
  try {
    return JSON.parse(readFileSync(join(outputRoot, module, "corefn.json"),
      "utf8"))
  } catch {
    return undefined
  }
}

/** The modules' bindings by qualified name, their exports by module, and
 * the modules with no compiled corefn. */
export const readProgram = (outputRoot, modules) => {
  const program = { bindings: new Map(), exports: new Map(), missing: [] }
  for (const module of modules) {
    const corefn = corefnOf(outputRoot, module)
    if (corefn === undefined) {
      program.missing.push(module)
      continue
    }
    for (const binding of bindingsOf(corefn)) {
      program.bindings.set(binding.name, binding)
    }
    program.exports.set(module, corefn.exports)
  }
  return program
}

/** The bindings reachable from one, itself included. */
export const reachableFrom = (program, start) => {
  const seen = new Set()
  const pending = [start]
  while (pending.length > 0) {
    const name = pending.pop()
    if (seen.has(name) || !program.bindings.has(name)) continue
    seen.add(name)
    pending.push(...program.bindings.get(name).references)
  }
  return seen
}

/** A module's bindings. */
export const bindingsIn = (program, module) =>
  [...program.bindings.values()].filter((binding) => binding.module === module)

/** Whether a binding refers to any of the qualified names. */
export const callsAny = (binding, names) =>
  names.some((name) => binding.references.has(name))
