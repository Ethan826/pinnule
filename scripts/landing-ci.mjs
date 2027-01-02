// Check 3 of the landing (CI-2): CI passed on this same commit. Of the
// runs of ci.yml whose head is the commit, those that a push to a `ci/`
// branch started count, and there is at least one. Every one that counts
// has completed with `success` on its first attempt, with exactly the
// seven jobs of CI-1, each once, each completed with `success`. Any other
// ending refuses the commit, whatever GitHub calls it, and so does a run
// still going; GitHub's words for these are in test/fixtures/, since the
// spelling gate refuses one of them. A run of ci.yml on the commit with
// more than one attempt is refused whoever started it, since a run is
// never rerun (AGENTS.md).
//
// Blind spots: the checks trust the workflow file in the commit, whose
// diff the second reader sees; GitHub shows only the runs it still has,
// so a deleted run, or one that starts after the check, is not seen.

import { readAll } from "./landing-github.mjs"

/** The jobs of ci.yml (CI-1). */
export const ciJobs = ["check", "test", "slow-1", "slow-2", "slow-3",
  "slow-4", "slow-whole"]

/** Where GitHub lists the runs of ci.yml on a commit. */
export const runsPath = (commit) =>
  `/actions/workflows/ci.yml/runs?head_sha=${commit}`

/** Where GitHub lists a run's jobs, of every attempt. */
export const jobsPath = (id) => `/actions/runs/${id}/jobs?filter=all`

const isText = (value) => typeof value === "string"

const isRun = (run) =>
  typeof run === "object" && run !== null && Number.isSafeInteger(run.id) &&
  isText(run.head_sha) && isText(run.event) && isText(run.status) &&
  (run.head_branch === null || isText(run.head_branch)) &&
  (run.conclusion === null || isText(run.conclusion)) &&
  Number.isSafeInteger(run.run_attempt)

const isJob = (job) =>
  typeof job === "object" && job !== null && isText(job.name) &&
  isText(job.status) && (job.conclusion === null || isText(job.conclusion))

const counts = (run) =>
  run.event === "push" && isText(run.head_branch) &&
  run.head_branch.startsWith("ci/")

const endingFindings = (subject, item) => {
  if (item.status !== "completed") {
    return [`${subject} is ${item.status}, not completed`]
  }
  return item.conclusion === "success"
    ? []
    : [`${subject} ended as ${item.conclusion}, not success`]
}

const jobFindings = (id, jobs) => {
  const names = jobs.map((job) => job.name)
  return [
    ...ciJobs.filter((name) => !names.includes(name))
      .map((name) => `run ${id} has no job ${name}`),
    ...[...new Set(names)].filter((name) => !ciJobs.includes(name))
      .map((name) => `run ${id} has a job ${name}, not one of the seven`),
    ...[...new Set(names)]
      .filter((name) => names.indexOf(name) !== names.lastIndexOf(name))
      .map((name) => `run ${id} has the job ${name} more than once`),
    ...jobs.flatMap((job) => endingFindings(`run ${id}'s job ${job.name}`,
      job)),
  ]
}

const runFindings = async (github, run, environment) => {
  const ending = endingFindings(`run ${run.id}`, run)
  if (ending.length > 0) return ending
  const path = jobsPath(run.id)
  const { items, finding } = await readAll(github, path, "jobs", environment)
  if (finding !== undefined) return [finding]
  if (!items.every(isJob)) {
    return [`GitHub's answers for ${path} hold a job that cannot be read`]
  }
  return jobFindings(run.id, items)
}

/** Check 3 for a commit (full hash): `{ findings, found }`. */
export const ciCheck = async ({ github, commit, environment }) => {
  const path = runsPath(commit)
  const { items, finding } = await readAll(github, path, "workflow_runs",
    environment)
  if (finding !== undefined) return { findings: [finding], found: [] }
  if (!items.every(isRun)) {
    return { findings: [`GitHub's answers for ${path} hold a run that ` +
      "cannot be read"], found: [] }
  }
  const onCommit = items.filter((run) => run.head_sha === commit)
  const counted = onCommit.filter(counts)
  const attempts = onCommit.filter((run) => run.run_attempt !== 1)
    .map((run) => `run ${run.id} has attempt ${run.run_attempt}, ` +
      "and a run is never rerun")
  const none = counted.length === 0
    ? [`no run of ci.yml on ${commit} was started by a push to a ci/ branch`]
    : []
  const perRun = []
  for (const run of counted) {
    perRun.push(...await runFindings(github, run, environment))
  }
  return {
    findings: [...attempts, ...none, ...perRun],
    found: [`ci: ${counted.length} runs of ci.yml on ${commit} from ci/ ` +
      `branches, and ${onCommit.length - counted.length} others not counted`],
  }
}
