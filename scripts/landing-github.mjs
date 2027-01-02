// GitHub for the landing checks (CI-2): which repository is Pinnule's,
// and its answers read whole. An answer GitHub did not give with status
// 200, one cut off in its body, one that is not JSON, not a page of the
// list asked for, a page whose total_count differs from the first page's,
// an item with no id or an id given twice, or pages that together hold
// more or fewer items than the total_count, is a refusal by name. Every
// page is read until total_count items are in hand (GitHub's REST API,
// "Workflow runs" and "Workflow jobs").
//
// The environment variable PINNULE_GITHUB, when set, replaces the real
// repository for the tests: JSON `{ "api": <base of the REST API for the
// repository>, "origins": [<each URL origin may have>] }`, so that they
// read saved answers and use a local remote. It is refused when its api is
// not on http://127.0.0.1, or when any of its origins is one of the real
// URLs or names github.com. A token in GITHUB_TOKEN is sent to the real API
// alone.
//
// Blind spots: whoever sets PINNULE_GITHUB chooses the answers for a
// repository that is not GitHub's. An origin that reaches GitHub without
// naming it, such as an SSH host alias (`gh:<owner>/<repository>.git` with
// an entry in ~/.ssh/config), passes that refusal, so the real repository
// can still be paired with other answers. GitHub shows only the runs it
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

const parsedJson = (text) => {
  try {
    return JSON.parse(text)
  } catch {
    return undefined
  }
}

const isLocal = (api) => {
  const url = URL.parse(api)
  return url !== null && url.protocol === "http:" &&
    url.hostname === "127.0.0.1"
}

/** Findings about a substitute for the real repository: it serves the
 * tests alone. */
const substituteFindings = (github) => [
  ...(isLocal(github.api) ? [] : [`${githubVariable}'s api ${github.api} ` +
    "is not on http://127.0.0.1"]),
  ...github.origins.filter((origin) => realGithub.origins.includes(origin) ||
    /github\.com/i.test(origin))
    .map((origin) => `${githubVariable} gives ${origin}, on GitHub, as ` +
      "an origin"),
]

/** The repository to use, from the environment: `{ github }`, or
 * `{ finding }` when the variable does not give one the tests may use. */
export const githubOf = (environment) => {
  const text = environment[githubVariable]
  if (text === undefined) return { github: realGithub }
  const github = parsedJson(text)
  if (!(isText(github?.api) && Array.isArray(github.origins) &&
    github.origins.length > 0 && github.origins.every(isText))) {
    return { finding: `${githubVariable} is not JSON with an api ` +
      "and a list of origins" }
  }
  const findings = substituteFindings(github)
  return findings.length > 0 ? { finding: findings.join("; ") }
    : { github }
}

const headersOf = (github, environment) => ({
  Accept: "application/vnd.github+json",
  "X-GitHub-Api-Version": "2022-11-28",
  "User-Agent": "pinnule-landing",
  ...(github === realGithub && isText(environment.GITHUB_TOKEN)
    ? { Authorization: `Bearer ${environment.GITHUB_TOKEN}` }
    : {}),
})

/** One answer: `{ body }`, or `{ finding }`. */
const answerOf = async (github, path, environment) => {
  let response
  let text
  try {
    response = await fetch(`${github.api}${path}`,
      { headers: headersOf(github, environment) })
  } catch {
    return { finding: `GitHub could not be reached for ${path}` }
  }
  try {
    text = await response.text()
  } catch {
    return { finding: `GitHub's answer for ${path} was cut off` }
  }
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
  const ids = new Set()
  let total
  for (let page = 1; ; page += 1) {
    const pagePath = `${path}&per_page=${pageSize}&page=${page}`
    const { body, finding } = await answerOf(github, pagePath, environment)
    if (finding !== undefined) return { finding }
    if (!isPage(body, key)) {
      return { finding: `GitHub's answer for ${pagePath} is not a page ` +
        `of ${key} with a total_count` }
    }
    total ??= body.total_count
    if (body.total_count !== total) {
      return { finding: `GitHub's answers for ${path} give the ` +
        `total_count ${total}, then ${body.total_count}` }
    }
    for (const item of body[key]) {
      const id = item?.id
      if (!Number.isSafeInteger(id)) {
        return { finding: `GitHub's answers for ${path} hold one of ${key} ` +
          "with no id" }
      }
      if (ids.has(id)) {
        return { finding: `GitHub's answers for ${path} hold the id ${id} ` +
          "more than once" }
      }
      ids.add(id)
      items.push(item)
    }
    if (items.length === total) return { items }
    if (items.length > total || body[key].length === 0) {
      return { finding: `GitHub's answers for ${path} hold ` +
        `${items.length} ${key}, not the total_count ${total}` }
    }
  }
}
