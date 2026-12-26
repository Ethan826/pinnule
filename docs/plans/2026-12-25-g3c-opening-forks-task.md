# G3c: opening forks at the print's angles, their lines on the dashed line

Approved by the owner, 2026-12-25. Last of three tasks for G3
(`docs/plans/2026-12-25-g3-forks-procedure.md`, approved the same day). G3a
(`aaed12d`) made the arms' slope an argument, and G3b (`ead8744`) built
the procedure for forks that only close. This task builds it for forks that open.
Roles, by the owner's word of 2026-12-25: Codex runs the task review, implements
and makes every correction; Claude runs every review, the gate included.

T is a tall letter (`Style.tallLetterOf`). A fork's depth runs from its first
line to its last, center to center. R, F and L are a slope's run, fall and
length. A "both-sided" fork opens and closes. "New layout" and "kept layout" are
defined in ruling 1.

## Task

A fork that opens still has G2e1's drawing. Its arms run at 53.13 degrees and
are as heavy as its lines. Its lines start at their arms, and the dashed line
stands apart from the corners, up to 2.06 T inside them. Its conjunctions read
down the page, where the print's read up, and an understood one is "(and)",
where the print has "x". Draw these forks as the procedure says, and leave as
they are the ones the procedure keeps.

## The originals

The implementer needs no scan. The procedure's "What the print does" cites them.

| Fact | Where |
|---|---|
| The lines of an opening fork start together on the dashed line and mostly end ragged; each word is centered on its own line | 50 crops of the *Key* |
| The dashed line runs corner to corner, and the conjunction stands on the apex's side of it, reading upward | the same |
| An understood conjunction is "x" | C19's object, *Key* p. 50 no. 12; C23's fork, scan page n65 |
| A middle line of three is level with the apex | 11 forks |
| Arms are light, gentle on low forks and steep on tall ones | 105 forks |
| A fork that opens and closes ends flush | "took / held", *Key* p. 49 no. 8 (H08) |

The owner saw three bare opening forks beside their originals on 2026-12-25
(`sheet3.png`). The coordinator owes them, before landing, every changed drawing
beside today's and beside its original, and each kind of joint enlarged.

## What exists today

Checked against `9d67a80`.

- `Fork.forkParts` chooses `ClosingArms` for a fork whose sides are `Closing` and
  `CornerArms forkArm` for the rest. `ForkArm` holds the type, the choice of
  slope, the arm's stroke and `tuckedStart`, the start of an arm hidden in its
  line.
- `ForkPlaced.conjunctLine` gives rows to forks that close alone, and
  `ForkRows.rowsFor` has a start row for both-sided forks, whose bound leaves no
  room for a dashed line at the start of the line.
- `ForkFrame.edgesOf` puts an opening fork's joiner a hair and half its stroke
  before the least left edge of the conjuncts. `ForkApex.apexBound` puts the
  apex where the arms clear the label boxes. `ForkLines.lineOf` starts an outer
  line at its arm.
- `ForkHeights.offsetsFor` stacks opening forks with `stackedClear`, which puts
  the last line on the lattice at any number of falls and keeps a floor as it is
  given. `stackedClosing` and `stackedEvenThree` round floors up to the lattice.
- `ForkLabels` places a label on either side of the joiner (`sideOf`), and
  `ForkDraw.labelPiece` draws every label `downward`. `Domain.Primitive` has no
  upward direction.
- `Appositives.forkJoinerLabel` writes "x" on forks that only close.
- `ForkDraw.stretchPiece` draws an opening arm and its line as one `Corner`, and
  a both-sided line's closing arm as a stroke of its own.
- A conjunct's clauses are placed after its line is solved on a fork that only
  opens (`planFor`), and before it on one that closes.
- The fidelity check splits F9 at 7.0 T.

## Rulings

Settled.

