// The npm scripts that run the tiers (P2-T04e ruling 2), for the tier
// gate (scripts/tiers.mjs). `verify` must run check, the fast tier and
// the slow tier; `test` and `test:slow` must each begin by building and
// then checking each test module's import alone (scripts/module-load.mjs,
// ruling 6), before any step imports Test.Main, and then run their tier
// through scripts/build.mjs; `test` must also run the tier gate and the
// gates' own tests (`node --test scripts/*.test.mjs`). Each script must
// be a chain of plain steps joined by `&&`, each `npm run <name>` or
// `node <arguments>` with no other shell syntax (`||`, `;`, `&`, a pipe,
// a redirection, quoting, a subshell, or a builtin such as `exit`), so
// that every step runs, in order, until one fails; each required step
// must be one of them, whole, in the order given.
//
// Blind spot: what a step does inside the script or program it runs.

/** The steps `test` and `test:slow` begin with: build, then check each
 * test module's import alone, before anything imports Test.Main. */
export const leadingSteps = ["node scripts/build.mjs",
  "node scripts/module-load.mjs"]

/** Each script's required steps, each a whole step of its `&&` chain,
 * in this order. */
export const requiredSteps = {
  verify: ["npm run check", "npm run test", "npm run test:slow"],
  test: [...leadingSteps, "node scripts/build.mjs . run fast",
    "node scripts/tiers.mjs", "node --test scripts/*.test.mjs"],
  "test:slow": [...leadingSteps, "node scripts/build.mjs . run slow"],
}

/** The scripts that must begin with the leading steps. */
const leadingScripts = ["test", "test:slow"]

const simpleToken = /^[\w./:*=@-]+$/

/** Why a step of a script is not a plain command, if it is not. */
const stepFault = (step) => {
  const tokens = step.split(" ")
  if (!tokens.every((token) => simpleToken.test(token))) {
    return "has shell syntax beyond `&&`"
  }
  const [command, subcommand] = tokens
  if (command === "node" && tokens.length > 1) return undefined
  if (command === "npm" && subcommand === "run" && tokens.length > 2) {
    return undefined
  }
  return "is not `npm run <name>` or `node <arguments>`"
}

/** A script's steps, split on `&&`; none for a missing script. */
export const stepsOf = (command) =>
  command === undefined ? [] : command.split("&&").map((step) => step.trim())

const faultsOf = (script, steps) =>
  steps.flatMap((step) => {
    const fault = stepFault(step)
    return fault === undefined
      ? []
      : [`${script}: the step ${JSON.stringify(step)} ${fault}, ` +
        "so the steps after it may not run"]
  })

/** Each required step that runs before the one required before it. */
const disorderOf = (script, steps, required) => {
  const present = required.filter((step) => steps.includes(step))
  return present.slice(1).flatMap((step, index) =>
    steps.indexOf(step) < steps.indexOf(present[index])
      ? [`${script} runs ${step} before ${present[index]}`]
      : [])
}

const leadingFaultOf = (script, steps) =>
  leadingScripts.includes(script) &&
    leadingSteps.some((step, index) => steps[index] !== step)
    ? [`${script} does not begin with ${leadingSteps.join(" && ")}, so a ` +
      "test module's import may not be checked alone before Test.Main " +
      "is imported"]
    : []

/** Every finding about the npm scripts that run the tiers. */
export const scriptFindings = (scripts) =>
  Object.entries(requiredSteps).flatMap(([script, required]) => {
    const steps = stepsOf(scripts[script])
    const absent = required
      .filter((step) => !steps.includes(step))
      .map((step) => `${script} does not run ${step}`)
    return [...faultsOf(script, steps), ...absent,
      ...disorderOf(script, steps, required),
      ...leadingFaultOf(script, steps)]
  })
