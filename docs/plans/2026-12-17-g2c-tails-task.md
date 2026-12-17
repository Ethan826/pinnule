# G2c: tails, and the object's line centered

Approved by the owner, 2026-12-17. Third of G2's parts in
`docs/plans/2026-12-16-print-geometry-design.md`, split from the design's G2c
by the owner on 2026-12-17 (G2d takes the rest). Drawings with a
prepositional phrase change.

## Task

A preposition's slant runs on a little past its object's line (A6), and the
object's words stand in the middle of that line (A5), with the object's
modifiers hung as a group under it (A11). Nothing on a line with a divider
moves: that is G2d.

## The originals

`~/Desktop/pinnule-state/geometry-design/g2c-trial-1.png` sets eight
originals beside today's drawings and a trial (*Key* p. 42 s. 8, p. 43 s. 5,
8 and 9, p. 44 s. 3, p. 51 s. 7, p. 57 s. 14, p. 75 s. 6). The implementer
needs neither the sheet nor the scans: every number used is below. The
originals were compared before the task was written (`g2c-trial-1.png`,
2026-12-17); the supervising session makes the closing comparison.

| What, in tall letters (T) | Print | Source |
|---|---|---|
| Preposition's slant past its object's line | 0.65 (5th to 95th percentile 0.45 to 0.88), n = 860 | F7 |
| A level word's center against its stretch's center | 0.03 (5th to 95th -0.39 to 0.35), n = 2309 | F4 |
| First modifier after its stretch's start | 2.52 (5th percentile 0.71) | A11 |
| Last modifier before its stretch's end | 2.83 (5th percentile 0.64) | A11 |

## What exists today

Checked against `b8adf21`:

- `PhraseParts.slantSteps`: a preposition's slant stops at its object's
  line, unless adverbs of the whole phrase hang below the corner.
- The object is a slot (`Features.Layout.Slot.plainOf`): its words start at
  the word padding, its first modifier attaches at the padding, and the
  stretch ends a padding past the later of the two. `PhraseParts.objectShift`
  then moves the whole object right, past its inset and past whatever hangs
  from the slant, and the line runs from the junction to the object's end.
  So the words stand at the left of the line.
- The fidelity check finds 92 departures: 22 of them F7 ("no tail", C07's
  "in" among them), and 20 F4. C23's "life" passes today (-0.004 T).

Tried by the supervising session on 2026-12-17, in a separate copy:

- The tail alone moves "breast" (C22) and "life" (C23) off center, and a
  divider margin of 1/16 em or a word padding of 0.5 T moves the main line's
  "life" (D02) and "which" (D09). The ledger takes no new departure. Hence
  the split: the main line waits for G2d, which centers between dividers.
- Tail, and words and modifiers centered on the object's line, the line
  lengthened on the right by as much as the object moved right: 71
  departures. All 22 tails pass but C07's "in" (ruling 3). "atmosphere" (C07)
  now passes. "life" in C23 stood 0.60 T right of center, which the trial did
  not solve and this task must avoid.
- All 115 distinct analyses draw. The slow ones take about 1.3 s, as now.

## Rulings

1. (Owner, 2026-12-16 and 17) A preposition's slant runs past its object's
   line: measured upright, from the center of the object's line to the
   slant's end, the least whole number of steps of 56 units at or above
   0.65 T. G2b's ruling 6, the object's line 1.3 T past the word along the
   slant to the line's upper edge, still holds at the junction.