1. (Owner; the test by the coordinator) A fork that opens keeps today's layout
   if it has a correlative, or if a relative clause is still pending when one of
   its conjuncts' lines is measured. The second is decided before any line is
   measured, by a walk of the diagram like `InPlace.forkHolds`, in a module of
   its own: a clause counts on a conjunct's own words, on a complement or object
   on its line, and on the object of a phrase hung there at any depth; one inside
   an inner fork's conjunct does not count for the outer fork, and one on the
   inner fork's shared modifiers does; one on the fork's own shared modifiers
   does not. "Pending" means pending on the conjunct's parts as they are first
   measured, before `LineClauses.prepareClauses` places any clause: on a
   both-sided fork the solved line shows none. A kept fork places its clauses when
   it does today, a both-sided one before its lines are solved. Every other fork
   takes the new layout. `forkParts` makes the choice
   once, as the closed type it has now, and nothing downstream asks for it again.
2. (Coordinator) The kept layout is unchanged in its slope of (3, 4), its heavy
   cornered arms, its edges, rooms, stacking and `apexBound`. Two things change:
   an understood conjunction is "x" (procedure, step 3), and in a fork kept for a
   clause the conjunctions read upward. A correlative fork's labels read as they
   do today, since the owner kept its layout whole. "Kept" is of today's rules:
   "x" is measured as any label is, so a kept fork that had "(and)" may be
   shallower and its apex nearer. A kept fork with no understood conjunction has
   every stroke and every word where it is today, and only its conjunctions turn,
   each centered in the box it has now. This settles the procedure, whose step 1
   changes the labels of these forks and whose note on tests keeps the "bells"
   drawings byte for byte: step 1 holds, and in the "bells" drawings with a fork
   that opens the conjunction alone changes.
3. (Procedure, step 2) Lines on an opening side. The dashed line stands at x = 0,
   where every conjunct line starts. Content on a line, in the bands
   `ForkRows.inside` names, keeps a hair and half the joiner's stroke from it. A
   fork that only opens keeps each line's own length. A both-sided fork gives
   every line the longest one's length, by the closing rows and the common width
   it has now, and has a dashed line at its opening side only. Its closing rows
   keep content a hair from the end, as today.
4. (Procedure, steps 4 to 7) Rooms, stacking, the angle and the sliding of labels
   are those of G3b's rulings 2 to 6, for forks that only open and for both-sided
   ones: one largest room for every gap; three lines at one gap; two lines, or
   four or more, with the last at an even number of falls; (20, 21, 29) up to a
   depth of 7.4 T and (33, 56, 65) above it; no line ever higher than an earlier
   stacking put it. Both sides of a fork take one slope. Use the functions G3b
   built, and rename any whose name says "closing" and is no longer true.
5. (Coordinator) Labels on an opening side stand on the apex's side of the dashed
   line, inside the triangle, and read upward, (0, -1): the mirror image of a
   closing side's, with the letters' feet toward the dashed line as the print
   has them. Rooms use the label box of a closing side (`ForkWritten.labelOf`): a
   tall letter high, as deep as its deepest descender, as long as its advance. A
   glyph that passes its own advance, as "f" does, can pass that box on either
   side of a fork; the procedure leaves glyph shapes out, and this task does not
   change it. Because the reading direction
   turns, the letters' ascent and descent change sides, and so do a label's start
   and end: every function that takes a box or a bound from a label takes its
   direction from the label and never assumes `downward`.
6. (Procedure, step 8) The apex stands one arm's run outside the dashed line on
   an opening side, and one run past the common end on a closing side, exactly
   halfway down. A middle line starts at the dashed line.
7. (Owner) Arms are light, solid and of `Secondary`'s width, and meet their lines
   with no notch, at every corner of the new layout. At a heavier line, an arm
   starts inside the line by `tuckedStart`, mirrored on an opening side. At a line
   as light as the arm, line and arm are one mitered corner. Where such a light
   line has an arm at both ends and is drawn in one stretch, all three strokes are
   one open polyline with two mitered corners, a primitive of its own; two
   corners set end to end would show a joint. Every corner takes the fork's own
   slope.
8. (Coordinator) `ForkHeights`' header argues again that the rounds end, for
   opening forks as well, whose rows now depend on the line's height and place in
   the stack.
