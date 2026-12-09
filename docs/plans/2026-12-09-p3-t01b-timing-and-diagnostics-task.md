# P3-T01b: timing that does not depend on load; P3-T01's lost diagnostics

## Task

A small tranche between P3-T01 and P3-T02
(`docs/plans/2026-12-06-phase-3-plan.md`, "Tranches" and "Follow-ups").
It has two parts.

1. **Timing.** Eight tests fail a run when layout takes longer than a
   wall-clock budget. They have failed under load and passed on a quiet
   rerun (Phase 2 plan, "Follow-ups", 2026-12-04; Phase 3 plan,
   "Follow-ups", 2026-12-06; P3-T01's implement and correct handoffs).
   P3-T02 adds layout work on the same paths, so a timing failure there
   must mean a real slowdown. This part replaces each budget with a
   measure that load cannot change, and keeps what each budget guards.
2. **Diagnostics.** P3-T01 review 3 F1 (overruled, ruling R3 of session
   mxfeoymp-h0ul23): when a part's own `directObject` is refused beside a
   `sharedObject`, the decoder never builds the predicate, so two of
   P3-T01's refusals go unreported.

No drawing changes.

### The timed tests today

| Module (tier) | Test | Budget | What it guards |
|---|---|---|---|
| `Test.Features.LayoutCoordinatedTimed` (slow) | lays out each analysis of up to 25 words in under 2 s, fixed metric | 2 s each | the coordinated-modifier depth scan (P2-T04b R2, R4); before the scan skipped ruled-out steps, up to 83 s |
| same | the same, EB Garamond | 2 s | same |
| same | lays out each of the largest analyses in under 5 s, fixed metric | 5 s | the generator's largest cases and three seeds from P2-T04b review 3 |
| same | the same, EB Garamond | 5 s | same |
| `Test.Features.LayoutPhraseTiming` (fast) | draws a chain of phrases, each with only, well under a second | 1 s, child killed at 20 s | re-measuring a phrase's object at every junction (time doubled per level) |
| same | draws a chain of widened slots well under a second | same | same |
| same | draws "I sat for apples and by me." three levels deep in a second | same | an inner coordination's scan restarted at each outer step |
| `Test.Features.LayoutDescendersBounds` (fast) | sets a phrase's adverb off a deep descender in under a second | 1 s | about 33000 slant steps of (−4, 3), pure arithmetic with no text measured |

`Test.Features.LayoutCoordinatedCount` already counts the words a layout
measures, exactly, through a counting function threaded into the text
metric's advance (`countedCallsImpl`). The scans the first seven tests
guard re-measure words, so that count rises with their work.

### Owner rulings for this task (do not reopen; approved 2026-12-09)

1. **Counts in place of time** for the seven tests whose work is
   measuring:
   - Each counts the words measured, with `countedCallsImpl` or a
     shared helper built from it, under the fixed metric and under EB
     Garamond as today.
   - The generated samples use fixed seeds, so every count is the same
     on every run.
   - Each test asserts that every case's count is at most its ceiling.
     A ceiling is twice the largest count measured at this tranche's
     base, rounded up to two significant figures. The regressions these
     tests caught were 4 to 40 times slower.
   - The module header records the base counts and the ceilings. The
     handoff lists them in a table.
   - The child process and its 20 s kill stay for the three
     `LayoutPhraseTiming` cases, as a guard against a layout that never
     ends. Taking under a second is no longer asserted.
2. **A relative time for the deep descender**, whose work is arithmetic:
   - In the same process, time the deep case and a fixed reference
     workload, the same drawing with the descender's box removed,
     interleaved five times.
   - Assert that the smallest deep time is at most 20 times the smallest
     reference time.
   - Record the ratio measured at the base in the header and the
     handoff. If 20 is not at least three times the base ratio, stop
     and report: the owner sets the factor.
   - Load slows both measurements alike, so the ratio depends little on
     load.
3. **The timing report stays.** Each describe's wall-clock time is still
   printed. No test fails on wall-clock time except the 20 s kill.
4. **Diagnostics** (P3-T01 review 3 F1). When the decoder refuses a
   part's own `directObject` beside a `sharedObject`, it also reports,
   at their own paths:
   - "a subjective complement takes no object" for that part's
     `subjectiveComplement`;
   - the `sharedComplement` refusal beside a `sharedObject`.

   P3-T01's `objectivesBesideShared` does the same for the objective
   complement; follow that pattern or generalize it. Never report a
   failure twice.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| Each of the seven counted tests asserts a count, not a time, and the same count on every run (run the file three times; the counts match). | A count taken over a random sample that changes from run to run. |
| Each counted test fails on a mutant that makes the guarded work grow. For the coordinated tests, restore the scan's skipped steps (the ruled-out steps `Features.Layout.CoordinationDepth` skips). For the phrase chains, re-measure the phrase's object at every junction. Make each in place, see it fail, then revert. | A ceiling so loose that the old slow layout passes. |
| The ceilings are twice the base counts, rounded up to two significant figures, as the header records. | A ceiling picked by hand. |
| The deep-descender test fails when the clearance search takes ten times as many steps (a mutant), and passes at the base. Its ratio is computed from the smallest of five interleaved runs of each. | A ratio that depends on one run. |
| Under artificial load (any CPU-bound loop the test runner starts in another process for the length of the tier, made in a scratch test under `.build/` and removed), the eight tests still pass. | A budget that fails under load. |
| A part with its own `directObject` and a `subjectiveComplement` beside a `sharedObject` reports both refusals at their paths. A predicate with a part's `directObject`, a `sharedObject` and a `sharedComplement` reports both refusals. Each failure is reported once. | Only the own-object refusal; a failure reported twice. |
| Every existing test passes unchanged, apart from the eight timed tests and the decoder tests whose expected lists grow for ruling 4. `npm run gallery` writes 0 files. | A drawing changed. |
| Every new test is shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes` and
   `readable-functional-code`. Load `gate-integrity`: this task changes
   checks and their thresholds. Do not edit `AGENTS.md`, `CLAUDE.md`,
   `.claude/`, `.agents/`, `tools/`, `.githooks/`, `.github/`, `web/`,
   `assets/` or `docs/plans/`.
2. Read the three timed modules and their `.js` files,
   `Test.Features.LayoutCoordinatedCount` and its `.js`,
   `Test.CoordinatedTimingCases`, `Test.PhraseTimingCases`,
   `Test.Timing`, `Test.Tier.Fast`, `Test.Tier.Slow`,
   `Features.Layout.CoordinationDepth`, `Format.Analysis` and
   `Format.Analysis.Complement`, and
   `Test.Format.AnalysisObjectiveBesideShared`.
3. Measure the base counts and the base ratio first, before any change
   to layout, and record them. Then work test-first. No new packages.
4. Run `npm run gallery` and `npm run format` before handing off. Then
   run `npm run check`, `npm run test`, `npm run test:slow`, `node
   scripts/style.mjs` and `npm run denylist`. All must pass. Report any
   command you could not run as not run, never as passed.

### Rules

- No sentence-specific special cases in `src/`. This task changes tests
  and the decoder only. If a counting hook seems to need a change in
  `src/`, stop and report.
- American spelling everywhere.
- No lint-disable comments and no warnings. Change no gate except the
  eight timed tests. If a gate blocks you, stop and report.
- Probes and scratch files go under `.build/`.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: files, commands with their results,
  denied commands, mutants, the base counts and ceilings table, and the
  base ratio.
