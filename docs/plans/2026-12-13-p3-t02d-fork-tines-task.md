# P3-T02d: room for a clause between a fork's tines

## Task

A relative clause on a conjunct of a fork that opens (a compound
object, complement or other compound after its apex) hangs inside the
fork, between its conjunct's line and the next conjunct's. Today it is
placed with the least drop that clears (`placePending`), and the next
conjunct is stacked an em / 16 below it (`Features.Layout.ForkStack`), so
the clause sits a hair from both lines. The owner found the result
cramped ("the thing squeezed in the middle seems odd", 2026-12-12) on
"They rang bells that children and parents heard and drums." (P3-T02c
session ruling R17).

Reed and Kellogg give such a clause room. In the *Key* (p. 101,
sentence 14, "The men whom men respect, the women whom women approve
are the men and women who bless their species."; Internet Archive
`keycontainingdia00reed`, image n110) the first subject's clause stands
on a full line between the two tines, which are spread well apart for
it. That is a compound subject, whose fork closes; Pinnule already
draws that case in the same way, the clause running out past the tines'
open ends, and this task leaves it as it is. Neither HL nor the *Key*
draws a clause on a non-last conjunct of a fork that opens; the owner
ruled (2026-12-12) that it follows sentence 14's spacing: the tines
spread apart until the clause has clear room above and below it.

### What stays as it is

- Forks that close (compound subjects): their clauses already run out
  past the open ends, as in sentence 14.
- A clause on the last conjunct of a fork that opens: it hangs below
  the fork, outside it, as sentence 14's "men and women who bless"
  does.
- How far right P3-T02c's held line moves a conjunct
  (`Features.Layout.HeldLine`): the clause stays right of the fork's
  joiner, so a wide clause still needs the conjunct's line to reach it.
  This task changes only the vertical spacing.

### Rulings for this task (owner, 2026-12-12 and 2026-12-13)

1. **Scope.** A *between-tines clause* is a pending clause placed from a
   conjunct of a fork that opens, when another conjunct of that fork
   stands below it. Only forks holding one change.
2. **Room.** One new style setting, `clauseRoom`, an em ratio. A
   between-tines clause stands at least `clauseRoom` below its
   conjunct's line, measured from the line to the clause's highest ink,
   and the next conjunct stands at least `clauseRoom` below the
   clause's lowest ink, its line included. Both stay on the lattice the
   existing rules require (the clause's drop a multiple of 4 units; the
   last line a multiple of 4 units below the first). Until the owner
   fixes the value from the previews, use half an em.
3. **Nothing else moves.** Drawings with no between-tines clause keep
   their bytes. Drawings with one change only by the added room and what
   follows from it (the fork's apex, arms and height, the sentence's
   viewBox); the clause's own layout and its horizontal place under its
   conjunct are as P3-T02c draws them.