9. (Coordinator) `LineShapes.closingArm` finds a closing arm by its mirrored
   partner at their common end. An opening fork's lower arm falls to the right on
   the modifiers' slope when the fork is steep, and leaves the end of the merged
   line, where searches for slants look first. No search may take it for a slant.
   Its partner rises from the same start. Show it for each caller of
   `hangingSlants` and `modifierSlants`.
10. (Coordinator) The independent oracles read the new forks without the layout's
    code: arms as strokes or mitered corners at either slope on either side, the
    corner as the line's end, labels by their own direction. They keep every pair
    they check and every clearance they require. Kept forks are still read as
    corners at (3, 4).
11. (Owner, 2026-12-25) The fidelity check's F9 moves from 7.0 to 7.4 T with its
    bounds kept: `targets.json` (`upTo`, `above` and the measures' names),
    `gentleForkHeight` and its comment, and the names and heights in
    `fidelity-forks.test.mjs`, `fidelity-mutant-cases.mjs` and
    `fidelity-mutants.test.mjs`; both names in `forkFacts` and in the list of
    measures in `fidelity-facts-lines.mjs`. The print-geometry design's two rows
    on fork arms and its paragraph on the limit take the procedure's numbers: 85
    samples up to 7.4 T, of which 11 fall outside the bounds, and 20 above, of
    which 4 do. Nothing else in the check changes. Its reader can give the one
    dashed line of a both-sided fork to both apexes. None of its 14 sentences has
    such a fork, so the PureScript oracles answer for both-sided forks.
    `departures-start.json` is pinned and stays as it is.
12. (Coordinator) The ledger loses exactly the 23 parts marked G3: C19's twelve
    (F4, F8, F9, F10, F18 and F20, two each) and C23's eleven (the same facts,
    two each, with one for F20). It keeps the other 17 and gains none. If any of
    the 23 still departs, or anything else changes, stop and report it.

## Input domain

Every analysis Pinnule accepts, in EB Garamond and in the fixed test metric.

## Tests

Red first. Work out each expected value in the test, never by copying output.
Register new specs through a group the fast tier already runs.

