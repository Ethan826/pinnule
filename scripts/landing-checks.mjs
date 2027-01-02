// The landing checks (CI-2), for scripts/land.mjs and .githooks/pre-push
// alike. Pinnule has one repository, a linear history and no reruns, and
// the checks refuse anything else without judging it: an origin with more
// than one fetch or push URL, or whose URL is not the GitHub repository
// whose runs are read, a hook given another URL to push to, a shallow
// clone, a grafts file, a merge commit among the commits checked, a run of
// ci.yml with a second attempt, and anything that cannot be read whole.
// Local replacement refs are not read (scripts/landing-git.mjs).
//
// For main (checkMain), four checks, each naming what it found:
//
// 1. Ancestry. origin's main is fetched now, and a failed fetch is a
//    refusal; the commit descends from it and is not it. The hook passes
//    the old hash git gave it, which must be the one fetched.
// 2. Denylist (scripts/landing-denylist.mjs), on the commit's tree and on
//    each commit beyond the fetched main.
// 3. CI (scripts/landing-ci.mjs).
// 4. Second reader (scripts/second-reader-note.mjs).
//
// For any other branch or a tag (checkBranch), check 2 alone, on every
// commit beyond origin/main as last fetched, the tip's files and the
// message of every tag object from the one pushed down to the commit, so a
// tag that points at another tag publishes no message unread; a stale
// origin/main only adds commits to read.
// One with no commit beyond origin/main passes once those pass (owner,
// 2027-01-01).
//
// Blind spots: the checks trust the workflow file in the commit, which the
// second reader sees in its diff; `git push --no-verify` skips the hook,
// and a clone without `core.hooksPath` has none; GitHub shows only the
// runs it still has; binary files are not searched; the coordinator writes
// the note, which cannot show that the reader was given everything.

import { existsSync } from "node:fs"
import { ciCheck } from "./landing-ci.mjs"
import { denylistCheck } from "./landing-denylist.mjs"
import {
  commitOf,
  commitsBeyond,
  fetchMain,
  graftsPath,
  isAncestor,
  isShallow,
  refOf,
  remoteUrls,
  tagChain,
} from "./landing-git.mjs"
import { githubOf } from "./landing-github.mjs"
import { secondReaderCheck } from "./second-reader-note.mjs"

const stopped = (findings) => ({ findings, found: [] })

/** A shallow clone and a grafts file, each of which changes the history
 * the checks would read. */
const historyFindings = (cwd) => {
  const grafts = graftsPath(cwd)
  return [
    ...(isShallow(cwd) ? ["the clone is shallow"] : []),
    ...(grafts === undefined
      ? ["git could not give the path of the grafts file"]
      : existsSync(grafts) ? [`the repository has a grafts file, ${grafts}`]
        : []),
  ]
}

/** The one fetch and the one push URL of origin: `{ fetch, push }`, or
 * `{ findings }`. git pushes to every push URL, so more than one is
 * refused. */
const originUrls = (cwd) => {
  const urls = remoteUrls(cwd, "origin")
  if (urls.fetch === undefined || urls.push === undefined) {
    return { findings: ["there is no remote origin"] }
  }
  const findings = Object.entries(urls)
    .filter(([, list]) => list.length !== 1)
    .map(([kind, list]) => `origin has ${list.length} ${kind} URLs, not one`)
  return findings.length > 0 ? { findings }
    : { fetch: urls.fetch[0], push: urls.push[0] }
}

const repositoryFindings = (cwd, github, destination) => {
  const { fetch, push, findings } = originUrls(cwd)
  if (findings !== undefined) return findings
  const expected = github.origins.join(" or ")
  return [
    ...(github.origins.includes(fetch) ? [] : [`origin's fetch URL ` +
      `is ${fetch}, not ${expected}`]),
    ...(github.origins.includes(push) ? [] : [`origin's push URL ` +
      `is ${push}, not ${expected}`]),
    ...(fetch === push ? [] : [`origin's fetch URL ` +
      `${fetch} and push URL ${push} differ`]),
    ...(destination === undefined || destination === push ? []
      : [`git pushes to ${destination}, not origin's push URL ${push}`]),
    ...historyFindings(cwd),
  ]
}

/** The commits beyond a base, refusing merges: `{ commits }` (full
 * hashes, newest first) or `{ findings }`. */
const linearCommits = (cwd, commit, base) => {
  const commits = commitsBeyond(cwd, commit, base)
  if (commits === undefined) {
    return { findings: [`the commits of ${commit} could not be read`] }
  }
  const merges = commits.filter((entry) => entry.parents.length > 1)
    .map((entry) => `${entry.hash} is a merge commit, and the history ` +
      "is linear")
  return merges.length > 0
    ? { findings: merges }
    : { commits: commits.map((entry) => entry.hash) }
}

const ancestryFindings = (cwd, commit, fetched, given) => {
  if (given !== undefined && given !== fetched) {
    return [`git gave ${given} as origin's main, but the fetch found ` +
      fetched]
  }
  if (commit === fetched) {
    return [`${commit} is origin's main already, so nothing lands`]
  }
  return isAncestor(cwd, fetched, commit)
    ? []
    : [`${commit} does not descend from origin's main, ${fetched}`]
}

/** The four checks on a commit (full hash) for main: `{ findings, found,
 * fetched }`. `given` is the old hash git gave the hook, if any, and
 * `destination` the URL git gave it, which must be origin's. */
export const checkMain = async ({ cwd, environment, commit, given,
  destination }) => {
  const { github, finding } = githubOf(environment)
  if (finding !== undefined) return stopped([finding])
  const repository = repositoryFindings(cwd, github, destination)
  if (repository.length > 0) return stopped(repository)
  const fetched = fetchMain(cwd)
  if (fetched === undefined) {
    return stopped(["could not fetch main from origin"])
  }
  const ancestry = ancestryFindings(cwd, commit, fetched, given)
  if (ancestry.length > 0) return stopped(ancestry)
  const { commits, findings } = linearCommits(cwd, commit, fetched)
  if (findings !== undefined) return stopped(findings)
  const checks = [
    denylistCheck({ cwd, tip: commit, commits, needsMessage: true }),
    await ciCheck({ github, commit, environment }),
    secondReaderCheck({ cwd, commit }),
  ]
  return {
    findings: checks.flatMap((check) => check.findings),
    found: [`ancestry: ${commit} descends from origin's main, ${fetched}`,
      ...checks.flatMap((check) => check.found)],
    fetched,
  }
}

/** Check 2 alone on what a branch or tag publishes (an object name):
 * `{ findings, found }`. Every tag object on the way to the commit has its
 * message read. With no commit beyond origin/main, the tip's files and
 * those messages are still read. */
export const checkBranch = ({ cwd, name }) => {
  const history = historyFindings(cwd)
  if (history.length > 0) return stopped(history)
  const commit = commitOf(cwd, name)
  if (commit === undefined) return stopped([`${name} is no commit`])
  const tags = tagChain(cwd, name)
  if (tags === undefined) {
    return stopped([`the tags that ${name} points through could not be read`])
  }
  const base = refOf(cwd, "refs/remotes/origin/main")
  const { commits, findings } = linearCommits(cwd, commit, base)
  if (findings !== undefined) return stopped(findings)
  return denylistCheck({ cwd, tip: commit, commits, tags,
    needsMessage: false })
}
