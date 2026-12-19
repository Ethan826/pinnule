# G2d: a line's words and modifiers centered between its dividers

Approved by the owner, 2026-12-18, rulings 9 and 11 included. The fourth
part of G2 in `docs/plans/2026-12-16-print-geometry-design.md` (owner,
2026-12-17), with the procedure reviewed adversarially three times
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
   not change as the stretch grows (coordinator, from review 1, F3).
3. (Owner, 2026-12-17 and 2026-12-18) A divider stands 1/16 em clear of the
   last modifier's word and of every other shape, and the shapes of
   neighboring stretches keep 1/16 em apart in every band. `slotGap` goes.
4. (Owner, 2026-12-18) A line's widths are the exact shortest line: the
   least total length at which every clearance of rulings 1 to 3 and 5 to 7
   holds, ties to the lexicographically least widths from the left. The
   procedure is revision 3 of the review, for one line, with each stretch's
   centering distance an integer variable d (2d at most W - s, W - s at most
   2d + 1) in place of the parities:
   - every clearance is a lower bound on a sum of variables with
     nonnegative coefficients; per pair of stretches, or of a divider and a
     stretch, only the band with the greatest bound is kept;
   - the least is found by branch and bound (Land and Doig, 1960) on the
     rational relaxation, solved exactly by the simplex method on its dual
     (Dantzig), whose origin is feasible, with Bland's rule (1977) against
     cycling; then, the total fixed, each width least in turn.
   No floating point; exact rationals on `BigInt`.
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
11. (Coordinator) The fidelity check gains A11 as a fact: per stretch with
    modifiers, the first attachment's inset, the last's, and the group's
    center against the stretch's center. Changing the fidelity check is
    this task's one change to a gate.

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
| The exact shortest line: a subject whose deep phrase runs under the object grows the verb's stretch, not the object's (review 1, E1, in a sentence) | the greedy rule (object's stretch grows); always moving the left divider (review 1, E2) |
| Ties go to the lexicographically least widths | any other tie-break |
| The solve against an independent brute force: generated small lines (three to four stretches, short and long shapes, middle stretches often empty in deep bands, leaning dividers, forks), the least total and the widths equal | a solver that drops the rows of stretches two apart; one that rounds a relaxation instead of branching |
| The simplex against an independent rational vertex enumeration on generated small programs, rows with negative entries and right-hand sides included | Dantzig's largest-coefficient rule without Bland's; reading the answer from the wrong row |
| A fork after a stretch whose deep phrase runs under it stands further in, and the line is shorter than with the fork at 0.5 T (review 2, F1) | the fork pinned at 0.5 T |
| A fork's conjunct lines center their words | conjunct lines left as today |
| A line run on to a port or a joiner keeps its words where the solve put them | words re-centered on the lengthened line |
| Rule 5: a descender over the stretch's own first slant moves the group right and grows the stretch, the words still centered | the group left over the descender; the words moved with the group |
| The fidelity check's A11 fact finds a group off center, a short first inset and a short last inset | |

**Existing tests.** Tests that pin positions on lines with dividers
(`Test.Features.Layout*`, the corpus and kept drawings' hashes, fork and
clause tests) describe what rulings 1 to 4 change. Update each expected
value by working it out in the test's comment, never by copying output;
say in the handoff which tests changed and why. No margin, property size,
time limit or word count is loosened.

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
