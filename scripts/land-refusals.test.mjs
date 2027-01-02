// Tests for scripts/land.mjs (CI-2), part three: refusals. From a commit
// that meets the four checks, each case breaks one condition and must be
// refused with exactly its findings, with neither main moved: each check
// alone, a failed fetch (a cached origin/main is not trusted), and each
// case refused outright (another origin, fetch and push URLs that differ,
// a second fetch or push URL, a shallow clone, a grafts file, a merge
// commit whose own content holds denylisted text).

import assert from "node:assert/strict"
import { mkdirSync, renameSync, writeFileSync } from "node:fs"
import { dirname, join } from "node:path"
import { after, describe, it } from "node:test"
import {
  answerRuns,
  commitWith,
  createWorld,
  forbidden,
  gitIn,
  mains,
  prepare,
  push,
  readyCommit,
  removeWorld,
  script,
} from "./landing-fixtures.mjs"
import { notesRef } from "./second-reader-note.mjs"

const worlds = []
after(() => worlds.forEach(removeWorld))

const newWorld = async () => {
  const world = await createWorld()
  worlds.push(world)
  return world
}

/** Lands a commit, requires exactly these findings, and that neither main
 * moved from where it was before. */
const assertRefused = async (world, commit, findings) => {
  const before = mains(world)
  const result = await script(world, "land.mjs", [commit])
  assert.equal(result.status, 1, result.stdout)
  assert.deepEqual(result.errors, findings)
  assert.ok(result.stdout.split("\n").includes(`land: FAIL (` +
    `${findings.length} finding${findings.length === 1 ? "" : "s"})`))
  assert.deepEqual(mains(world), before)
}

describe("land, each check broken alone", () => {
  it("refuses a commit that does not descend from origin's main",
    async () => {
      const world = await newWorld()
      const commit = await readyCommit(world)
      const other = commitWith(world, world.base,
        { "docs/other.md": "Other.\n" }, "Other\n")
      const sent = await push(world, ["--quiet", "--no-verify", "origin",
        `${other}:refs/heads/main`])
      assert.equal(sent.status, 0, sent.stderr)
      await assertRefused(world, commit,
        [`${commit} does not descend from origin's main, ${other}`])
    })

  it("refuses origin's main itself, since nothing lands", async () => {
    const world = await newWorld()
    await assertRefused(world, world.base,
      [`${world.base} is origin's main already, so nothing lands`])
  })

  it("refuses when the fetch fails, whatever origin/main holds",
    async () => {
      const world = await newWorld()
      const commit = await readyCommit(world)
      const away = `${world.remote}.away`
      renameSync(world.remote, away)
      try {
        const result = await script(world, "land.mjs", [commit])
        assert.equal(result.status, 1)
        assert.deepEqual(result.errors, ["could not fetch main from origin"])
      } finally {
        renameSync(away, world.remote)
      }
      assert.deepEqual(mains(world), { origin: world.base, local: world.base })
    })

  it("refuses denylisted text in the commit", async () => {
    const world = await newWorld()
    const commit = await prepare(world, commitWith(world, world.base,
      { "README.md": `A ${forbidden}.\n` }, "A change\n"))
    await assertRefused(world, commit,
      [`denylisted text at ${commit}:README.md:1`])
  })

  it("refuses a commit with no run from a ci/ branch", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    answerRuns(world, commit, [])
    await assertRefused(world, commit, [`no run of ci.yml on ${commit} ` +
      "was started by a push to a ci/ branch"])
  })

  it("refuses a commit with no verdict recorded", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    gitIn(world, world.clone, ["notes", `--ref=${notesRef}`, "remove",
      commit])
    await assertRefused(world, commit,
      [`no verdict is recorded for ${commit} under ${notesRef}`])
  })
})

describe("land, cases refused outright", () => {
  it("refuses an origin that is not the repository whose runs are read",
    async () => {
      const world = await newWorld()
      const commit = await readyCommit(world)
      const elsewhere = join(world.root, "elsewhere.git")
      gitIn(world, world.clone, ["remote", "set-url", "origin", elsewhere])
      await assertRefused(world, commit, [
        `origin's fetch URL is ${elsewhere}, not ${world.remote}`,
        `origin's push URL is ${elsewhere}, not ${world.remote}`,
      ])
    })

  it("refuses an origin whose fetch and push URLs differ", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    const elsewhere = join(world.root, "elsewhere.git")
    gitIn(world, world.clone, ["remote", "set-url", "--push", "origin",
      elsewhere])
    await assertRefused(world, commit, [
      `origin's push URL is ${elsewhere}, not ${world.remote}`,
      `origin's fetch URL ${world.remote} and push URL ${elsewhere} differ`,
    ])
  })

  it("refuses an origin with a second fetch or push URL", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    const elsewhere = join(world.root, "elsewhere.git")
    gitIn(world, world.clone, ["remote", "set-url", "--add", "origin",
      elsewhere])
    await assertRefused(world, commit, ["origin has 2 fetch URLs, not one",
      "origin has 2 push URLs, not one"])
    gitIn(world, world.clone, ["remote", "set-url", "--delete", "origin",
      elsewhere])
    for (const url of [world.remote, elsewhere]) {
      gitIn(world, world.clone, ["remote", "set-url", "--add", "--push",
        "origin", url])
    }
    await assertRefused(world, commit, ["origin has 2 push URLs, not one"])
  })

  it("refuses a shallow clone", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    writeFileSync(join(world.clone, ".git/shallow"), `${world.base}\n`)
    await assertRefused(world, commit, ["the clone is shallow"])
  })

  it("refuses a repository with a grafts file", async () => {
    const world = await newWorld()
    const commit = await readyCommit(world)
    const grafts = join(world.clone, ".git/info/grafts")
    mkdirSync(dirname(grafts), { recursive: true })
    writeFileSync(grafts, `${commit}\n`)
    await assertRefused(world, commit,
      [`the repository has a grafts file, ${grafts}`])
  })

  it("refuses a merge commit, whatever its own content", async () => {
    const world = await newWorld()
    const left = commitWith(world, world.base,
      { "docs/left.md": "Left.\n" }, "Left\n")
    const right = commitWith(world, world.base,
      { "docs/right.md": "Right.\n" }, "Right\n")
    const merge = await prepare(world, commitWith(world, [left, right],
      { "docs/right.md": "Right.\n", "docs/merge.md": `${forbidden}\n` },
      "Merge\n"))
    await assertRefused(world, merge,
      [`${merge} is a merge commit, and the history is linear`])
  })
})