2. (Owner, 2026-12-17) On a preposition's object's line, the words stand
   centered on the line, from the junction to its end: the middle of their
   advance (with a one-line appositive and its parentheses, the whole group's)
   within one unit of the middle of the line. The fidelity check reads the ink,
   and its band of 0.4 T allows the difference. The object's modifiers hang as
   a group centered under the line: the middle of the first and last
   attachment points (a coordination's later slants counted) within one unit
   of the line's middle, the first at least 0.7 T after the junction and the
   last at least 0.64 T before the end. Where the two centers disagree, the
   line grows on the right until both hold; the junction does not move. The
   word padding stays 1/4 em on either side of the words.
3. (Owner, 2026-12-17) Where an adverb of the whole phrase hangs at the
   corner (C07's "only"), the slant stays as it is today: a tail would run
   beside the adverb's slant. G4 draws the print's figure there. C07's F7 entry
   for "in" stays as it is, although it names G2. An adverb of the preposition
   alone ("just below") does not stop the tail, and a second adverb of the
   whole phrase still continues the slant as today.
4. (Owner, 2026-12-17) Where centering would bring a modifier's slant within
   1/16 em of a descender of the words above, the modifiers move right as a
   group by the least distance that clears, and the line grows so that the
   words stay centered. The modifiers may then stand right of the line's
   middle by that distance.
5. (Owner, 2026-12-17) An object with a compound appositive (S05) gets the
   tail and is otherwise drawn as today; G2d centers it.
6. (Coordinator) Every other line stays as it is: the main line, a relative
   clause's line, a fork's lines, a joined modifiers' line. Its words, dividers
   and modifiers keep their places relative to it, though it may move as a
   whole where a longer object's line pushes what follows.
7. (Coordinator) A fork as the object (`compound-phrase-object`) gets the tail,
   to the same depth below the line the slant turns into, and nothing else:
   the fork keeps its shape relative to its apex. Ruling 3 applies before this
   one.
8. (Coordinator) Everything that clears today still clears: the object's
   words against the slant and its descenders (`ObjectInset`), the modifiers
   against each other, the words above and the tail, rays, the shelf, and
   connectors. The tail is one of the shapes every fit and reservation counts.
   A connector that lands on an object's line still lands on it, and D09's
   line-end landing stays asserted.

## Input domain

Every analysis Pinnule accepts, in EB Garamond and in the fixed test metric.

## Tests

Red first.

| Fact | Must also fail on |
|---|---|
| The tail's depth is the least whole number of steps at or above 0.65 T, at 16000 and at 1600 to the em, and with a tall letter for which 0.65 T is not a whole number of steps | no tail; a depth from the line's edge; rounding down; rounding to nearest; 0.65 × 0.704 em written in layout |
| No tail where one adverb of the whole phrase hangs at the corner; with two, the slant continues as today | a tail there; the continuation cut short |
| A preposition with an adverb of its own ("just below") gets the tail | tails suppressed whenever the preposition has an adverb |
| A fork as the object gets the tail at the same depth, and keeps its shape relative to its apex | the fork's slant as today; a shorter tail; the fork moved |
| With the object moved right by its inset or by what hangs from the slant, its words are centered on the line from the junction to its end | centered on the object's own stretch; the words at the padding |
| The modifiers' middle, read from the first and last attachment points, is the line's middle, and both insets hold; with a coordination, its later slants count | a group at the padding; insets below the minimums; a group centered on the words |
| An object whose words and group disagree: the junction stays, the line grows on the right, both centers hold, everything clears | the words moved off center; the junction moved; a line longer than needed |
| A group moved right to clear a descender (ruling 4) by the least distance, and the line grown to keep the words centered | the group left against the descender; the words moved off center |
| Leave the tail out of the fitted shapes, and a test fails | (the mutant itself) |
| In a drawing with a changed phrase, the main line's words, dividers and modifiers, and a joined modifiers' line, stand as before relative to their line | centering applied to every slot |
| C23's "life" stays centered (F4) | the trial's 0.60 T, restored in an isolated mutant |
| A connector to a phrase's object still lands on the line that grew | a landing left at the old end |

**Existing tests.** Worked examples of phrases and kept drawings change;
each changed file and its reason goes in the handoff. These read a
preposition's slant as ending at its junction, and need to find the junction
itself: `LayoutMarks` (the join and G2b's distance), `LayoutJunctions` (three
corners; the margin probe), `LayoutPhraseWidened` (the miter),
`LayoutPhraseInset` (the offset), `LayoutReservedPhrases` (the ray found by its
corner), `LayoutForks` (C19's shared phrase by its corners) and
`LayoutCompoundAppositives` (the opening apex). Their independent geometric
checks stay. A worked example gets
its new value worked out in its comment, never copied from output. No
margin, property size, time limit or word count is loosened.

## The drawings

1. `node scripts/fidelity.mjs --raw --table` at the base and now. Every F7
   passes but C07's "in"; every F4 on an object's line passes; no departure
   that passes today; every measurement made at the base is made now. Raw
   mode exits 1 while departures remain; after step 3 the ledger mode passes.
2. Before any tracked drawing changes, compare the base and the new source:
   every format-2 JSON analysis under `docs/corpus/`, `docs/gallery/` and
   `test/fixtures/` (115 distinct by content; no `.conllu` file), each of its
   alternatives, drawn by the command in EB Garamond into `$TMPDIR`, paired by
   file and alternative; and the fixed-metric drawings `Test.CorpusHashes` and
   `Test.KeptDrawings` write. Build each in its own writable copy. Each one that
   draws at the base draws now, with the same texts in the same order. The
   handoff lists every drawing that changed and every one that did not.
   Drawings with no prepositional phrase do not change.
3. Then run `npm run gallery`, which writes the gallery, the previews, the
   plain fixtures and the kept rows C04, C05 and C08. Of the kept corpus
   drawings that `gallery` does not write, C01, C02 and C03 have no phrase and
   stay byte for byte. C06, C07 and C09 are copied by hand from
   `.build/corpus/`, the one exception to AGENTS.md's rule, under the
   procedure on `Test.Corpus.supersededRows`; add no row to that list. Update
   the pinned hashes (`Test.CorpusHashes`, `Test.KeptDrawings`,
   `test/fixtures/p2-t05-svg-baseline.json`), and check the gallery, preview
   and plain-corpus comparisons pass (`scripts/branding.test.mjs`,
   `Test.Previews`, `Test.CorpusPlain`). Remove from the ledger the entries
   that now pass, changing nothing else in it.
4. The supervising session shows the owner originals, old and new drawings.
   Nothing is committed before the owner approves them.

The ledger gains nothing, and neither the start list nor `targets.json`
changes.

## Rules

- No new dependency and no change to a gate.
- No sentence-specific number. Each new constant cites its ruling.
- Bring up to date the comments and documents that describe where an
  object's words start or where a preposition's slant ends, the grammar
  primer among them.
- Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes` and
  `readable-functional-code` first.
- Files keep to 250 lines and 80 columns.
- This project configures no `tl-test`. Run the check commands directly,
  `npm run build` and `node scripts/fidelity.mjs` among them.
- Run long commands in the foreground with a timeout, or start them in the
  background and wait for the completion notice. Never poll an output file.
- Put every list the handoff needs in the handoff itself: the scratch
  directory is removed when the step ends.
- Leave no temporary file in the worktree.

## Done when

- `npm run format` has run. `npm run check`, `npm run test` and
  `npm run test:slow` pass.
- The handoff has the fidelity table's departures, the list of changed tests
  with reasons, the ledger entries removed, and the kept files rewritten.

## For G2d

The word padding of at least 0.5 T, the divider 1/16 em clear of the last
modifier's word, the main line's words and modifiers centered between its
dividers, and A11 in the fidelity check (owner, 2026-12-17). F14 moves to G4.

## Task review

Codex, 2026-12-17 (`mxs7em4f-tc05as`): fourteen findings, all accepted. The
owner decided F13 (ruling 3), F14 (rulings 4 and 5). The rest are answered in
the text above.
