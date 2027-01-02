# CI-1: the slow tier in four parts

Approved by the owner, 2027-01-01, as one of three tasks run in this order: the slow tier
(CI-1), the landing script (CI-2), the workflows run by hand (CI-3). The Claude steps may cost
$40 for all three together; past that the coordinator stops and asks. Claude implements and
corrects, Codex reviews first and holds the gate.

## Task

`test:slow` is one job on GitHub and took 34 and 49 minutes in two runs on 2027-01-01. `test`
took 14. Split the slow tier over four jobs, so that a landing waits about as long as `test`
takes, and prove from what ran that no test was lost. No drawing changes, and nothing under
`src/` changes.

## What was measured

`2027-01-01-ci-slow-times.json`, beside this file, gives each of the 135 slow tests by full
name, its seconds in CI runs 53174221976 and 53166952247, and the part it is assigned to. The
names and times were read from what the runner printed. All the names are different, and the
times add up, describe by describe, to the runner's own report.

| | Run 53174221976 | Run 53166952247 |
|---|---|---|
| The tests, one job | 1909 s | 2819 s |
| Install, build and import checks | 125 s | 137 s |
| The longest test | 458 s | 693 s |
| The four parts as assigned | 472, 488, 478, 471 s | 713, 689, 704, 714 s |

So a part should take 10 to 14 minutes. A fifth would save almost nothing, because the longest
test cannot be divided. Four parts with `check` and `test` make six jobs at once, the limit for
one push in the coordinator's `hosted-ci` skill. The estimate assumes that no test reuses a
value another has computed; the trial runs will show whether that is so.

## The design

1. **One list.** `test/fixtures/slow-tests.txt` lists every slow test, one a line, as its part,
   a tab and its full name, sorted by name. It is both the assignment and the record of what
   must run. Take it from the JSON file.
2. **Choosing a part.** `PINNULE_TEST_PART`, `1` to `4`, makes `npm run test:slow` run that
   part alone. Unset, the whole tier runs, as today. Any other value (empty, `0`, `5`, `1x`),
   or a part with the fast tier, is refused with status 2 before any test runs. The npm scripts
   do not change, so `verify` and CI run the same command.
3. **The choice is a pure function** in a test module of its own. From the list, the names in
   the spec's tree and the part, it gives the names to run or a refusal. It refuses a list with
   a malformed line, a name listed twice or a part outside 1 to 4; a tree with the same full
   name twice; a test not in the list; and a listed name that is not in the tree. So a test
   that is added, renamed or deleted without a change to the list stops every part, by name.
   `filterTrees` in `Test.Spec.Tree` (spec 8.1.2) can then apply the choice in `Test.Main`.
   `tierSpec "slow"` stays `slowSpec` itself, which `scripts/tiers.mjs` checks.
4. **What ran.** Each part writes `.build/tests/slow-<part>.txt`: the names of the tests that
   ran and passed. `testNames` today includes pending tests, and `successful` lets them
   through, so a part also refuses a pending test. CI uploads the file, and a missing file
   fails that job.
5. **The job `slow-whole`** runs after the four parts with `if: always()`. It gives
   `toJSON(needs)` to `scripts/slow-whole.mjs` through the environment. The script requires
   exactly the four parts, each `success`, and each part's file to hold exactly the names that
   the list gives that part.
6. **The jobs** of `ci.yml` are then `check`, `test`, `slow-1` to `slow-4` and `slow-whole`,
   by those names. CI-2 will depend on them. No part has an `if` or `continue-on-error`.

Pinned actions: `actions/upload-artifact` cf430e030ddbb5b0abf93d22962f4752f3646cd9 (v7.0.2)
and `actions/download-artifact` 9000827ccba6bdab643e8b6fd33ac0654aef8333 (v8.0.2).

## Provenance

| Component | Source | Fidelity |
|---|---|---|
| The assignment | Longest first, each to the least loaded part (R. L. Graham, "Bounds on multiprocessing timing anomalies", 1969) | Done once by the coordinator, on the mean share of the two runs |
| Names checked from what ran, and a job that requires every part | The coordinator's installed `gate-integrity` skill, "Split suites". The vendored copy is older and lacks that section; points 3 to 5 state what it asks | Reused |

## Tests

Each refusal is tested with its complete message, and passes once its one defect is removed.

| Fact | A counterexample the test must catch |
|---|---|
| Each part runs exactly the tests the list gives it, on a small spec | two parts exchanged; a test in both |
| Each refusal in point 3, one defect at a time | an unlisted test dropped in silence |
| The same leaf name under two describes is two tests | names compared by leaf |
| Each bad value in point 2 is refused through `Test.Main` itself | `1x` read as 1; an empty value read as the whole tier |
| A pending test is refused and not written as run | `testNames` used as it is |
| `slow-whole.mjs` refuses a part that failed, was skipped or was canceled; a part missing from `needs`; a missing, empty or malformed file; a name missing, extra, or in another part's file | only `failure` refused |

The specs of the choice use small specs of their own. If one reached `slowSpec`, the slow
tests would become reachable from the fast tier and the tier gate would fail.

## After the handoff, by the coordinator on GitHub

- `check`, both tiers and the seven jobs on a `ci/` branch, three times. Each part must finish
  within 20 minutes each time, or the assignment goes back (owner, 2027-01-01; it was 16
  until a slow runner took 17).
- The approved task also sent the assignment back if the four parts' times added up to over 15
  percent more than the undivided run's. The owner dropped that on 2027-01-01, having seen
  all five runs. The four jobs together took 3330, 2962, 2543, 3292 and 2934 s, and the
  undivided job, run once, 2872 s: from 11 percent less to 16 percent more. Each extra job
  spends about two minutes on setup, and runners differ by more than 15 percent.
- Three trials that must turn `slow-whole` or a part red: a test deleted from `Test.Tier.Slow`,
  a part's upload removed, and a part that fails.
- The coordinator updates AGENTS.md, "Landing through CI", with the new jobs.

## Rules for the agents

- Run no build, test, mutant or timing on this machine, however small. The configuration
  allows only `npm run format` and `npm run denylist`. The coordinator sends each step's tree
  to GitHub and returns the failures, with their messages.
- A reviewer reads the results from GitHub, recorded as rulings, and runs nothing.
- Never push. Never edit AGENTS.md; the coordinator does.
- Keep every existing gate as strict as it is: no allowlist, skipped test or lower floor.
- List in the handoff, for each new test, one change to the code that should make it fail. The
  coordinator runs these on GitHub and records the assertion that caught each.

Load `test-first`, `gate-integrity` and the three PureScript skills first.
