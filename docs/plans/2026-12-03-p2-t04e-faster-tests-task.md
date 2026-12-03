# P2-T04e: faster tests

## Task

A tranche added by the owner on 2026-12-03
(`docs/plans/2026-12-01-phase-2-plan.md`, Follow-ups), run while P2-T04b
is paused. Implementers run `npm run test` 8 to 36 times a step (red
runs, one run per mutant, the final run). On main the whole owner check
takes about 90 s, but P2-T04b's brute-force oracles and generated
properties took the suite past 45 minutes, and its steps spent hours
waiting. This tranche gives the suite a fast tier for the inner loop and
a slow tier that still gates every landing, measures where the time
goes, and builds shared fixtures once. It changes no drawing and no
production code.

### Owner rulings for this task (do not reopen)

1. **Two tiers.** `npm run test` runs the fast tier: unit tests, the
   corpus, gallery and previews, golden and worked cases, and generated
   properties at a small stated sample size. `npm run test:slow` runs
   the slow tier: brute-force oracles, large generated samples, and
   anything a timing report shows over 10 s per top-level describe
   (owner, 2026-12-03). Each spec module belongs to exactly one tier.
2. **Both tiers gate.** `npm run verify` runs check, the fast tier and
   the slow tier, so the owner's check outside the sandbox
   (`check-pinnule.sh`, which runs `verify`) and every landing run both.
   A gate test fails when a spec module is in neither tier or in both,
   and when `verify` does not run the slow tier, each with a must-fail
   case (skill `gate-integrity`).
3. **Timings.** Each run prints how long each top-level describe took,
   sorted, slowest first, and `test:slow` prints the same. No time
   limit fails a run (timings vary by machine); the report is
   information.
4. **Generated sample sizes are stated.** Every generated property names
   its sample size as a named constant; the fast tier uses the small
   size, the slow tier the full size the property has today. No
   property's full size shrinks.
5. **Shared fixtures once.** The EB Garamond metrics and styles, the
   fixed metric's style and the decoded corpus are built once per run
   and shared, not rebuilt per test.
6. **Nothing runs at module load.** Every spec does its work inside its
   tests, never while the spec tree is built; a test imports each test
   module alone and fails if one takes over a second (the P2-T04b round
   3 stall, where a module computed its oracle at load and printed
   nothing for 30 minutes).
7. **AGENTS.md** (the supervising session edits it at landing) gains one
   rule: run the fast tier while iterating and for each mutant; run the
   slow tier once before the handoff and report its result.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| Every spec module is in exactly one tier; a module in neither, or in both, fails the gate. | A tier list checked by count. |
| `verify` runs both tiers; a `verify` without the slow tier fails the gate. | The slow tier left to memory. |
| The fast and slow tiers together run every test the suite ran before, with the same results (the test names listed before and after are equal as sets). | A test dropped while moving modules. |
| The timing report lists each top-level describe with its time, slowest first. | A total only. |
| A test module that computes at load is caught by the import check (a planted module that builds a layout at load fails it). | A check that never imports modules alone. |
| Every new test shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `purescript-gotchas`,
   `readable-functional-code`, `test-first` and `gate-integrity` before
   writing code. Do not edit `AGENTS.md`, `CLAUDE.md`, anything under
   `.claude/` or `.agents/`, `tools/`, `.githooks/`, `.github/`, `web/`,
   `assets/`, `docs/`, or any production module under `src/`.
2. Read `test/Main.purs`, `scripts/build.mjs`, `package.json`,
   `spago.yaml`, `scripts/gates.test.mjs` and the generated-property
   modules.
3. Work test-first. No new packages; if a second test entry point needs
   spago configuration, say what you changed and why.
4. Report the timing table before and after, and the fast tier's total
   time.
5. Run `npm run check`, `npm run test`, `npm run test:slow` and
   `npm run denylist`. All four must pass.

### Rules

- No change to production code or to any drawing; every golden file
  stays byte-identical.
- No lint-disable comments, no warnings, no change to a gate other than
  as rulings 2 and 6 say. If a gate blocks you, stop and report the line
  and the rule.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: each file changed, every command
  run with its result (repeated runs grouped with counts; each failing
  run's cause; each denied command's text), each mutant made and
  reverted, and anything you could not do. Each correction round's
  handoff restates the whole tranche's record.
