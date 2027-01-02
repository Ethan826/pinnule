// GitHub for the landing checks (CI-2): which repository is Pinnule's,
// and its answers read whole. An answer GitHub did not give with status
// 200, one that is not JSON, not a page of the list asked for, or whose
// pages together hold more or fewer items than its `total_count`, is a
// refusal by name. Every page is read until `total_count` items are in
// hand (GitHub's REST API, "Workflow runs" and "Workflow jobs").
//
// The environment variable PINNULE_GITHUB, when set, replaces the real
// repository: JSON `{ "api": <base of the REST API for the repository>,
// "origins": [<each URL origin may have>] }`. The tests set it, to read
// saved answers in place of GitHub's and to use a local remote. A token
// in GITHUB_TOKEN, when set, is sent with each request.
//
// Blind spots: anyone who sets PINNULE_GITHUB chooses the answers, as
// `git push --no-verify` skips the hook; GitHub shows only the runs it
// still has, so a deleted run, or one that starts after the check, is not
// seen.

const realRepository = "Ethan826/pinnule"

/** The environment variable that replaces the real repository. */
export const githubVariable = "PINNULE_GITHUB"

/** The real repository: its API and every URL origin may have. */
export const realGithub = {
  api: `https://api.github.com/repos/${realRepository}`,
  origins: [
    `https://github.com/${realRepository}.git`,
    `https://github.com/${realRepository}`,
    `git@github.com:${realRepository}.git`,
    `ssh://git@github.com/${realRepository}.git`,
  ],
}

const isText = (value) => typeof value === "string" && value !== ""

/** The repository to use, from the environment: `{ github }`, or
 * `{ finding }` when the variable does not give one. */
export const githubOf = (environment) => {
  const text = environment[githubVariable]
  if (text === undefined) return { github: realGithub }
  const refused = { finding: `${githubVariable} is not JSON with an api ` +
    "and a list of origins" }
  try {
    const github = JSON.parse(text)
    return isText(github?.api) && Array.isArray(github.origins) &&
      github.origins.length > 0 && github.origins.every(isText)
      ? { github }
      : refused
  } catch {
    return refused
  }
}

const headersOf = (environment) => ({
  Accept: "application/vnd.github+json",
  "X-GitHub-Api-Version": "2022-11-28",
  "User-Agent": "pinnule-landing",
  ...(isText(environment.GITHUB_TOKEN)
    ? { Authorization: `Bearer ${environment.GITHUB_TOKEN}` }
    : {}),
})

/** One answer: `{ body }`, or `{ finding }`. */
const answerOf = async (github, path, environment) => {
  let response
  try {
    response = await fetch(`${github.api}${path}`,
      { headers: headersOf(environment) })
  } catch {
    return { finding: `GitHub could not be reached for ${path}` }
  }
  const text = await response.text()
  if (response.status !== 200) {
    return { finding: `GitHub answered ${response.status} for ${path}` }
  }
  try {
    return { body: JSON.parse(text) }
  } catch {
    return { finding: `GitHub's answer for ${path} is not JSON` }
  }
}

const isPage = (body, key) =>
  typeof body === "object" && body !== null &&
  Number.isSafeInteger(body.total_count) && body.total_count >= 0 &&
  Array.isArray(body[key])

const pageSize = 100

/** Every item of a list GitHub gives in pages: `{ items }`, or
 * `{ finding }`. `path` holds a query already. */
export const readAll = async (github, path, key, environment) => {
  const items = []
  for (let page = 1; ; page += 1) {
    const pagePath = `${path}&per_page=${pageSize}&page=${page}`
    const { body, finding } = await answerOf(github, pagePath, environment)
    if (finding !== undefined) return { finding }
    if (!isPage(body, key)) {
      return { finding: `GitHub's answer for ${pagePath} is not a page ` +
        `of ${key} with a total_count` }
    }
    items.push(...body[key])
    const total = body.total_count
    if (items.length === total) return { items }
    if (items.length > total || body[key].length === 0) {
      return { finding: `GitHub's answers for ${path} hold ` +
        `${items.length} ${key}, not the total_count ${total}` }
    }
  }
}
