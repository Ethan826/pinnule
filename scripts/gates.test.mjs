// Tests for the gates in scripts/ (skill gate-integrity: every checker has
// must-fail cases, and a scan of nothing is not a pass of something).

import assert from "node:assert/strict"
import { execFileSync } from "node:child_process"
import { chmodSync, mkdirSync, mkdtempSync, rmSync, writeFileSync }
  from "node:fs"
import { tmpdir } from "node:os"
import { join } from "node:path"
import { describe, it } from "node:test"
import * as denylist from "./denylist.mjs"
import * as imports from "./imports.mjs"
import * as layout from "./layout.mjs"
import * as vendored from "./vendored.mjs"

const fixtures = "scripts/fixtures/imports"
const stubs = [`${fixtures}/lib/*.purs`]

describe("imports gate", () => {
  it("runs spago with its home under .build, not the user's home", () => {
    const home = mkdtempSync(join(tmpdir(), "imports-home-"))
    chmodSync(home, 0o500)
    try {
      execFileSync("node", ["scripts/imports.mjs"],
        { env: { ...process.env, HOME: home }, stdio: "pipe" })
    } finally {
      chmodSync(home, 0o700)
      rmSync(home, { recursive: true, force: true })
    }
  })

  it("reports every violation class in the bad tree", () => {
    const { modules, findings } = imports.scan(`${fixtures}/bad`, stubs)
    assert.equal(modules, 6)
    assert.deepEqual(findings, [
      "Domain.A (Domain) imports Features.B",
      "Features.D (pure Features) imports Effect",
      "Format.C (Format) imports Features.B",
      "Runtime.E (Runtime) imports Features.B",
      "Stray belongs to no layer",
      `${fixtures}/bad/Domain/A.js is foreign code in a pure layer`,
    ])
  })

  it("passes the good tree, which uses every allowed edge kind", () => {
    const { modules, findings } = imports.scan(`${fixtures}/good`, stubs)
    assert.equal(modules, 5)
    assert.deepEqual(findings, [])
  })

  it("lets only Domain.Grammar's family import Domain.Grammar.Tree", () => {
    const { modules, findings } = imports.scan(`${fixtures}/private`, stubs)
    assert.equal(modules, 5)
    assert.deepEqual(findings, [
      "Domain.GrammarLike imports Domain.Grammar.Tree, private to "
        + "Domain.Grammar",
      "Format.Reader imports Domain.Grammar.Tree, private to Domain.Grammar",
    ])
  })
})

describe("layout gate", () => {
  it("counts code points, so 80 wide unicode passes", () => {
    const line = "∷".repeat(layout.maxWidth)
    assert.deepEqual(layout.findingsIn("a", line), [])
  })

  it("reports a line one column over", () => {
    const line = "x".repeat(layout.maxWidth + 1)
    assert.deepEqual(layout.findingsIn("a", line),
      ["a:1: 81 columns (limit 80)"])
  })

  it("reports a file one line over, counting blank lines", () => {
    const text = "\n".repeat(layout.maxLines + 1)
    assert.deepEqual(layout.findingsIn("a", text), ["a: 251 lines (limit 250)"])
  })

  it("passes a file at the limit with a trailing newline", () => {
    const text = "x\n".repeat(layout.maxLines)
    assert.deepEqual(layout.findingsIn("a", text), [])
  })

  it("reports a missing root as a finding", () => {
    assert.deepEqual(layout.scan(["no-such-root"]).findings,
      ["no-such-root: root does not exist"])
  })

  it("reads real files", () => {
    assert.ok(layout.scan(["scripts"]).files >= 4)
  })
})

describe("denylist gate", () => {
  const entries = denylist.entriesOf("  Alpha Beta \n\ngamma\n")

  it("drops blank lines and lower-cases entries", () => {
    assert.deepEqual(entries, ["alpha beta", "gamma"])
  })

  it("matches case-insensitively and reports positions only", () => {
    const text = "fine\nsays ALPHA beta here\nGamma\n"
    assert.deepEqual(denylist.findingsIn("f", text, entries), ["f:2", "f:3"])
  })

  it("fails closed when the list is missing", () => {
    const home = mkdtempSync(join(tmpdir(), "denylist-"))
    const message = join(home, "message")
    writeFileSync(message, "harmless\n")
    const run = () => execFileSync("node",
      ["scripts/denylist.mjs", "message", message],
      { env: { ...process.env, HOME: home }, stdio: "pipe" })
    const failedClosed = (error) => error.status === 1 &&
      error.stderr.toString().includes("denylist: FAIL (no entries at")
    assert.throws(run, failedClosed)
  })
})

describe("vendored gate", () => {
  const sha256OfA =
    "ca978112ca1bbdcafac231b39a23dc4da786eff8147c4e72b9807785afee48bb"

  const skillsWith = (files) => {
    const root = mkdtempSync(join(tmpdir(), "vendored-"))
    mkdirSync(join(root, "s"))
    for (const [path, text] of Object.entries(files)) {
      writeFileSync(join(root, path), text)
    }
    return root
  }

  it("passes copies that match the manifest", () => {
    const root = skillsWith({ "s/SKILL.md": "a" })
    assert.deepEqual(vendored.findingsFor(root, { "s/SKILL.md": sha256OfA }),
      [])
  })

  it("reports an edited, an added and a removed file", () => {
    const root = skillsWith({ "s/SKILL.md": "b", "s/extra.md": "a" })
    const listed = { "s/SKILL.md": sha256OfA, "s/gone.md": sha256OfA }
    assert.deepEqual(vendored.findingsFor(root, listed), [
      "s/extra.md is not in the manifest",
      "s/SKILL.md differs from its pinned digest",
      "s/gone.md is listed but missing",
    ])
  })
})
