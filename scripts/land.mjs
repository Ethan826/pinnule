// Lands a commit on main (CI-2): only when the four checks of
// scripts/landing-checks.mjs pass, with a green run of ci.yml from a `ci/`
// branch and a second reader's verdict on that same commit.
//
//   node scripts/land.mjs COMMIT
//
// After the checks it requires local main to be an ancestor of the commit,
// then pushes the commit's full hash to origin's refs/heads/main with
// `--force-with-lease` set to the hash it fetched, so that if main on
// GitHub has moved at all since the fetch, nothing moves; the ancestry
// check keeps the push a fast-forward. The push goes through the pre-push
// hook, which makes the checks again. Then it moves local main, only if it
// is still where the check found it: with `merge --ff-only` in the
// checkout that holds it, or by updating the ref when none does. When
// GitHub moved and local main could not, it says so, exits with failure
// and prints the one command that finishes the job without losing local
// work.
//
// Blind spots: those of scripts/landing-checks.mjs. Between the hook's
// checks and GitHub's update, a run may start or be deleted unseen.

import { spawnSync } from "node:child_process"
import { checkMain } from "./landing-checks.mjs"
import {
  checkoutHolding,
  commitOf,
  gitSucceeds,
  isAncestor,
  refOf,
} from "./landing-git.mjs"

const mainRef = "refs/heads/main"

const quoted = (text) => `'${text.replaceAll("'", "'\\''")}'`

const fail = (findings) => {
  for (const finding of findings) console.error(finding)
  console.log(`land: FAIL (${findings.length} finding` +
    `${findings.length === 1 ? "" : "s"})`)
  return 1
}

/** The one command that brings local main to the commit without losing
 * work: a fast-forward in the checkout that holds it, a guarded update of
 * the ref when none does and it can fast-forward, or a rebase. */
export const finishingCommand = ({ cwd, commit, holder }) => {
  if (holder !== undefined) {
    return `git -C ${quoted(holder)} merge --ff-only ${commit}`
  }
  const now = refOf(cwd, mainRef)
  return now !== undefined && isAncestor(cwd, now, commit)
    ? `git update-ref ${mainRef} ${commit} ${now}`
    : `git rebase ${commit} main`
}

/** Moves local main from `local` to the commit: a reason it could not,
 * or `undefined`. */
const moveLocal = (cwd, commit, local, holder) => {
  const now = refOf(cwd, mainRef)
  if (now !== local) {
    return `moved from ${local} to ${now} after the check`
  }
  if (holder !== undefined) {
    return gitSucceeds(holder, ["merge", "--ff-only", "--quiet", commit])
      ? undefined
      : `could not fast-forward in ${holder}`
  }
  return gitSucceeds(cwd, ["update-ref", mainRef, commit, local])
    ? undefined
    : "could not be updated"
}

/** Pushes with the lease; git's and the hook's output pass through. */
const push = (cwd, commit, fetched) =>
  spawnSync("git", ["push", "--quiet",
    `--force-with-lease=${mainRef}:${fetched}`, "origin",
    `${commit}:${mainRef}`], { cwd, stdio: ["ignore", "inherit", "inherit"] })
    .status === 0

/** Lands a commit; returns the exit status. */
export const land = async (cwd, environment, name) => {
  const commit = commitOf(cwd, name)
  if (commit === undefined) return fail([`${name} names no commit`])
  const { findings, found, fetched } =
    await checkMain({ cwd, environment, commit })
  for (const line of found) console.log(line)
  if (findings.length > 0) return fail(findings)
  const local = refOf(cwd, mainRef)
  if (local === undefined) return fail(["there is no local main"])
  if (!isAncestor(cwd, local, commit)) {
    return fail([`local main, ${local}, is not an ancestor of ${commit}`])
  }
  if (!push(cwd, commit, fetched)) {
    return fail([`the push of ${commit} to origin's main failed, ` +
      "so neither main moved"])
  }
  const holder = checkoutHolding(cwd, mainRef)
  const reason = moveLocal(cwd, commit, local, holder)
  if (reason === undefined) {
    console.log(`land: PASS (main is ${commit} on origin and here)`)
    return 0
  }
  console.error(`origin's main is ${commit}, but local main ${reason}`)
  console.error(`to finish, run: ` +
    finishingCommand({ cwd, commit, holder }))
  console.log("land: FAIL (local main did not follow)")
  return 1
}

if (import.meta.main) {
  if (process.argv.length !== 3) {
    console.error("usage: node scripts/land.mjs COMMIT")
    process.exit(2)
  }
  process.exit(await land(process.cwd(), process.env, process.argv[2]))
}
