// `npm run skill-report` (P2-T08 ruling 5), run after a build: writes
// docs/corpus/skill-runs/<date>.md for each run directory under
// test/fixtures/skill-runs/ whose report is missing or stale, or, on any
// error in any run, names each error, writes nothing and exits 1. The
// compiled Facade.SkillReport holds it all; paths are from the working
// directory. Test.Program.SkillReport tests the writer on scratch copies
// and holds the drift test.
//
//   node scripts/skill-report.mjs

import { main } from "../output/Facade.SkillReport/index.js"

main()
