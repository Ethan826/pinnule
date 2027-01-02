// Tests for GitHub's answers in the landing (CI-2;
// scripts/landing-github.mjs), through check 3. Every page is read until
// total_count items are in hand, for runs and for jobs; answers that hold
// fewer or more than total_count, repeat an id across pages, change the
// total_count between pages, hold an item with no id, that GitHub did not
// give with status 200, that are cut off in their body, not JSON, not a
// page, or hold a run or a job that cannot be read, are refusals by name.
// PINNULE_GITHUB that does not give a repository, whose api is not on
// http://127.0.0.1 or that names an origin on GitHub, is refused, and
// GITHUB_TOKEN is never sent to it.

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

  it("refuses a run repeated on the next page", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(1, commit), run(2, commit)])
    for (const page of [1, 2]) {
      answer(world, pagePath(runsPath(commit), page),
        { total_count: 2, workflow_runs: [run(1, commit)] })
    }
    assert.deepEqual(await findingsFor(commit), [`GitHub's answers for ` +
      `${runsPath(commit)} hold the id 1 more than once`])
  })

  it("refuses a total_count that changes between pages", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(1, commit), run(2, commit)])
    answer(world, pagePath(runsPath(commit)),
      { total_count: 3, workflow_runs: [run(1, commit)] })
    answer(world, pagePath(runsPath(commit), 2),
      { total_count: 2, workflow_runs: [run(2, commit)] })
    assert.deepEqual(await findingsFor(commit), [`GitHub's answers for ` +
      `${runsPath(commit)} give the total_count 3, then 2`])
  })

  it("refuses a job repeated on the next page", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(5, commit)])
    const jobs = greenJobs()
    answer(world, pagePath(jobsPath(5)),
      { total_count: 7, jobs: jobs.slice(0, 6) })
    answer(world, pagePath(jobsPath(5), 2),
      { total_count: 7, jobs: [jobs[0]] })
    assert.deepEqual(await findingsFor(commit), [`GitHub's answers for ` +
      `${jobsPath(5)} hold the id ${jobs[0].id} more than once`])
  })

  it("refuses a run or a job with no id", async () => {
    const commit = newCommit()
    const { id: _, ...partial } = run(1, commit)
    answer(world, pagePath(runsPath(commit)),
      { total_count: 1, workflow_runs: [partial] })
    assert.deepEqual(await findingsFor(commit), [`GitHub's answers for ` +
      `${runsPath(commit)} hold one of workflow_runs with no id`])
    const other = newCommit()
    answerRuns(world, other, [run(6, other)])
    const { id: __, ...check } = greenJobs()[0]
    answer(world, pagePath(jobsPath(6)), { total_count: 1, jobs: [check] })
    assert.deepEqual(await findingsFor(other), [`GitHub's answers for ` +
      `${jobsPath(6)} hold one of jobs with no id`])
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
      { total_count: 1, jobs: [{ id: 1, name: "check" }] })
    assert.deepEqual(await findingsFor(commit), [`GitHub's answers for ` +
      `${jobsPath(4)} hold a job that cannot be read`])
  })

  it("refuses a missing answer as GitHub's 404", async () => {
    const commit = newCommit()
    assert.deepEqual(await findingsFor(commit),
      [`GitHub answered 404 for ${pagePath(runsPath(commit))}`])
  })

  it("refuses an answer cut off in its body", async () => {
    const commit = newCommit()
    answer(world, pagePath(runsPath(commit)),
      { total_count: 1, workflow_runs: [run(1, commit)] }, 200, true)
    assert.deepEqual(await findingsFor(commit),
      [`GitHub's answer for ${pagePath(runsPath(commit))} was cut off`])
  })
})

describe("PINNULE_GITHUB", () => {
  it("gives the real repository when unset", () => {
    assert.deepEqual(githubOf({}), { github: realGithub })
  })

  it("refuses an api that is not on http://127.0.0.1", () => {
    const { origins } = JSON.parse(world.env[githubVariable])
    for (const api of [realGithub.api, "http://localhost:1/repos",
      "https://127.0.0.1:1/repos", "not a url"]) {
      const text = JSON.stringify({ api, origins })
      assert.deepEqual(githubOf({ [githubVariable]: text }), { finding:
        `${githubVariable}'s api ${api} is not on http://127.0.0.1` }, api)
    }
  })

  it("refuses an origin on GitHub, the real ones included", () => {
    const { api } = JSON.parse(world.env[githubVariable])
    const others = ["https://github.com/Someone/pinnule.git",
      "git@GITHUB.COM:ethan826/Pinnule.git"]
    for (const origin of [...realGithub.origins, ...others]) {
      const text = JSON.stringify({ api, origins: ["/local.git", origin] })
      assert.deepEqual(githubOf({ [githubVariable]: text }), { finding:
        `${githubVariable} gives ${origin}, on GitHub, as an origin` },
      origin)
    }
  })

  it("sends GITHUB_TOKEN to no API but the real one", async () => {
    const commit = newCommit()
    answerRuns(world, commit, [run(7, commit)])
    world.authorizations.length = 0
    const environment = { ...world.env, GITHUB_TOKEN: "a-token" }
    const { github } = githubOf(environment)
    const { findings } = await ciCheck({ github, commit, environment })
    assert.deepEqual(findings, [])
    assert.deepEqual(world.authorizations, [undefined, undefined])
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
