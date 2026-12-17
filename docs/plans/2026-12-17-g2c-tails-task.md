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
needs neither the sheet nor the scans: every number used is below.

| What, in tall letters (T) | Print | Source |
|---|---|---|
| Preposition's slant past its object's line | 0.65 (5th to 95th percentile 0.45 to 0.88), n = 860 | F7 |
| A level word's center against its stretch's center | 0.03 (5th to 95th -0.39 to 0.35), n = 2309 | F4 |
| First modifier after its stretch's start | 2.52 (5th percentile 0.71) | A11 |
| Last modifier before its stretch's end | 2.83 (5th percentile 0.64) | A11 |

## What exists today

Checked against `4431a66`:

- `PhraseParts.slantSteps`: a preposition's slant stops at its object's
  line, unless adverbs of the whole phrase hang below the corner.
- The object is a slot (`Features.Layout.Slot.plainOf`): its words start at
  the word padding, its first modifier attaches at the padding, and the
  stretch ends a padding past the later of the two. `PhraseParts.objectShift`
  then moves the whole object right, past its inset and past whatever hangs
  from the slant, and the line runs from the junction to the object's end.
  So the words stand at the left of the line.
- The fidelity check finds 92 departures: 21 of them F7 ("no tail"), and 25
  F4.

Tried by the supervising session on 2026-12-17, in a separate copy:

- The tail alone moves "breast" (C22) and "life" (C23) off center, and a
  divider margin of 1/16 em or a word padding of 0.5 T moves the main line's
  "life" (D02) and "which" (D09). The ledger takes no new departure. Hence
  the split: the main line waits for G2d, which centers between dividers.
- Tail, and words and modifiers centered on the object's line, the line
  lengthened on the right by as much as the object moved right: 71
  departures. All 21 tails pass except C07's "in" (ruling 3). "atmosphere"
  (C07) now passes. "life" in C23 still stands 0.60 T right of center, which
  the trial did not solve and this task must.
- All 115 distinct analyses draw. The slow ones take about 1.3 s, as now.

## Rulings

1. (Owner, 2026-12-16 and 17) A preposition's slant runs 0.65 T past the
   center of its object's line, rounded up to a whole step.
2. (Owner, 2026-12-17) On a preposition's object's line, the words stand
   centered on the line, from the junction to its end. The object's
   modifiers hang as a group centered under the line, the first attachment
   at least 0.7 T after the junction and the last at least 0.64 T before the
   line's end. Where the two centers disagree, the line grows until both
   hold: on the right where the words or the group stand too far right, on
   the left nowhere (the junction stays). The word padding stays 1/4 em on
   either side of the words, as today.
3. (Coordinator) Where adverbs of the whole phrase hang at the corner
   (C07's "only"), the slant stays as it is today: a tail there would run
   beside the adverb's slant. G4 draws the print's figure there. C07's F7
   entry for "in" stays, although it names G2.
4. (Coordinator) Every other line stays as it is: the main line, a
   relative clause's line, a fork's lines, a joined modifiers' line. Its
   words, dividers and modifiers do not move, except as a whole where the
   longer object's line pushes what follows it.
5. (Coordinator) A fork as the object (`compound-phrase-object`) has no
   object's line of words: it gets the tail and nothing else.
6. (Coordinator) Everything that clears today still clears: the object's
   words against the slant and its descenders (`ObjectInset`), the
   modifiers against each other and against the tail, rays, the shelf, and
   connectors. Where centering would break a clearance, the line grows
   instead.

## Input domain

Every analysis Pinnule accepts, in EB Garamond and in the fixed test metric.

## Tests

Red first.

| Fact | Must also fail on |
|---|---|
| A preposition's slant ends 0.65 T past its object's line, within a step, at 16000 and at 1600 to the em | no tail; a tail from the line's edge; a tail rounded down |
| No tail where an adverb of the whole phrase hangs at the corner | a tail there |
| A fork as the object gets the tail | the fork's slant left as today |
| The object's words are centered on the line from the junction to its end, within a unit, alone and with modifiers | centered on the object's own stretch, without the shift; the words at the padding |
| The modifiers' group is centered under that line, with the first at least 0.7 T after the junction and the last at least 0.64 T before the end | a group at the padding; insets below the minimums; a group centered on the words instead of the line |
| Where words and group disagree, the line grows on the right until both hold | the words moved off center to fit the group |
| A word on the main line, on a relative clause's line and on a fork's line stands where it stands today | centering applied to every slot |
| "life" in C23 is centered (F4) | the trial's 0.60 T |

**Existing tests.** Worked examples of phrases and kept drawings change;
each changed file and its reason goes in the handoff. A worked example gets
its new value worked out in its comment, never copied from output. No
margin, property size, time limit or word count is loosened.

## The drawings

1. `node scripts/fidelity.mjs --raw --table`: every F7 passes but C07's
   "in"; every F4 on an object's line passes; no departure that passes today.
2. Before any tracked drawing changes, render every analysis under
   `docs/corpus/`, `docs/gallery/` and `test/fixtures/` with the command,
   every alternative, at the base and at the new source, into `$TMPDIR`
   (115 distinct analyses), and the fixed-metric rows through the suites that
   draw them. Each one that draws at the base draws now, with the same texts
   in the same order. A drawing with no prepositional phrase is unchanged,
   byte for byte; the handoff lists any other that is.
3. Then run `npm run gallery`, refresh the six kept corpus drawings C01,
   C02, C03, C06, C07 and C09 by hand as the comment on
   `Test.Corpus.supersededRows` says, adding no row to that list, update the
   pinned hashes (`Test.CorpusHashes`, `Test.KeptDrawings`,
   `test/fixtures/p2-t05-svg-baseline.json` and any other the suites name),
   and remove from the ledger the entries that now pass. D09's line-end
   landing stays asserted.
4. The supervising session shows the owner originals, old and new drawings.
   Nothing is committed before the owner approves them.

The ledger gains nothing, and neither the start list nor `targets.json`
changes.

## Rules

- No new dependency and no change to a gate.
- No sentence-specific number. Each new constant cites its ruling.
- Bring up to date the comments that describe where an object's words start
  or where a preposition's slant ends.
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
