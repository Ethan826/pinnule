# G2e1: a closing fork's conjunct lines, flush and centered

Approved by the owner, 2026-12-21 ("Yes to all"), with the procedure's
revision 7 and these roles: Codex runs the task review, implements and
makes every correction; Claude runs every review, the gate included (G2's
arrangement, owner 2026-12-16 and 17). G2 is screened out of the study's
draws. The first half of G2e (owner,
2026-12-19: G2e split into G2e1, closing forks, and G2e2, ports). Its
procedure was reviewed adversarially three times
(`docs/plans/2026-12-19-g2e1-closing-forks-procedure.md`, revisions 4 to
7). This task builds revision 7 with the owner's four decisions.

## Task

In the print, a closing fork's conjunct lines end together on the dashed
joiner. Its arms start at those corners, and its conjunction stands inside
them. Every conjunct but the last keeps what it holds left of the joiner,
and each word stands centered on its line. Pinnule puts the joiner past
everything every conjunct holds, runs each line from x = 0 to it without
re-centering, and pushes the apex out for the label, so the outer lines
run on past the joiner. "forms" and "kinds" (C16) stand 5.5 tall letters
(T) left of their lines' centers. Place a closing fork's lines by
revision 7: each solved by G2d with the joiner as its end, all as long as
the longest, and the frame drawn from the corners.

## The originals

All 28 closing forks measured in the *Key* (`print-measurements/
forks.json`), viewed on the scans. Crops in `~/Desktop/pinnule-state/
geometry-design/g2e1/key-closing-forks/` and `.../review1/`. The
implementer needs neither crops nor scans.

| Fact | Where |
|---|---|
| Two-conjunct lines are flush at both ends, the shorter word centered on the longer line | "Time / tide", "Washington / Lafayette", "Rhine / Rhone", "horses / cattle", "desire / prayer", "Stillness / steadiness" (296 to 571 and 298 to 577 px) |
| The dashed joiner stands on the corners, and the arms start there | every *Key* crop; F8's target is 0 |
| Every conjunct but the last keeps its content left of the joiner | "of lever the" (C16), "of person" (`n60_2843`), "one story" (`n76_1217`) |
| The last conjunct's content may run on past the joiner, under the lower arm | "of hinges" (C16), "of features", "with sky-lights" |
| The conjunction is body size: ink 2.19 T long and 0.77 T across at the median, 60 labels | `print-measurements/labels.py`, `labels.json` |
| A correlative fork: small labels, "Both" beside "and" on a dotted line, the joiner inside the corners and the lines running on to the arms | C11, *Higher Lessons* p. 39 (`.../review2/c11_print.png`); no *Key* closing fork has a correlative |

## What exists today

Checked against `c794b32`:

- `ForkFrame.edgesOf`: a closing fork's joiner a hair past the greatest x
  any conjunct's extent reaches, the last conjunct's deep phrases included;
  `stripOf` reserves each line from 0 to the joiner; `lineOf` ends an outer
  line at `apex - armRun`, an inner one at the joiner.
- `ForkLabels.apexBound` pushes the apex out until every label's box, the
  correlative's and its link's included, keeps a hair beyond the arms'
  strokes; `sideOf` and `correlativeLabel` put each label's baseline the
  font's whole descent past the joiner (or the link), and `widthOf` is the
  font's ascent plus descent.
- `ForkPlaced.conjunctLine` solves a conjunct's line (`Line.lineAt`, G2d)
  and then places its pending clauses (`ClauseLevel.conjunctLevel`,
  `HeldLine`).
- `ForkStack` stacks by Kennedy's fit on columns with an ordering floor
  (`gapRooms`), a lattice of arm steps, and `ReserveBelow`'s search for a
  depth that clears rays above. `ForkHeights` measures again where the
  stacking puts the lines, for a fork holding coordinated modifiers.
- G2d ruling 8: a line lengthened after its solve does not re-center.

## Rulings

1. (Owner, 2026-12-19) Every conjunct line of a fork that closes runs the
   length of the longest, from the fork's common start to its common end
   E, flush at both ends. Each line is solved by G2d with ruling 3's rows,
   T_i its least length, and E = max T_i. A shorter line's last stretch
   takes the extra length, and its words and modifiers re-center on that
   stretch by their one distance. The earlier stretches keep their solved
   widths. A last stretch that is a fork slot keeps its offset (G2d ruling
   6), and its extra becomes line after the fork. This replaces G2d ruling
   8 for these lines.