4. **The held line's fallback** (P3-T02c follow-up, review 7 F1): where
   the placement under the held line fails, `HeldLine.chosen` keeps the
   anchored placement without checking that it clears the line as the
   fork draws it. Refuse there instead, by name ("a relative clause in
   this fork is not drawn yet"), unless a test shows the case cannot
   occur, in which case the handoff gives the argument.
5. **Previews.** Render, in EB Garamond, the R17 sentence, the five
   `Test.KeptDrawings` fork rows and every corpus row and gallery drawing
   the change moves, at `clauseRoom` of a quarter, a half and three
   quarters of an em, under `.build/previews/p3-t02d/<ratio>/`. The
   supervising session sends them to the owner as PNGs; the owner's
   choice becomes a session ruling and the value is fixed then.

### Before the session (supervising session)

- The SVG baseline (`scripts/svg-baseline.mjs`, 159 files) is re-pinned
  after the owner approves the previews, by the supervising session, not
  by the agent. The agent lists every baseline file its change moves.

### Tests (each fact with a counterexample it must not pass)

Red first means the new test fails at its intended assertion. A test
written after the code is proven on a mutant, made in place and
reverted or in a copy under `.build/`, the handoff saying which.

| Fact | Counterexample |
|---|---|
| For a between-tines clause, the gap from its conjunct's line to the clause's highest ink is at least `clauseRoom`, and from its lowest ink to the next conjunct's highest ink at least `clauseRoom`, in both metrics, on the R17 sentence, the five fork rows and a generated set; a mutant with either room at zero fails. | Room measured to a stroke's center line, not its ink; a clause's label left out of its extent. |
| The rooms are the least the rulings allow: one lattice step less fails a room or the lattice. | A spread deeper than needed. |
| A fork that closes, a clause on an opening fork's last conjunct and a fork with no clause draw byte-identically to the base (hashes before and after in the handoff, by the same command and options). | A subject fork whose tines moved. |
| Every SVG of the baseline that holds no between-tines clause keeps its bytes; the handoff lists those that changed and shows each holds one. | An unrelated drawing moved by a shared constant. |
| The horizontal place of each between-tines clause under its conjunct is unchanged from the base (its port's column relative to the conjunct's line). | A clause pushed sideways by the new room. |
| `HeldLine.chosen`'s fallback either refuses by name, with its path, in `check` and `render` alike, or is shown unreachable by a test. | An accepted analysis drawn crossing the fork's line. |
| Ruling 6 of P3-T02c still holds over the relative-clause generator: everything `check` accepts draws in both metrics with no fault, zero discards, and the census gains a between-tines clause with a compound subject inside it, and one with a phrase hung below its verb. | A generated fork whose next conjunct crosses the clause. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes` and
   `readable-functional-code`. Load `gate-integrity` only if you change
   a gate or its tests or judge whether a green run counts as evidence.
   Do not edit `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.agents/`,
   `tools/`, `.githooks/`, `.github/`, `web/`, `assets/` or
   `docs/plans/`.
2. Before changing code, render the R17 sentence, the five fork rows and
   every corpus row in both metrics to `.build/corpus/`, and record
   their hashes and the exact command.
3. Read `Features.Layout.ForkStack`, `ForkHeights`, `ForkFrame`,
   `ClauseLevel`, `HeldLine`, `Features.Layout.Settings`,
   `Test.KeptDrawings` and `Test.CorpusHashes`.
4. Pin the R17 sentence in `Test.KeptDrawings` at its P3-T02c drawing
   first, then change that pin with the room (so the diff shows the
   move), and reword the file's header: its fork-row hashes were taken
   from the tree with `HeldLine` reverted and confirmed against a base
   build in EB Garamond (P3-T02c ruling R14).
5. Work test-first: the room (ruling 2), then the fallback (ruling 4),
   then the generator's forms, then the previews.
6. Run `npm run format`, `npm run check`, `npm run test` and
   `npm run test:slow`; all must pass. Report the tiers' totals and
   slowest describes. The supervising session runs `npm run denylist`,
   `node scripts/svg-baseline.mjs` and the owner's check outside the
   sandbox; report them as not run.

### Rules

- No sentence-specific coordinates or special cases.
- Domain and Features stay pure and total; a failure is a value.
- Do not rewrite a committed SVG (`npm run gallery` or otherwise) and do
  not edit the baseline. If the change would move a committed SVG, list
  it with the test that fails on it (`scripts/svg-baseline.test.mjs`,
  the gallery test); the supervising session regenerates and re-pins
  after the owner approves the previews. Every other test passes.
- American spelling everywhere.
- No lint-disable comments and no warnings. If a gate other than the
  baseline blocks you, stop and report.
- The timing tests are counts and ratios; never change a ceiling.
- Probes and scratch files go under `.build/`. Do not commit.
- The handoff covers the whole task: files, commands and results,
  denied commands, mutants, the drawings moved and why each holds a
  between-tines clause, the preview paths, hashes before and after, and
  the tiers' times.
