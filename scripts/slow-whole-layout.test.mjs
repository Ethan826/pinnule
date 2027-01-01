// Tests for scripts/slow-whole.mjs (CI-1; skill gate-integrity), part two:
// the jobs' directories. slow-whole downloads each part's artifact into a
// directory named for it and reads part N's file only from the directory
// of the job slow-N. From the inputs of scripts/slow-whole-fixtures.mjs,
// which pass, each case puts one defect in the directories and must give
// exactly its findings, whole: a job's directory missing, another part's
// file in it, an extra file beside the right one, an extra directory or
// file beside the jobs' directories, and two jobs that exchanged their
// parts, by the files' names or only by their content. The script itself
// runs on a directory that passes, one with a job's directory missing and
// one with two jobs' files exchanged.

import assert from "node:assert/strict"
import { spawnSync } from "node:child_process"
import { mkdirSync, mkdtempSync, rmSync, writeFileSync } from "node:fs"
import { tmpdir } from "node:os"
import { join, resolve } from "node:path"
import { after, describe, it } from "node:test"
import {
  exchanged,
  exchangedFindings,
  findingsWith,
  goodFiles,
  goodList,
  goodNeeds,
  goodTree,
} from "./slow-whole-fixtures.mjs"
import { listPath, needsVariable } from "./slow-whole.mjs"

describe("slow-whole, the jobs' directories", () => {
  it("refuses a job's directory that is missing", () => {
    const { "slow-2": _, ...tree } = goodTree
    assert.deepEqual(findingsWith({ tree }),
      ["there is no directory slow-2, so slow-2 uploaded nothing"])
  })

  it("refuses another part's file in a job's directory", () => {
    const tree = { ...goodTree, "slow-2": { "slow-1.txt": goodFiles[2] } }
    assert.deepEqual(findingsWith({ tree }), [
      "slow-2's directory holds slow-1.txt, which is not slow-2.txt",
      "slow-2 wrote no slow-2.txt",
    ])
  })

  it("refuses an extra file beside the right one", () => {
    const tree = { ...goodTree,
      "slow-4": { ...goodTree["slow-4"], "notes.txt": "e » five\n" } }
    assert.deepEqual(findingsWith({ tree }),
      ["slow-4's directory holds notes.txt, which is not slow-4.txt"])
  })

  it("refuses an extra directory or file beside the jobs' directories",
    () => {
      for (const [name, entry] of [["slow-5", {}],
        ["slow-1.txt", goodFiles[1]]]) {
        const tree = { ...goodTree, [name]: entry }
        assert.deepEqual(findingsWith({ tree }),
          [`the parts' directory holds ${name}, which is no job's directory`],
          name)
      }
    })

  it("refuses two jobs that exchanged their parts and files", () => {
    assert.deepEqual(findingsWith({ tree: { ...goodTree, ...exchanged } }),
      exchangedFindings)
  })

  it("refuses two jobs that exchanged their parts, not their files' names",
    () => {
      const files = { 1: goodFiles[2], 2: goodFiles[1] }
      assert.deepEqual(findingsWith({ files }), [
        "slow-1 did not run b » two",
        "slow-1 did not run c » three",
        "slow-1 ran b » one, which the list gives part 2",
        "slow-2 did not run b » one",
        "slow-2 ran b » two, which the list gives part 1",
        "slow-2 ran c » three, which the list gives part 1",
      ])
    })
})

describe("slow-whole, the script", () => {
  const work = mkdtempSync(join(tmpdir(), "slow-whole-"))
  after(() => rmSync(work, { recursive: true, force: true }))
  const script = resolve("scripts/slow-whole.mjs")

  const writeTree = (path, tree) => {
    mkdirSync(path, { recursive: true })
    for (const [name, entry] of Object.entries(tree)) {
      if (typeof entry === "string") writeFileSync(join(path, name), entry)
      else writeTree(join(path, name), entry)
    }
  }

  const runIn = (name, tree) => {
    const root = join(work, name)
    mkdirSync(join(root, "test/fixtures"), { recursive: true })
    writeFileSync(join(root, listPath), goodList)
    writeTree(join(root, "parts"), tree)
    return spawnSync(process.execPath, [script, "parts"], {
      cwd: root,
      encoding: "utf8",
      env: { ...process.env, [needsVariable]: JSON.stringify(goodNeeds) },
    })
  }

  it("passes a directory with each job's directory and file, exit 0", () => {
    const result = runIn("good", goodTree)
    assert.equal(result.stderr, "")
    assert.equal(result.stdout, "slow-whole: PASS (5 tests in 4 parts)\n")
    assert.equal(result.status, 0)
  })

  it("fails a directory with a job's directory missing, exit 1", () => {
    const { "slow-3": _, ...tree } = goodTree
    const result = runIn("missing", tree)
    assert.equal(result.stderr,
      "there is no directory slow-3, so slow-3 uploaded nothing\n")
    assert.equal(result.stdout, "slow-whole: FAIL (1 finding)\n")
    assert.equal(result.status, 1)
  })

  it("fails a directory with two jobs' files exchanged, exit 1", () => {
    const result = runIn("exchanged", { ...goodTree, ...exchanged })
    assert.equal(result.stderr,
      exchangedFindings.map((finding) => `${finding}\n`).join(""))
    assert.equal(result.stdout, "slow-whole: FAIL (4 findings)\n")
    assert.equal(result.status, 1)
  })
})