2. (Coordinator, procedure review 2, finding 1, and review 3, finding 4)
   A conjunct's pending relative clauses are placed before its line is
   solved, with the conjunct at its own widths. The placed fragment
   (shapes, rays, shelf, ports) becomes content of the stretch that holds
   its anchor and moves by that stretch's one distance. The held line's
   polygon is not content: the fork draws the line.
3. (Coordinator, revision 6, step 2) The joiner's rows. Conjunct i's
   content keeps clear of the closing joiner in its line's band, in every
   band below its line unless it is the last conjunct, and in every band
   above its line unless it is the first. The rows are G2d rows against the
   line's end (`Location.Boundary n`): content at least half the joiner's
   stroke and 1/16 em inside the corners. On a fork that both opens and
   closes, which has no closing joiner, content keeps 1/16 em inside the
   corners. In the same bands it also keeps 1/16 em right of the opening
   joiner, which stands half its stroke and a hair before the lines'
   common start (rows against `Boundary 0`).
4. (Owner, 2026-12-19, option A) The joiner of a fork that closes stands
   on the corners, at E, and every line ends there. Both outer lines'
   arms start at their corners and meet at the apex. On a fork that opens
   and closes, the closing side's arms likewise start at the corners at E.
   `apexBound`'s push and `lineOf`'s `apex - armRun` go for the closing
   side. A fork that only opens, and the opening side of one that opens
   and closes, labels included, are unchanged (G3).
