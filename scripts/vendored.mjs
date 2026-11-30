// Vendored-skills gate. Claude Code launched by tarlatan reads only project
// settings, so the house skills reach agents as copies in .claude/skills/
// (Codex reads them through the link .agents/skills). This holds the
// copies byte for byte to .claude/skills/VENDORED.json.
//
// Facts: every file under .claude/skills/ but the manifest is listed with
// its SHA-256, every listed file exists with that digest, and
// .agents/skills links to ../.claude/skills. Blind spot: it cannot tell
// whether the manifest matches its source commit; refresh the copies from
// `git archive` of that commit and rewrite the manifest, never edit a copy.

import { createHash } from "node:crypto"
import { readdirSync, readFileSync, readlinkSync } from "node:fs"
import { join, relative } from "node:path"

const root = ".claude/skills"
const manifestName = "VENDORED.json"
const expectedLink = "../.claude/skills"

const filesUnder = (directory) =>
  readdirSync(directory, { withFileTypes: true }).flatMap((entry) => {
    const path = join(directory, entry.name)
    return entry.isDirectory() ? filesUnder(path) : [path]
  })

const digestOf = (path) =>
  createHash("sha256").update(readFileSync(path)).digest("hex")

/** Findings for a skills root against its manifest's file map. */
export const findingsFor = (skillsRoot, listed) => {
  const present = filesUnder(skillsRoot)
    .map((path) => relative(skillsRoot, path))
    .filter((path) => path !== manifestName)
  const unlisted = present.filter((path) => !Object.hasOwn(listed, path))
    .map((path) => `${path} is not in the manifest`)
  const listedFindings = Object.entries(listed).flatMap(([path, digest]) =>
    !present.includes(path)
      ? [`${path} is listed but missing`]
      : digestOf(join(skillsRoot, path)) === digest
        ? []
        : [`${path} differs from its pinned digest`]
  )
  return [...unlisted, ...listedFindings]
}

const linkFindings = () => {
  const target = readlinkSync(".agents/skills", { throwIfNoEntry: false })
  return target === expectedLink
    ? []
    : [`.agents/skills should link to ${expectedLink}`]
}

if (import.meta.main) {
  const manifest = JSON.parse(readFileSync(join(root, manifestName), "utf8"))
  const findings = [...findingsFor(root, manifest.files), ...linkFindings()]
  for (const finding of findings) console.error(finding)
  const count = Object.keys(manifest.files).length
  console.log(
    findings.length === 0
      ? `vendored: PASS (${count} files at ${manifest.commit.slice(0, 7)})`
      : `vendored: FAIL (${findings.length} findings)`
  )
  process.exit(findings.length === 0 ? 0 : 1)
}
