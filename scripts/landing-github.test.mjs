// Tests for GitHub's answers in the landing (CI-2;
// scripts/landing-github.mjs), through check 3. Every page is read until
// total_count items are in hand, for runs and for jobs; answers that hold
// fewer or more than total_count, that GitHub did not give with status 200,
// that are not JSON, not a page, or hold a run or a job that cannot be
// read, are refusals by name. PINNULE_GITHUB that does not give a
// repository is refused.

import assert from "node:assert/strict"
import { after, before, describe, it } from "node:test"
import { ciCheck, jobsPath, runsPath } from "./landing-ci.mjs"
import {
  answer,
  answerRuns,
  createWorld,
  greenJobs,
  pagePath,
  removeWorld,
  run,
} from "./landing-fixtures.mjs"
import { githubOf, githubVariable, realGithub } from "./landing-github.mjs"

let world
before(async () => {
  world = await createWorld()
})
after(() => removeWorld(world))

let commits = 0
const newCommit = () => {
  commits += 1
  return commits.toString(16).padStart(40, "e")
}

const findingsFor = async (commit) => {
  const { github } = githubOf(world.env)
  const { findings } = await ciCheck({ github, commit,
    environment: world.env })
  return findings
}

describe("GitHub's answers, pages", () => {
  it("passes runs and jobs given one to a page", async () => {
    const commit = newCommit()
    const runs = [run(1, commit), run(2, commit)]
    runs.forEach((each, index) => answer(world,
      pagePath(runsPath(commit), index + 1),
      { total_count: 2, workflow_runs: [each] }))
    for (const id of [1, 2]) {
      greenJobs().forEach((each, index) => answer(world,
        pagePath(jobsPath(id), index + 1), { total_count: 7, jobs: [each] }))
    }
    assert.deepEqual(await findingsFor(commit), [])
  })

  it("refuses runs short of total_count", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(1, commit)])
    answer(world, pagePath(runsPath(commit)),
      { total_count: 2, workflow_runs: [run(1, commit)] })
    answer(world, pagePath(runsPath(commit), 2),
      { total_count: 2, workflow_runs: [] })
    assert.deepEqual(await findingsFor(commit), [`GitHub's answers for ` +
      `${runsPath(commit)} hold 1 workflow_runs, not the total_count 2`])
  })

  it("refuses runs beyond total_count", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(1, commit)])
    answer(world, pagePath(runsPath(commit)),
      { total_count: 1, workflow_runs: [run(1, commit), run(2, commit)] })
    assert.deepEqual(await findingsFor(commit), [`GitHub's answers for ` +
      `${runsPath(commit)} hold 2 workflow_runs, not the total_count 1`])
  })

  it("refuses jobs short of total_count", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(3, commit)])
    answer(world, pagePath(jobsPath(3)),
      { total_count: 8, jobs: greenJobs() })
    answer(world, pagePath(jobsPath(3), 2), { total_count: 8, jobs: [] })
    assert.deepEqual(await findingsFor(commit), [`GitHub's answers for ` +
      `${jobsPath(3)} hold 7 jobs, not the total_count 8`])
  })
})

describe("GitHub's answers, unreadable", () => {
  const withRunsAnswer = async (body, status) => {
    const commit = newCommit()
    answer(world, pagePath(runsPath(commit)), body, status)
    return { commit, findings: await findingsFor(commit) }
  }

  it("refuses an answer with a status other than 200", async () => {
    const { commit, findings } = await withRunsAnswer("{}", 500)
    assert.deepEqual(findings,
      [`GitHub answered 500 for ${pagePath(runsPath(commit))}`])
  })

  it("refuses an answer that is not JSON", async () => {
    const { commit, findings } = await withRunsAnswer("{\"total_count\":")
    assert.deepEqual(findings,
      [`GitHub's answer for ${pagePath(runsPath(commit))} is not JSON`])
  })

  it("refuses an answer that is not a page", async () => {
    const { commit, findings } =
      await withRunsAnswer({ workflow_runs: [] })
    assert.deepEqual(findings, [`GitHub's answer for ` +
      `${pagePath(runsPath(commit))} is not a page of workflow_runs with ` +
      "a total_count"])
  })

  it("refuses a run that cannot be read", async () => {
    const commit = newCommit()
    const { run_attempt: _, ...partial } = run(1, commit)
    answer(world, pagePath(runsPath(commit)),
      { total_count: 1, workflow_runs: [partial] })
    assert.deepEqual(await findingsFor(commit), [`GitHub's answers for ` +
      `${runsPath(commit)} hold a run that cannot be read`])
  })

  it("refuses a job that cannot be read", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(4, commit)])
    answer(world, pagePath(jobsPath(4)),
      { total_count: 1, jobs: [{ name: "check" }] })
    assert.deepEqual(await findingsFor(commit), [`GitHub's answers for ` +
      `${jobsPath(4)} hold a job that cannot be read`])
  })

  it("refuses a missing answer as GitHub's 404", async () => {
    const commit = newCommit()
    assert.deepEqual(await findingsFor(commit),
      [`GitHub answered 404 for ${pagePath(runsPath(commit))}`])
  })
})

describe("PINNULE_GITHUB", () => {
  it("gives the real repository when unset", () => {
    assert.deepEqual(githubOf({}), { github: realGithub })
  })

  it("refuses a value that gives no repository", () => {
    const refused = { finding: `${githubVariable} is not JSON with an api ` +
      "and a list of origins" }
    for (const text of ["not json", "{}", "{\"api\":\"x\",\"origins\":[]}",
      "{\"api\":\"x\",\"origins\":[\"\"]}", "null"]) {
      assert.deepEqual(githubOf({ [githubVariable]: text }), refused, text)
    }
  })
})