5. (Owner, 2026-12-19, as corrected the same day; coordinator on task
   review F2) A closing fork's labels stay at body size, and each label's
   room is its ink: from its baseline up to T (the font's `tallLetter`),
   and down to the deepest descender of its letters in the font's
   `descenders.json` (19 thousandths of an em for "and", through its "d";
   214 for "(and)"). Its baseline stands half the joiner's stroke, a hair
   and that ink descent past the joiner, in place of the font's whole
   descent. Letters may stand above T by at most 2 thousandths of an em in
   EB Garamond (`docs/corpus/print/glyphs.json`: "f" 706, "(" 705, T 704),
   an accepted tolerance on the hair in ruling 6. In the fixed test metric,
   which has no descender table, a label's descent is 0 unless a test
   supplies a metric with one.
6. (Coordinator, revision 7) The labels' room comes from the stacking,
   by two floors on rows that join `gapRooms`. For each box of the first
   gap (the conjunction) and of the last gap (its conjunction), the gap is
   at least 2 d + the box's own length, with d = 4/3 (far edge + 5/4 (hair
   + half the arm's stroke)). Here the far edge is the box's x past E, and
   d is the depth below the corner at which the arm keeps a hair beyond its
   stroke from that edge at right angles, as `apexBound` measures. Each box
   is centered in its gap by its own length, as `centeredBetween` centers
   it.
7. (Coordinator, revision 6, step 7) The last line stands an even number
   of lattice steps below the first, so the apex is halfway and both arms
   have the same run. The last conjunct's candidates, in `ForkStack` and in
   `ReserveBelow`'s search, step by two lattice steps.
8. (Owner, 2026-12-19, option A) A fork that closes with a correlative
   ("Both ... and") follows *Higher Lessons* p. 39: it keeps today's frame
   (the joiner inside the corners, `apexBound`'s push, the outer lines
   running on past the joiner to their arms, today's label placement).
   Rulings 1 to 3 still apply to it: its lines run flush to E, centered,
   and its joiner stands a hair and half its stroke past E (today's
   `edgesOf` spacing, with E in place of the greatest extent), the outer
   lines running on from E to their arms.
9. (Coordinator, task review F3) Two things are kept apart. A conjunct's
   *span* is the solved line from the fork's common start S to E: it is
   flush, and its words are centered on it. A conjunct's *drawn line* is
   the span plus the frame's extensions, which this task keeps only where
   ruling 4 or 8 says so: on a correlative fork, the outer lines run on
   from E to their arms and the inner lines end at the joiner, a hair and
   half its stroke past E; on a fork that opens and closes, the outer
   lines start at the opening arms (`lineOf`'s `outerFrom`) and the inner
   ones at the opening joiner, as today. On every other closing fork the
   drawn line is the span.
10. (Coordinator) No x of a conjunct depends on the stacking. The apex, the
   merged segment and what hangs from it depend on it, as today.
   `ForkHeights`' rounds solve again each round, and its bound adds the
   new rooms.
11. (Coordinator) Nothing else moves: opening forks, ports and their runs
    (G2e2), the arms' angle (G3), a phrase's object's line.
12. (Coordinator) The fidelity check is not changed, and its handwritten
    fixtures and their mutant expectations
    (`scripts/fidelity-forks.test.mjs`) stay as they are (task review F8).
    Its ledger loses the entries that now pass: C16's F4 and F8, C19's F4
    parts "stalk", "bud" and "seed" and its F8 parts at "0: fork". It gains
    nothing. Any other measurement that changes is listed in the handoff
    with its reason and shown to the owner, among them an F9 whose key
    changes because a fork crosses 7 T: the arm's angle is unchanged, and
    the handoff names the old and the new key (as G2d ruling 16).
13. (Coordinator, task review F1) The drawings' independent collision
    oracle (`Test.DrawingChecks`, `Test.DrawingShapes`, `Test.Metrics`)
    measures a closing fork's labels by ruling 5's ink box, computed in the
    test from the metric's `tallLetter` and descender table independently
    of the layout's code, and every other text by the font box as today.
    It keeps every pair it checks and every clearance it requires.
14. (Coordinator, task review F4) A conjunct's pending clause is placed
    least at the conjunct's own widths (ruling 2) and may stand lower than
    least once its stretch re-centers. `Test.RelativeDrops` and
    `Test.RelativeGeometry` check, for a clause inside a closing fork's
    conjunct, least depth at that first placement and clearance in the
    final drawing; elsewhere they check as today.

## Input domain

Every analysis Pinnule accepts, in EB Garamond and in the fixed test
metric.

## Tests

Red first.

| Fact | Must also fail on |
|---|---|
| Every conjunct's span (ruling 9) on a closing fork runs from S to E, with E computed in the test from the witnesses' solved lengths; each drawn line is its span plus exactly the extensions ruling 9 lists, a three-conjunct correlative's inner line included | each line its own length (ragged); today's joiner past all content; an extension where ruling 9 has none |
| Each word on a closing fork's line is centered on it within half a unit, the shorter lines' included | words where the solve left them on a shorter line (G2d ruling 8) |
| Rows: an upper conjunct's deep phrase stays half the joiner's stroke and 1/16 em inside E; the last conjunct's runs past it (C16, "of hinges") | the last conjunct walled; no wall; walling only below the line, or only above |
| A lower conjunct's content above its line stays inside the joiner; the first conjunct's above its line does not count | walling the first conjunct above its line |
| The joiner on the corners: every line, inner and outer, ends at E; the dashed line's ends are on the corners (F8 0) | the joiner a hair past E; outer lines to `apex - armRun` |
| The labels' floors: the first and last gaps' labels keep a hair beyond the arm's stroke at right angles, for "and", "or", "(and)" (with its descender) | a horizontal margin from a zero-width arm |
| The apex on the lattice, halfway: both arms have the same run | the last line an odd number of steps down |
| A correlative fork (C11) keeps today's frame, its lines flush and centered | the corners' frame for it |
| A fork that opens and closes: lines flush from the opening joiner's side to E, content inside both, closing arms from the corners | content left of the line's start; the closing apex past content |
| A conjunct with a pending clause (DS05, "The man who knows and the woman agreed"): the clause inside the joiner, the upper line lengthened for it | the clause placed after the solve, crossing the joiner |
| No conjunct x depends on the stacking: one fork with its rooms forced to two depths gives the same x for every conjunct shape | any x read from the offsets |
| Extension (F5): an upper conjunct of two stretches whose span is shorter than E: only its last stretch grows, its first keeps its solved width, its last stretch's words and modifiers move right by half the extra (rounded down) together, and a last stretch that is a fork slot keeps its offset and gaps | the extra spread over every stretch; the lexicographically least widths at E; the words moved and the modifiers left; a fork slot re-centered |
| A word group re-centers as one: a conjunct whose last stretch holds a noun with a simple appositive (G2d ruling 13) | the noun alone centered |
| Label floors (F6), with mixed labels ("or" in the first gap, "(and)" in the last of three): each floor binding, the first gap set by its own label and the last by its own; a label's baseline at exactly half the joiner, a hair and its ink descent past the joiner, asserted from the metric in the test; "(and)"'s descender in EB Garamond or in a test metric with a descender table | a floor from the wrong gap's label; a baseline the font's whole descent past the joiner; a descent of 0 for a descending label |
| The last line's search (F6): a fork whose first even candidate meets a ray from above, and whose next odd candidate would clear it, takes the next even one | stepping by one lattice step; stopping at the first candidate |
| The least even depth: a fork whose floors give an odd number of steps takes the next even one, and no less | rounding down; rounding two steps up |
| A clause moves with its stretch (F7): a conjunct whose stretch re-centers by a known distance moves its clause's shapes, connector ray, shelf, reservations and ports by exactly that distance; and the held line's polygon does not change the solved width (the same conjunct with and without it solves alike) | moving the shapes alone; the held polygon counted as content |
| `ForkHeights` settles (F7): a closing fork holding coordinated modifiers settles, with its rounds counted and the count asserted | an unbounded loop; a count not asserted |
| Witnesses (solver terms: margin 1, half the joiner 1, so the end row's bound is the content's right + 2; certified by brute force) | the bare G2d solve |

**Witnesses.** Bands as in G2d's witnesses (0 the line's band, positive
below):

- W1, an upper conjunct: one stretch, s 4, L 6, (0, 4) in band 0, (0, 20)
  in band 2. Answer 39 (bare G2d: 6).
- W2, the last conjunct: s 3, L 5, (0, 3) in band 0, (0, 25) in band 2.
  Answer 6, set by band 0 alone (bare: 5).
- W3, an upper conjunct of two stretches: s 2, 2; L 5, 5; stretch 0 (0, 2)
  in band 0, (0, 20) in band 2; stretch 1 (0, 2) in band 0, (0, 3) in
  band 1; a divider in bands 0 and 1. Answer 5, 18: the first stretch
  keeps its least width, and the second grows.

**Existing tests.** Tests that pin a closing fork's lines, joiner, apex or
labels describe what rulings 1 to 8 change: the `Test.Features.Layout*`
fork tests, `Test.Features.LayoutCenteredExtensions` (it requires today's
uncentered short conjunct), `Test.ForkWorking` (C17's worked coordinates,
with one depth rule for opening and closing forks: split it), the
`Test.Features.LayoutForkStackLeast` oracle (keep its four-unit steps for
opening forks and add the closing fork's even steps), the oracles of
rulings 13 and 14, and the corpus and kept drawings' hashes.
`scripts/fidelity-forks.test.mjs` is not among them (ruling 12). Update each expected value by working it out in the test's
comment, never by copying output, and say in the handoff which tests
changed and why. No margin, property size, time limit or word count is
loosened.

## The drawings

1. `node scripts/fidelity.mjs --raw --table` at the base and now: C16 and
   C19's entries in ruling 12 pass; no departure that passes today; every
   measurement made at the base is made now.
2. Before any tracked drawing changes, compare the base and the new
   source on every format-2 JSON analysis under `docs/corpus/`,
   `docs/gallery/` and `test/fixtures/`, each alternative, drawn in EB
   Garamond into `$TMPDIR`, and the fixed-metric drawings
   `Test.CorpusHashes` and `Test.KeptDrawings` write: each that draws at
   the base draws now, with the same texts in the same order. List in the
   handoff every drawing with a closing fork, with its fork's depth in T at
   the base and now, and every drawing that grew wider, with how much.
3. Then run `npm run gallery`, copy the kept corpus drawings `gallery` does
   not write under the procedure on `Test.Corpus.supersededRows` (adding
   no row), update the pinned hashes keeping every path, and remove the
   ledger entries of ruling 12.
4. The supervising session shows the owner the originals beside the old
   and new drawings. Nothing is committed before the owner approves them.

## Rules

- No new dependency. No gate changes.
- No sentence-specific number. Each new constant cites its ruling.
- Bring up to date the notation reference, the comments of `ForkFrame`,
  `ForkLabels`, `ForkStack`, `ForkHeights`, `ForkPlaced` and `HeldLine`
  that describe what changes, and the gallery README.
- Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes`
  and `readable-functional-code` first. Load `gate-integrity` only if you
  write or change a gate, add an exemption, or judge whether a green run
  counts as evidence.
- Files keep to 250 lines and 80 columns.
- This project configures no `tl-test`. Run the check commands directly,
  `npm run build` and `node scripts/fidelity.mjs` among them.
- Run long commands in the foreground with a timeout, or start them in the
  background and wait for the completion notice. Never poll an output file.
- Put every list the handoff needs in the handoff message itself. Leave no
  file in the worktree that is not part of the change.

## Done when

- `npm run format` has run. `npm run check`, `npm run test` and
  `npm run test:slow` pass.
- The handoff has the fidelity table's departures, the drawings that
  changed with their forks' depths, those that grew, the tests changed with
  reasons, the mutants run for the tests table with the assertion each
  failed, and the ledger entries removed.

## Task review

Codex, 2026-12-21 (`mxxgw0qj-mn1d3m`, at `365d539`): eight findings, all
accepted by the coordinator; none reopens an owner decision. F1: ruling
13. F2: ruling 5 (the descent from the font's table; the overshoot above T
an accepted tolerance, the coordinator's call). F3: ruling 9 and the
spans test. F4: ruling 14. F5 to F7: the tests table. F8: ruling 12 and
the existing tests.
