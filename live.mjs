// Throwaway: check 3 against GitHub's real answers.
import { ciCheck } from "./scripts/landing-ci.mjs"
import { realGithub } from "./scripts/landing-github.mjs"
const cases = [["d871bca54feda00ba73f33735411175470c6faf3", (f) => f.length === 0], ["a9d1d65bd106f2e3c22f1059bf7b112d6a8ebc87", (f) => f.length > 0],
  ["dfb5ceac879e2a7e86b13f4184c7abace8ec5259", (f) => f.length === 1 && f[0].startsWith("no run of ci.yml")], ["ed9b094882ff8dd52bd1db589df6d1bbb1c61c96", (f) => f.length > 0]]
let bad = 0
for (const [commit, ok] of cases) { const r = await ciCheck({ github: realGithub, commit, environment: process.env }); const good = ok(r.findings); if (!good) bad += 1; console.log(`RESULT live ${commit.slice(0, 7)} ${good ? "AS EXPECTED" : "WRONG"}: ${JSON.stringify(r)}`) }
process.exit(bad)
