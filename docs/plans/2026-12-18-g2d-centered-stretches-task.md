# G2d: a line's words and modifiers centered between its dividers

Approved by the owner, 2026-12-18, rulings 9 and 11 included; revised after
Codex's task review (`mxtryth3-13dvez`) with the owner's three decisions
(rulings 13 to 15). The fourth part of G2 in
`docs/plans/2026-12-16-print-geometry-design.md` (owner, 2026-12-17), with
the procedure reviewed adversarially three times
(`docs/plans/2026-12-18-g2d-procedure-review.md`) and split by the owner on
2026-12-18: this task is the exact placement of each line; lines lengthened
after it (to a closing fork's joiner, to a port) are G2e's.

## Task

In the print every word stands in the middle of its stretch of line, from
the line's start or a divider to the next divider or the line's end (A5),
and the stretch's modifiers hang as a group centered under it (A11).
Pinnule starts each slot's words a quarter em after its start, hangs the
modifiers from there, and fits the next divider half an em after
everything before it, so words stand left of the middle by 0.5 to 1.0 tall
letters (T) and dividers stand far from what they follow. Place each line's
dividers by the exact shortest line that meets every clearance, then center
each stretch's words and modifiers between them.

## The originals

Measured on the crops in `~/Desktop/pinnule-state/print-measurements/audit/`
(pixels of the crop; the implementer needs neither the crops nor the
scans):

| *Key* p. 75 s. 6 | Word | Stretch | Word's middle | Stretch's middle |
|---|---|---|---|---|
| main line | colonies | 38 to 278 | 157 | 158 |
| main line | were welded | 278 to 588 | 437 | 433 |
| clause line | framed | 580 to 785 | 682 | 682 |
| clause line | which | 785 to 990 | 885 | 887 |

The compound predicate original ("enter | eye", "hit | retina") centers
each conjunct line's words between an arm and a divider, and a divider and
the line's end. Over the *Key*, a stretch's modifiers hang as a group about
centered under it: the first 2.52 T from its start (5th percentile 0.71),
the last 2.83 T from its end (5th 0.64), n = 1771
(`docs/research/2026-12-16-print-proportions.md`, A11).

## What exists today

Checked against `d643f20`:

- `Features.Layout.Line.placedAfter` fits each divider `slotGap` (half an
  em) after everything before it in every band (Kennedy's contours), then
  the next slot after it; `LineDescenders.clearAcross` moves the next slot
  on until slants and descenders clear, a descender allowed on either side
  of a slant; `RaisedFloor` raises a floor for relative adverbs.
- `Features.Layout.Slot` sets the words `wordPadding` (a quarter em) after
  the stretch's start and hangs the branches from there
  (`Attachments.placedBranches`).
- `Features.Layout.ObjectCenter` centers a preposition's object's words and
  modifiers by one distance (G2c); that line has no divider and is not
  changed here.
- `ForkPlaced` lays out each conjunct's line with `Line.lineAt`.
- After a line is placed, `PortRun`, `PortFloor`, `CenteredPort`,
  `HeldLine` and `ForkFrame` may lengthen it.
- The fidelity check measures F4 (a level word's center against its
  stretch's) and has no fact for A11.

## Rulings

1. (Owner, 2026-12-17) Each stretch has at least 0.5 T of line beside its
   words, on each side, and its words stand centered on it (A5).
2. (Owner, 2026-12-17) A stretch's modifiers hang as a group centered under
   it, the first attachment at least 0.7 T after its start and the last at
   least 0.64 T before its end (A11). Words and modifiers are centered by
   one distance, as G2c centers a phrase's object, so their arrangement does
   not change as the stretch grows (coordinator, from review 1, F3). What is
   centered is the words' advance bounds and the attachments, as
   `ObjectCenter` does; F4 measures ink, within its tolerance of 0.4 T.
3. (Owner, 2026-12-17 and 2026-12-18) A divider stands 1/16 em clear of the
   last modifier's word and of every other shape, and the shapes of
   neighboring stretches keep 1/16 em apart in every band. `slotGap` goes.
4. (Owner, 2026-12-18) A line's widths are the exact shortest line: the
   least total length at which every clearance of these rulings holds; ties
   to the lexicographically least widths from the left, then the least fork
   offsets from the left (review, revision 3). The integer program
   (coordinator, task review F4):
   - Variables per stretch k: its width W_k and, for a centered stretch, its
     centering distance d_k, an integer with 2 d_k <= W_k - s_k <= 2 d_k + 1
     (s_k the centered span's width), the stretch's content standing at
     S_k + d_k; for a fork, its extra offset u_k >= 0 beyond the 0.5 T stub
     and its remaining width v_k, W_k = stub + u_k + v_k.
   - Rows: every clearance between a pair of shapes (content and content,
     content and a divider, content and the line's end) is a lower bound on
     a sum of the variables, written so that every coefficient but those of
     the centering pair is nonnegative; per pair of stretches, or divider and
     stretch, and per kind, only the band with the greatest bound is kept.
     Own rows: padding, insets, the fork's stub and right side.
   - A first answer: the left-to-right rule of the review's first draft
     (grow a stretch, or move its left divider, until clear) always ends,
     since every gap grows without bound as widths grow; its total bounds
     every variable, so branch and bound searches a finite box and ends.
   - Each node's relaxation is solved exactly by the simplex method on the
     relaxation's dual (Dantzig), from its origin, with Bland's rule (1977):
     the entering column is the least-indexed one with a negative reduced
     cost, the leaving row the least ratio, ties to the least-indexed basic
     variable. A node whose dual is unbounded has no answer and is dropped.
     Branch and bound (Land and Doig, 1960) branches on the first fractional
     variable, keeps a node only while its bound can still match the best
     answer (equal totals are kept for the tie-break), and then fixes the
     total and minimizes each width, then each fork offset, in turn.
   No floating point; exact rationals on `BigInt`. The review's revision 3
   (`docs/plans/2026-12-18-g2d-procedure-review.md`) is the reviewed form of
   this program with parities in place of d; the witnesses below are its
   certified answers.
5. (Owner, 2026-12-17, G2c ruling 4) Where a modifier's slant would come
   within 1/16 em of a descender of its own stretch's words, the group
   moves right by the least distance that clears, and the stretch grows so
   that the words stay centered.
6. (Owner, 2026-12-18) A fork as a slot keeps its shape relative to its
   apex and is not centered. Between a divider and the fork there is at
   least 0.5 T of line; the solve may give more, if that makes the line
   shorter. The fork clears the next divider by 1/16 em.
7. (Owner, 2026-12-18) A fork's conjunct lines are solved the same way, an
   arm's end counting as a stretch's start or end.
8. (Owner, 2026-12-18) A line lengthened after its solve (`PortRun`,
   `PortFloor`, `CenteredPort`, `HeldLine`, `ForkFrame` carrying a line to
   its joiner) is lengthened as today and does not re-center. G2e changes
   that.
9. (Coordinator) A word's descenders are part of its stretch's shapes in
   the bands they reach. The present allowance of a descender on either
   side of a slant (`LineDescenders`) is not kept on lines with dividers:
   the band rows ask for clearance on one side. Show the owner any drawing
   that grows because of this.
10. (Coordinator) Nothing else moves: slants, marks, tails, the phrase
    figure, a phrase's object's line, relative clauses' placement below.
11. (Coordinator; criterion by the owner, 2026-12-18) The fidelity check
    gains A11 as a fact: per stretch with modifiers, on a line with
    dividers or a phrase's object's line, three measurements: the first
    attachment's inset (at least 0.7 T), the last's (at least 0.64 T), and
    the group's center against the stretch's center (within F4's tolerance,
    0.4 T). The check's tests pin the number of stretches it measures and
    of measurements it makes on the corpus, have fixtures for plain
    modifiers, prepositional phrases and joined modifiers, and kill mutants
    that omit the fact, omit one inset, or measure a group against the
    wrong stretch, each failure naming the measurement. Changing the
    fidelity check is this task's one change to a gate (task review F10).
12. (Coordinator, task review F5) Every clearance today's placement counts
    is a row of the same kind: occupied bands, reserved rays and shelves
    (`Domain.Fragment.placement`, `Domain.Reserve`), `RaisedFloor`'s column
    and height-specific clearance, and the run `SlotClauses.portedAtEnd`
    adds before the solve (part of the stretch's own width). A port and a
    pending clause's anchor move with their stretch's content, by its one
    distance. Each keeps its present test.
13. (Owner, 2026-12-18, task review F6) Where a slot holds more than plain
    words, its words are what is centered: a noun's words with a simple
    appositive's words and parentheses; a compound appositive's fork keeps
    its shape beside the noun and moves with it; a relative adverb's raised
    slant moves with its words. A conjunct line with no divider centers
    between its arms' ends (ruling 7). A phrase's object's line keeps G2c's
    centering, `CenteredPort` included.
14. (Owner, 2026-12-18, task review F2) A stretch lengthened after its
    solve (ruling 8) keeps its F4 entries in the ledger exactly as they
    stand; any A11 departure on it is added to the ledger with the reason
    "lengthened after the solve: G2e". Every other F4 on a line with
    dividers passes.
15. (Owner, 2026-12-18, task review F3) A group moved right by ruling 5 is
    an A11 departure added to the ledger with the reason "moved right to
    clear a descender (G2c ruling 4)". These and ruling 14's are the only
    entries the ledger gains; the handoff lists each.
16. (Coordinator, task review F12) A measurement that stops applying
    because the geometry changed, an F14 where the divider no longer meets
    the last subject modifier, or an F9 whose key changes as a fork
    crosses 7 T, is listed in the handoff with its reason, and shown to the
    owner; any other measurement the base makes and the new tree does not
    blocks.

## Input domain

Every analysis Pinnule accepts, in EB Garamond and in the fixed test
metric.

## Tests

Red first.

| Fact | Must also fail on |
|---|---|
| Each word on a line with dividers is centered between them within half a unit, on the main line, a clause's line and a conjunct's line | words a quarter em after the start (today); centered in the slot's own extent (G2c's trial) |
| A stretch's modifiers hang centered by the same distance as its words, the first at least 0.7 T in, the last at least 0.64 T | a group starting under the words' start; the two centered by separate roundings; an inset of 0.69 T |
| At least 0.5 T of line beside each word | a quarter em |
| A divider is 1/16 em clear of the last modifier's word; neighboring stretches' shapes 1/16 em apart in every band | half an em; a touch |
| The exact shortest line on the certified witnesses below, in the solver's own terms, and E1 again as a sentence (a subject whose deep phrase runs under the object grows the verb's stretch) | the greedy rule (object's stretch grows); always moving the left divider |
| Ties go to the lexicographically least widths | any other tie-break |
| The solve against an independent brute force: generated small lines (three to four stretches, short and long shapes, middle stretches often empty in deep bands, leaning dividers, forks), the least total and the widths equal | a solver that drops the rows of stretches two apart; one that rounds a relaxation instead of branching |
| The simplex against an independent rational vertex enumeration on generated small programs, rows with negative entries and right-hand sides included, degenerate pivots, infeasible branches and the centering pair's signed rows | reading the answer from the wrong row; an infeasible node kept |
| Bland's rule ends on Beale's cycling example (1955), which cycles under the largest-coefficient rule, within a bounded number of pivots | the largest-coefficient rule |
| A fork after a stretch whose deep phrase runs under it stands further in, and the line is shorter than with the fork at 0.5 T (the fork witness) | the fork pinned at 0.5 T; a fork offset tie broken otherwise than least |
| A fork's conjunct lines center their words | conjunct lines left as today |
| A line run on to a port or a joiner keeps its words where the solve put them | words re-centered on the lengthened line |
| Rule 5: a descender over the stretch's own first slant moves the group right and grows the stretch, the words still centered | the group left over the descender; the words moved with the group |
| The fidelity check's A11 fact finds a group 0.41 T off center, a first inset of 0.69 T and a last of 0.63 T, and passes 0.4, 0.7 and 0.64 | the fact omitted; one inset omitted; a group measured against the wrong stretch |
| Boundaries: padding, both insets and both clearances one unit short fail and exactly met pass; words of odd and even widths centered within half a unit; a group moved by ruling 5 exactly as far as clears; a fork at exactly its stub | a group moved one unit further than needed; a clearance one unit short accepted |

**Witnesses** (solver's terms: margin 1; per stretch its centered span s,
its own least width L and its shapes per band as (lo, hi) from the content's
origin; dividers upright in the bands given; certified by brute force, no
shorter line exists):

- E1: s 0, 0, 0; L 7, 7, 7; stretch 0 has (0, 2) in band 0, (1, 4) in 1,
  (2, 30) in 2; stretch 1 (0, 2), (1, 3); stretch 2 (0, 2), (1, 3), (2, 5);
  dividers in bands 0 and 1. Answer 9, 20, 8 (37).
- Far pair: four stretches, s 0, L 6 each; stretch 0 (0, 20) in band 2;
  stretch 2 (0, 0) in band 2 and (0, 20) in band 3; stretch 3 (0, 0) in band
  3; dividers in bands 0 and 1. Answer 6, 6, 25, 16 (53).
- Fork: stretch 0 s 0, L 6, (0, 20) in band 3; stretch 1 a fork, stub 2,
  right side 6, L 7, (0, 5) in bands 0 and 3; divider in bands 0 and 1.
  Answer 6, 24, the fork 16 beyond its stub (30).
- Line A: s 0, 0, 0; L 2, 2, 2; stretch 0 (0, 20) in band 3, stretch 2
  (0, 0) in band 3; dividers in band 0. Answer 2, 19, 2 (23).

**Existing tests.** Tests that pin positions on lines with dividers
(`Test.Features.Layout*`, the corpus and kept drawings' hashes, fork and
clause tests) describe what rulings 1 to 4 change. These in particular (task
review F11), each keeping what else it guarantees:
`LayoutComplementClearance` (a one-unit `slotGap` and a locally least
divider: now the solve's clearance), `RelativeLevels` and `RelativeGeometry`
(DS04's divider beside the ray: recomputed under the solve),
`LayoutComposition` (the old placement order), `LayoutDescendersBounds` (a
fork's apex beside overhanging ink: ruling 9 applies to it), `LayoutStyle`
and `LayoutSettings` (the `slotGap` setting, which goes), and
`scripts/fidelity-lines.test.mjs` with its fixture
`scripts/fixtures/fidelity/simple.svg` (zero departures; the fixture's
modifier is 22 units off center and is corrected to meet A11). Update each
expected value by working it out in the test's comment, never by copying
output; say in the handoff which tests changed and why. No margin, property
size, time limit or word count is loosened.

## The drawings

1. `node scripts/fidelity.mjs --raw --table` at the base and now: every F4
   on a line with dividers passes; A11 is measured and passes; no departure
   that passes today; every measurement made at the base is made now.
2. Before any tracked drawing changes, compare the base and the new source:
   every format-2 JSON analysis under `docs/corpus/`, `docs/gallery/` and
   `test/fixtures/` (278 files, 290 alternatives, 115 distinct by content),
   each alternative, drawn by the command in EB Garamond into `$TMPDIR`,
   paired by file and alternative; and the fixed-metric drawings
   `Test.CorpusHashes` and `Test.KeptDrawings` write, each built in its own
   writable copy. Each one that draws at the base draws now, with the same
   texts in the same order. List in the handoff the drawings that grew
   wider than at the base, with how much.
3. Then run `npm run gallery`; copy the kept corpus drawings `gallery` does
   not write from `.build/corpus/` by hand under the procedure on
   `Test.Corpus.supersededRows`, adding no row to that list; update the
   pinned hashes, `test/fixtures/p2-t05-svg-baseline.json` among them,
   keeping every path; remove from the ledger the entries that now pass,
   changing nothing else in it.
4. The supervising session shows the owner originals, old and new drawings.
   Nothing is committed before the owner approves them.

## Rules

- No new dependency. The fidelity check's new fact is the only gate change.
- No sentence-specific number. Each new constant cites its ruling.
- The solver is pure arithmetic: put it in `Domain`, as its own modules,
  each citing its published source (Dantzig's simplex, Bland 1977, Land and
  Doig 1960) and saying what it departs from them.
- Bring up to date the notation reference, the gallery README and the
  comments that describe slot spacing.
- Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes`,
  `readable-functional-code`, `decision-core-architecture` and
  `compose-published-primitives` first. Load `gate-integrity` only for the
  fidelity check's new fact.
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
  changed and those that grew, the tests changed with reasons, the mutants
  run for the tests table with the assertion each failed, and the ledger
  entries removed.

## Task review

Codex, 2026-12-18 (`mxtryth3-13dvez`): twelve findings, all accepted. The
owner decided F2 (ruling 14), F3 (rulings 11 and 15) and F6 (ruling 13).
F1: the witnesses and Bland's rule are stated here; the procedure review is
in the tree. F4: ruling 4. F5: ruling 12. F7 to F9: the tests and
witnesses. F10: ruling 11. F11: existing tests. F12: ruling 16.
