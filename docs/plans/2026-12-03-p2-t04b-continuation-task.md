# P2-T04b, continued: coordinated modifiers

## Task

P2-T04b (`docs/plans/2026-12-02-p2-t04b-coordinated-modifiers-task.md`)
was paused by the owner on 2026-12-03 after five reviews and four
corrections (tarlatan session mx6nlyrv-dy77m9), so that P2-T04e could
give the suite a fast and a slow tier first. This session finishes it.

**Starting state.** The worktree is main (P2-T04e landed) with P2-T04b's
work (`p2t04b-wip`, `a7a48cb`) applied as uncommitted changes. Five test
files hold conflict markers where both lines of work changed the test
plumbing: `test/Main.purs`, `test/Test/Corpus.purs`,
`test/Test/Deferred.purs`, `test/Test/Format/AnalysisFailures.purs` and
`test/Test/Format/AnalysisCompoundStructure.purs`. Resolve them first,
keeping both sides' intent: P2-T04e's tiers, shared fixtures and
deferred work, and P2-T04b's specs and cases.

### Owner rulings for this task (do not reopen)

1. **The original task file's rulings 1 to 7 stand**, with the owner's
   choices recorded there and in the plan (a correlative on coordinated
   modifiers refused as not drawn yet; kinds may mix).
2. **R1 (owner, 2026-12-02).** A coordinated phrase's object sits as high
   as its own line's actual crossings allow: the least depth at which
   its line, words and dependents clear what is already placed to its
   right, judged by their actual extents, not by one column below
   everything to the right. Nested coordinations are measured and
   placed at the height where they are drawn.
3. **R2 (owner, 2026-12-02; budget restated 2026-12-03).** The exact
   depth scan reuses measurements by band shift: an object measured in
   place repeats, shifted, every H / gcd(H, 4) steps, where H is the
   band height. Per precision (rough, exact), each phrase is measured at
   most H / gcd(H, 4) times; the budget is tested through the
   production scan, including H = 401. The result equals the slow exact
   scan on small cases. Every loop (the depth scan, the fixed point
   between gap width and depth, the fork re-stacking) has a stated
   finite bound.
4. **Nested coordinations stay fast** (review 5 F3). Work an inner scan
   has done is reused across the outer scan's candidates instead of
   restarting. A deterministic measurement-count test covers recursive
   coordination to three levels, and "I sat for apples and by me." with
   the same coordination nested under "apples", to three levels, renders
   in under a second.
5. **Measured where drawn** (review 5 F1). When the floor or a failed
   margin moves a junction to a later step, an object containing a
   coordination is measured again at the returned step; a case forces
   the step to advance. The rise re-check gets a case that exercises it
   (mutant F in round 4 went uncaught).
6. **The label's top** (review 5 F4) keeps em / 16 from the word's line,
   counting the line's half-width: C12 with hangGap 76 and textGap 500
   holds the margin.
7. **Tiers** (AGENTS.md, P2-T04e). Every P2-T04b spec module is in
   exactly one tier and does no work at module load. The brute-force
   oracles, the slow exact scan and the large generated samples go in
   the slow tier; worked cases and small samples in the fast tier. Run
   the fast tier while iterating and per mutant; try `npm run test:slow`
   once before the handoff (if the sandbox denies it, say so; the
   supervising session runs `verify`).
8. **Drawings.** The owner accepted the C14 and C15 previews as drawn at
   the end of round 4. Report any corpus or gallery drawing that changes
   (old and new step); the supervising session regenerates the gallery
   files and shows the owner.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| The conflicts are resolved and every test from main and from `p2t04b-wip` still runs, in one tier each. | A test dropped in the merge. |
| Measurement counts: per precision at most H / gcd(H, 4) per phrase, through the production scan, at H = 400 and H = 401. | A count taken on a direct cache call only. |
| Three-level nested coordination: a fixed measurement count and under a second to render. | Timing judged on one level. |
| The advanced-junction case and the rise re-check case each fail with their mutant in place. | Code paths no test reaches. |
| C12 at hangGap 76 and textGap 500 keeps em / 16 above the label. | The default settings only. |
| Every new test shown failing first, or on an in-place mutant made and then reverted; a mutant whose run cannot end is not evidence. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it, including the two-tier rule.
   Load `purescript-gotchas`, `purescript-rows-and-newtypes`,
   `readable-functional-code`, `decision-core-architecture`,
   `test-first`, `compose-published-primitives` and `gate-integrity`.
   Do not edit `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.agents/`,
   `tools/`, `.githooks/`, `.github/`, `web/`, `assets/`, `docs/plans/`,
   `docs/research/`, `docs/corpus/phase-2.md`, or any gate in `scripts/`
   other than the examples gate's files.
2. Resolve the five conflicts; then read the original task file and
   review 5's findings (quoted in rulings 3 to 6).
3. Work test-first. No new packages.
4. `src/Features/Layout/CoordinationBisect.purs` is dead; the supervising
   session deletes it at landing. Leave no reference to it.
5. If the sandbox refuses to write regenerated gallery drawings or
   fixtures, list the exact commands.
6. Run `npm run check`, `npm run test` and `npm run denylist`; all must
   pass. Try `npm run test:slow`.

### Rules

- Pure and total in `Domain`, `Features` and `Format`.
- No sentence-specific coordinates or special cases in layout.
- Every spacing value is derived from existing settings or is a fraction
  of the em.
- No lint-disable comments, no warnings, no change to a gate other than
  the examples gate's files. If a gate blocks you, stop and report.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task (files, commands with results and
  causes, denied commands, mutants), and each correction round restates
  the whole tranche's record.