| Fact | Must also fail on |
|---|---|
| The walk of ruling 1 agrees with the clauses pending on every conjunct's parts before any is placed, over generated forks nested in forks, phrases and appositives. One case for each clause of the ruling, one on a direct object, one on a complement, one on a both-sided predicate whose own object has the clause, and one fork with both a clause and a correlative | an inner conjunct's clause counted for the outer fork; the inner fork's shared modifiers missed; the fork's own shared modifiers counted; a clause two phrases down missed; the clauses read off the solved line |
| A fork kept for a clause, with a written conjunction: every stroke and word is where it is today, and only the conjunction's direction and start differ. A correlative fork that opens has the same drawing as today. With an understood conjunction, each kept fork has "x", in a case where today's "(and)" sets the room and the apex | the new layout chosen for either; "x" left out of either; a correlative's labels turned |
| Every conjunct line of a new opening fork starts at the dashed line, found by its own end and not from the arm, and the dashed line runs from corner to corner | today's edges; an outer line started at its arm; a dash that stops short at one end |
| Content at each line's start keeps exactly the hair and half the joiner's stroke where the row binds: in the baseline band, in a band below a line that is not last and in one above a line that is not first. Content above the first line and below the last crosses the dashed line's x where it can. On a both-sided fork a closing row binds in one case | half the joiner's stroke left out; no start rows; rows for the bands above the first line or below the last; no closing row |
| A fork that only opens keeps each line's own length, each asserted. A both-sided one gives every line exactly the longest length, and draws one dashed line | common lengths for both; ragged for both; a length one unit more; a dash at the closing side |
| The angle, in a metric where a lattice depth falls on exactly 37 T / 5 and at the next even depth, on an opening and on a both-sided fork | a limit of 7.0; `>=` for `>`; the closing side given the other slope |
| Three lines, opening and both-sided: the middle line is level with the apex, bare and with content on each line in turn, and the gap is the least that clears | the opening stacking of today; one fall more |
| Four and five bare lines whose labels need different rooms, opening and both-sided, through the whole layout: every gap is the largest room, the last more by less than 2 F. Content that widens one gap leaves the others | each gap sized by its own label; every gap widened with the one; every gap one unit more |
| Rooms on an opening side at both slopes: a gap of a fork of two, an outer gap of three and an inner gap of four each follow G3b's formula | the two-line room for three lines; d rounded in parts; the line's stroke for the arm's in d |
| A fork measured in place that turns steep: every offset is asserted, its last line is on the steep lattice at an even number of falls, and no line rose. One case has an inner floor that alone changes the result. In another the later round, stacked with no floors, would be gentle: the test shows that first | a floor kept off the lattice; the inner floor dropped; the slope chosen afresh each round |
| Every label keeps a hair from the dashed line, both arms' strokes at right angles and both lines' strokes, by exact distances from the box of ruling 5. One in the first gap and one in the last slide to exactly d from their corners; one that clears stays centered | ascent and descent left on a downward label's sides; a slide the wrong way; one unit too far; a centered label moved |
| A label on an opening side reads (0, -1). For "and", "or" and "x" the ink, from the font's own outlines, lies in the reserved box, feet toward the dashed line. "p" in a written joiner tells the two sides apart | the text drawn downward in the same box; the baseline at the box's other side |
| Joints at a heavy line, at both slopes, on the first line and the last, on an opening side and on both sides of a both-sided fork: the arm's start is the exact least setback, and its square end is at or behind the line's end face | an arm that starts at the corner; one step fewer; one more; `tuckedStart` not mirrored across; not mirrored down |
| Joints at a light line: one mitered corner on a fork that only opens; on a both-sided fork one polyline of four points with two mitered corners, in the drawing and in the SVG; and an outer line cut by an inner fork, whose two stretches each have one corner | a separate arm; two corners end to end; one miter left out of the bounds, or out of the shapes the clearances use |
| "x" on every kind of fork, each case with an understood conjunction; "(and)" on joined modifiers (C12) | the shared label function changed; "x" left out of forks that only open, then of both-sided ones |
| No search for slants returns an arm of a steep opening fork. One case through each caller, `Attachments`, `ObjectCenter` and `LineDescenders`, has words with descenders beside the arm, and one reaches the arm from the end of another stroke. A true slant beside it still moves for its descender | the exclusion of ruling 9 taken out, in a case that the apexes already left out by `modifierSlants` do not mask |
| An opening fork inside a conjunct of a closing one, the reverse, and a kept fork inside a new one and the reverse: the test finds each fork's arms, lines, labels and slope on its own, asserts how many it found, and checks that all clear by the oracles. A drawing with one inner arm moved, and one with an inner label moved, are reported | one layout read for both; an inner fork passed over |
| A shared modifier before an opening fork clears its arms, its labels and its lower lines' content. In three cases one of these alone sets the apex, and one unit nearer fails | the apex set without the fit |
| Rounds end on an opening fork that holds coordinated modifiers, with the count, the heights measured at and the final offsets asserted | a round forced after the fixed point, under a cap the test sets; a stop one round early |
| The fidelity check's limit is 7.4 T and one unit of the last decimal, both included. At 16 units to the em no printed depth falls on it, so one case uses a size where one does, or calls the function that decides | the limit left at 7.0; `<` for `<=`; the last unit left out |

