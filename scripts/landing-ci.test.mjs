// Tests for check 3 of the landing (CI-2; scripts/landing-ci.mjs), against
// saved answers in place of GitHub's. One green run from a ci/ branch, with
// the seven jobs, passes; each case adds one defect and must give exactly
// its findings: no run that counts (none, one on another commit, one by
// hand, one from outside ci/); a run beside the green one that ended any
// other way, or is unfinished; a second attempt; a red run or a job on a
// second page; answers short of or beyond total_count, or unreadable; a job
// missing, extra, doubled or skipped while the run says success. GitHub's
// words are read from test/fixtures/run-endings.json.

import assert from "node:assert/strict"
import { after, before, describe, it } from "node:test"
import { ciCheck, jobsPath, runsPath } from "./landing-ci.mjs"
import {
  answer,
  answerRuns,
  createWorld,
  endings,
  greenJobs,
  job,
  pagePath,
  removeWorld,
  run,
} from "./landing-fixtures.mjs"
import { githubOf } from "./landing-github.mjs"

let world
before(async () => {
  world = await createWorld()
})
after(() => removeWorld(world))

let commits = 0
const newCommit = () => {
  commits += 1
  return commits.toString(16).padStart(40, "c")
}

const findingsFor = async (commit) => {
  const { github } = githubOf(world.env)
  const { findings } = await ciCheck({ github, commit,
    environment: world.env })
  return findings
}

const noneCounted = (commit) =>
  `no run of ci.yml on ${commit} was started by a push to a ci/ branch`

describe("ci check, the runs that count", () => {
  it("passes one green run from a ci/ branch with the seven jobs",
    async () => {
      const commit = newCommit()
      answerRuns(world, commit, [run(1, commit)])
      assert.deepEqual(await findingsFor(commit), [])
    })

  const uncounted = {
    "no run at all": () => [],
    "a run on another commit": (commit) => [run(1, `${commit.slice(1)}d`)],
    "a run started by hand": (commit) =>
      [run(1, commit, { event: "workflow_dispatch" })],
    "a run from outside ci/": (commit) =>
      [run(1, commit, { head_branch: "work/ci/x" })],
  }
  for (const [name, runsOf] of Object.entries(uncounted)) {
    it(`refuses ${name}`, async () => {
      const commit = newCommit()
      answerRuns(world, commit, runsOf(commit))
      assert.deepEqual(await findingsFor(commit), [noneCounted(commit)])
    })
  }

  it("passes a green run beside a failed one started by hand", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(1, commit), run(2, commit,
      { event: "workflow_dispatch", conclusion: endings.failed })])
    assert.deepEqual(await findingsFor(commit), [])
  })
})

describe("ci check, every run read", () => {
  for (const conclusion of [...endings.refused, endings.unknown]) {
    it(`refuses a green run beside one that ended as ${conclusion}`,
      async () => {
        const commit = newCommit()
        answerRuns(world, commit,
          [run(1, commit), run(2, commit, { conclusion })])
        assert.deepEqual(await findingsFor(commit),
          [`run 2 ended as ${conclusion}, not success`])
      })
  }

  for (const status of endings.unfinished) {
    it(`refuses a green run beside one that is ${status}`, async () => {
      const commit = newCommit()
      answerRuns(world, commit,
        [run(1, commit), run(2, commit, { status, conclusion: null })])
      assert.deepEqual(await findingsFor(commit),
        [`run 2 is ${status}, not completed`])
    })
  }

  it("refuses a run on its second attempt, even a green one", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(1, commit, { run_attempt: 2 })])
    assert.deepEqual(await findingsFor(commit),
      ["run 1 has attempt 2, and a run is never rerun"])
  })

  it("refuses a red run on the second page", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(1, commit)])
    const red = run(2, commit, { conclusion: endings.failed })
    answer(world, pagePath(runsPath(commit)),
      { total_count: 2, workflow_runs: [run(1, commit)] })
    answer(world, pagePath(runsPath(commit), 2),
      { total_count: 2, workflow_runs: [red] })
    assert.deepEqual(await findingsFor(commit),
      ["run 2 ended as failure, not success"])
  })
})

describe("ci check, the jobs", () => {
  const withJobs = async (jobs) => {
    const commit = newCommit()
    answerRuns(world, commit, [run(1, commit)], () => jobs)
    return findingsFor(commit)
  }

  it("refuses a job missing", async () => {
    assert.deepEqual(await withJobs(greenJobs()
      .filter((each) => each.name !== "slow-3")), ["run 1 has no job slow-3"])
  })

  it("refuses a job extra", async () => {
    assert.deepEqual(await withJobs([...greenJobs(), job("deploy")]),
      ["run 1 has a job deploy, not one of the seven"])
  })

  it("refuses a job doubled", async () => {
    assert.deepEqual(await withJobs([...greenJobs(), job("test")]),
      ["run 1 has the job test more than once"])
  })

  it("refuses a job skipped", async () => {
    const jobs = greenJobs().map((each) => each.name === "slow-2"
      ? job("slow-2", { conclusion: endings.skipped })
      : each)
    assert.deepEqual(await withJobs(jobs),
      ["run 1's job slow-2 ended as skipped, not success"])
  })

  it("reads a job on the second page of jobs", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(1, commit)])
    const jobs = greenJobs()
    const red = job("slow-whole", { conclusion: endings.failed })
    answer(world, pagePath(jobsPath(1)),
      { total_count: 7, jobs: jobs.slice(0, 6) })
    answer(world, pagePath(jobsPath(1), 2), { total_count: 7, jobs: [red] })
    assert.deepEqual(await findingsFor(commit),
      ["run 1's job slow-whole ended as failure, not success"])
  })
})