**Existing tests** that pin an opening fork's arms, edges, labels, depth or
corners describe what these rulings change. Among them are `LayoutForks`,
`LayoutForkWorked`, `LayoutForkSlopeFlow`, `LayoutForkSlopeDraw`,
`LayoutForkStacking`, `LayoutForkStackLeast`, `LayoutComplements`,
`LayoutPrintObjects`, `LayoutReservedForks`, `LayoutReservedSupports`,
`LayoutClosingLabels` (both-sided starts and arms), `LayoutForkSpacing` (its
joiner outside the span becomes a kept fork's), `LayoutCompoundAppositives`,
`LayoutCompoundAppositivePlaces`, `ForkReading`, `CompoundAppositiveReading`,
`DiagramLabels`, `EmbedFont` (its fixture needs a parenthesis that is still
drawn), `KeptDrawings` in both metrics and the corpus hashes. Before a "bells"
hash changes, show that the conjunction alone does. The new primitive reaches
every module that matches on `Primitive`, `Domain.Translation` and `Format.Svg`
among them, and `Test.DrawingChecks` checks both its corners. Update each by
working out the value in the test's comment, and say in the handoff, module by
module, what changed and why. No margin, property size, time limit or word count
is loosened. The brute forces for the least stack cover opening forks too.

## The drawings

1. Before changing any source, run `npm run build`. Write a list, one path a
   line, of every analysis: the JSON files under `docs/corpus/`, `docs/gallery/`
   and `test/fixtures/` that the command reads as an analysis, which leaves out
   the fidelity check's own files in `docs/corpus/print/`, and every CoNLL-U file
   there. Run the command on each in EB Garamond twice: without `--out-dir`, and
   with it, into a new directory for each path. For each run keep the exit
   status, both output streams and any files written, in the scratch directory.
   Do the same at the end from the same list, after a fresh build. Status and
   messages are the same for every path, and so is the number of drawings. Every
   drawing without a fork that opens has the same bytes. The coordinator repeats
   the comparison with a script of its own.
2. These 22 drawings have a fork that opens and change: C17, C18, C19, C23, S02,
   S03, S04, S05, D03, D04, D05, D07, H08 and H09, and in the gallery
   compound-appositive, -complement, -object, -phrase-object and -predicate,
   shared-complement, shared-modifier and shared-object. The preview
   mixed-phase-2 draws S05 and changes with it. List any other drawing that
   changes, and any of these that does not, with the reason.
3. For each opening fork in the 22: its depth in T before and now, its slope, and
   how much wider or narrower the drawing is. Expect low forks to deepen: a fork
   of two bare lines goes from 2.3 T to about 4.8, where the print has 3.33 to
   4.58.
4. Run `npm run gallery`. Copy the kept corpus drawings it does not write under
   the procedure on `Test.Corpus.supersededRows`, and add no row there. Update
   the pinned hashes and keep every path. Remove ruling 12's ledger entries.
5. The coordinator shows the owner the originals beside the old and new drawings,
   and the joints enlarged. Nothing lands before the owner approves them.

## Rules

- Add no dependency, and change no gate but as ruling 11 says.
- No sentence-specific number. Each new constant cites its ruling.
- Bring up to date the notation reference, the grammar primer, the gallery
  README, `docs/corpus/phase-2.md`'s rows on understood joiners, and the comments
  of the modules that describe what changes. Search the documents and alt texts
  for "(and)". Write comments for a reader who knows Reed and Kellogg's diagrams
  and not this task's history, with no ruling number in the comment of anything
  exported.
- Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes`,
  `readable-functional-code` and `gate-integrity` (for ruling 11) first.
- Files keep to 250 lines and 80 columns. `ForkHeights` and `ForkDraw` are within
  seven lines of the limit, so plan a split.
- This project configures no `tl-test`. Run the check commands directly,
  `npm run build` and `node scripts/fidelity.mjs` among them.
- Run every shell command from the worktree's root, with no shell here-document.
- Run long commands in the foreground with a timeout, or start them in the
  background and wait for the completion notice. Never poll an output file.
- Put every list the handoff needs in the handoff message itself. Leave no file
  in the worktree that is not part of the change.

## Done when

- `npm run format` has run. `npm run check` and `npm run test` pass.
- `npm run test:slow` is not run in the session; the coordinator runs it in CI.
  The handoff names the slow-tier tests the change touches.
- The handoff has the drawings' comparison and lists, one line for each test
  module changed, the mutants run for the tests table with the assertion each
  failed, and the ledger entries removed.

## Task review

Codex, 2026-12-25 (at `bba5ef1`): eleven findings, all accepted by the
coordinator. None needs a new owner decision. F1: the drawings, step 1; the
crops it asks for are in the sheet the owner saw. F2 and F3: rulings 1 and 2. F4:
ruling 5 and the row on ink, narrowed to the approved label box. F5 and F11:
ruling 11. F6 to F9: the tests table. F10: the existing tests.
