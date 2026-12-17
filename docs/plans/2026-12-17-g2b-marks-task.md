# G2b: the marks

Approved by the owner, 2026-12-17. Second of G2's three parts in
`docs/plans/2026-12-16-print-geometry-design.md`. Every drawing changes.

## Task

Give each mark the print's shape: the slants' angle, the dividers and ticks,
the dashes, the gap under the letters, and where a word starts and ends on
its slant. Where words and modifiers stand along their lines is G2c.

## The originals

`~/Desktop/pinnule-state/geometry-design/g2b-sheet.png` sets four originals
(*Key* p. 43 s. 5 and 9, p. 51 s. 7, p. 57 s. 14) beside today's drawings and
four trial builds of Pinnule. The numbers are in
`docs/research/2026-12-16-print-proportions.md`. Prepositions were measured for
this task (`prepositions.py`, beside the other measurements; twelve samples
checked by eye):

| Preposition, in tall letters | 10th | 25th | median | 75th | 90th |
|---|---|---|---|---|---|
| Line's edge to its word, along the slant | 1.29 | 1.68 | 2.06 | 2.42 | 2.85 |
| Its word to its object's line, along the slant | 0.88 | 1.31 | 1.70 | 2.00 | 2.68 |

n = 637. The word stands about midway down its slant. The sheet and the script are
on the owner's machine; the implementer needs neither, since every number used is
in this file.

## What exists today

Checked against `acc9c55`:

- `src/Domain/Slope.purs`: the table `slopes`; all three entries are (3, 4).
- `src/Features/Layout/Settings.purs`: one `textGap` for every line, 1/16 em
  from a heavy line's edge and so 0.086 em from a light one's; dividers 7/8
  em; `slantExtension` 1/4 em; `complementDividerRise` derived from the
  object tick.
- `src/Features/Layout/SlantSpacing.purs`: `wordSteps` starts a slanted word
  where a box as high as the font's ascent clears the line by `hangGap`, about
  1.9 tall letters down. `offSlant` rounds the gap up to a multiple of the
  slope's length.
- `Junction.carryingSteps`: a preposition's slant runs 1/16 em past its word.
- `src/Format/Svg/Element.purs`: a dotted stroke's dash and gap are its width.
- No font metric holds the height of a "d".
- The fidelity check finds 414 departures, all in the ledger.

Tried by the supervising session on 2026-12-17, in a separate copy, with the
marks below except the per-line gap:

- All 115 distinct analyses draw, in EB Garamond. The fixed metric was not tried.
- 197 departures, none of them new. 109 are the gap, which the trial did not
  set for light lines and slants.
- The slow sentences recover: C14, C15, H06 and H10 take 0.5 to 0.6 s, against
  2.3 to 2.9.
- A preposition's slant carried past its object's line moves the object right
  whenever a leg hangs below, and two words that pass today ("breast" in C22,
  "life" in C23) leave the middle of their lines. The ledger takes no new
  entry. The first modifier under the object also ends up against the tail.

## Rulings

Lengths are in tall letters (T) unless marked. Heights, and distances down a
slant, are measured from the nearer edge of the line concerned, whatever its
weight; under a leg, from the leg's corner; for a joined modifier's slant, from
the lower edge of the dashed line. Layout knows a word by its start and its
advance, and measures from those. The fidelity check measures the ink, whose small
difference its ranges allow.

1. (Owner, 2026-12-16) Modifier slants and connectors take (33, 56, 65); the
   complement tick takes (48, 55, 73). Fork arms stay (3, 4, 5) until G3.
2. (Owner, 2026-12-16) Object tick 0.77 up. Subject divider 0.65 up and 0.65
   down. Complement tick 0.84 up, at the nearest whole step of its slope.
3. (Owner, 2026-12-16) The stroke drawn dotted now is dashed, 0.58 on and 0.27
   off, everywhere it is used.
4. (Owner, 2026-12-16) Letters stand 3/32 em above the edge of the line or
   slant that carries them.
5. (Owner, 2026-12-16) A modifier's word starts 1.0 along its slant, and the
   slant ends 0.46 past the word.
6. (Owner, 2026-12-17, on `g2b-sheet.png`) A preposition's word starts 1.7 along its
   slant, and the upper edge of its object's line lies 1.3 past the word, along the
   slant, rounded up to a whole step. Both are the print's lower quartile.
   Other margins may push the object's line lower, never higher.
7. (Owner, 2026-12-17) The tail of 0.65 past the object's line
   moves to G2c, which centers the object and its modifiers and so makes room
   for it. Its ledger entries already name G2 and stay.
8. (Coordinator) The tall letter is the top of the font's "d" outline, 704 of
   1000 in EB Garamond. `tools/fonts/build.py` writes it to `metrics.json` as
   `tallLetter`, `scripts/fonts.mjs` requires it, and layout gets it through
   `TextMetrics`. The fixed test metric's is 0.7 of the em. It is not a
   constant in layout, since another font has another height.
9. (Coordinator) The gap of ruling 4 is exact on slants too. A multiple of 65
   would give 1885 units for 1875. Since 56 x - 33 y takes every whole value, a
   word can start at a whole point at exactly the right distance, within half
   a step (33 units) of where it should start along the slant. Take the
   nearest such point. Half a stroke's width is rounded up to a whole unit, as
   now, so the gap is exact at 16000 to the em and within half a unit at 1600.
10. (Coordinator) At 1.0 along its slant, a word's box, drawn to the font's
    full ascent, reaches under the descenders of the words on the line above,
    while its letters do not. The start is therefore the later of 1.0 and the
    first point at which a box one tall letter high clears the font's descent
    below that line by 1/16 em, and the full box clears the line's stroke. Where
    ruling 9's point does not clear, take the first later one that does. In EB
    Garamond 1.0 is enough; if any case there needs more, show it to the owner.
11. (Coordinator) Joined modifiers, their dashed line and its conjunction, the
    adverb of a whole phrase, forks, and where a connector lands are G3's, G4's
    and G5's. They keep their present rules, with the new marks. A joined
    preposition takes ruling 6 below the dashed line. C07's adverb "only"
    starts 1.0 down from its present corner, so its F5 entry goes, though it
    names G4.

## Input domain

Every analysis Pinnule accepts, in EB Garamond and in the fixed test metric.

## Tests

Red first.

| Fact | Must also fail on |
|---|---|
| Slants, slanted words and connectors run along (33, 56), the complement tick along (48, 55), fork arms along (3, 4), each read from the drawing | each one alone given another's slope |
| Each divider and tick reaches its height from the line's edge, on a heavy and on a light line; the subject divider's drop by itself | a height from the line's center; a height right only for heavy lines |
| The complement tick takes the nearest step, where the nearest is above and where it is below | rounding always down; rounding always up |
| Every dashed stroke prints 0.58 T and 0.27 T: connector, fork joiner, joined modifiers' line, a correlative's line, and a dashed curve | the two exchanged; lengths taken from the stroke's width |
| A solid stroke prints no dash | a solid stroke given one |
| At 16000 the gap is exactly 3/32 em from the edge of a heavy line, a light line and a slant | 1885 units on a slant; one gap from the center for all lines |
| A word moved one step along its slant keeps its gap and fails its start | a start test that only reads the gap |
| A modifier's word starts within half a step of 1.0 T where nothing forces it later, from a line and from a leg | the old start, which follows the ascent |
| Its slant ends at least 0.46 T past the word's advance and less than a step more | rounding down; a tail from the word's start |
| An unhindered preposition's word starts and its object's line stands as ruling 6 says, hung from a line and from a dashed line | a modifier's start; an object's line 1/16 em past the word |
| Where another margin forces the object's line lower, it stands at the first step that meets that margin | the line left where ruling 6 puts it |
| An ordinary preposition's slant still ends at its object's line | a tail (ruling 7) |
| With only the tall letter changed, every divider, tick, dash, start, end and preposition distance changes in proportion | 0.704 em written in layout, for any one of them |
| `fonts.mjs`, and the decoder that reads `metrics.json`, refuse a `tallLetter` that is missing, and one that is zero, negative or not whole | a check that the key exists; one that passes a missing key |
| In EB Garamond the ink of "Élan" hung under "gypsy" meets none of the ink above it, the outlines read from the font file | the word moved up its slant until the inks overlap, which the oracle must report |
| With a deeper descent the word starts at the first point that clears it; likewise with an ascent high enough for the stroke to decide | a start fixed at 1.0; the point after the first |

**Existing tests.** Many state today's geometry and will change: 289 of the
fast tier's 1386 failed on the trial. Three kinds,
each listed in the handoff by file with its reason:

- The oracles that hold (3, 4) on their own (`Test.Overlap` and those that read
  a slant's direction) take the new slopes as numbers of their own.
  They import nothing from `Domain.Slope`.
- A worked example gets a new value worked out in its comment, as now. Never
  copy a value from the program's output.
- Kept bytes and hashes, listed under "The drawings".

Known cases: `LayoutStyle` and `StyleRelations` tie the complement tick's
height to the object tick's, which ruling 2 ends; `Test.Format.Svg` and `SvgCurve`
expect dashes as wide as the stroke; `Test.Format.Metrics` and
`scripts/fonts-fixtures.mjs` build metrics with no tall letter; and
`Test.Overlap` counts in tenths, too coarse for 65ths and 73rds, so it needs a
finer exact scale. `Test.ForkReading` keeps (3, 4) for the arms.

An oracle that forbids a slanted word's box from meeting the words above it
changes for that pair alone, to ruling 10's heights. No other margin, property
size, time limit or word count is loosened.

## Speed

Measure again, and give the numbers beside G2a's: C14, C15, H06 and H10, and the
nested coordination at 1600 and at 16000 to the em (30009 words at 16000 after
G2a). Time each case at the base and now, on the same machine, three runs each.
At 16000 scale the settings and the metric together: the case's helper fixes 1600.
Add a count for the last at 16000 if it now fits the ceiling used at
1600. If it does not, report it; do not raise a ceiling.

## The drawings

1. Run `node scripts/fidelity.mjs --raw --table`. Every F1, F2, F3, F5, F6, F11
   and F19 measurement passes, and every F17 but those of joined modifiers'
   conjunctions (G4). Nothing departs that passes today.
2. Before any tracked drawing changes, render every analysis under
   `docs/corpus/`, `docs/gallery/` and `test/fixtures/` with the command, every
   alternative, at the base and at the new source, into `$TMPDIR`. There are 115
   distinct analyses. Do the same for the fixed-metric rows through the suites
   that draw them (`Test.CorpusHashes`, `Test.CorpusPhaseThree`). Each one that
   draws at the base draws now, with the same texts in the same order.
3. Then run `npm run gallery`, which rewrites the gallery, the previews and the
   plain fixtures. Refresh by hand the six kept corpus drawings C01, C02, C03,
   C06, C07 and C09, as the comment on `Test.Corpus.supersededRows` says, adding no
   row to that list. Update the pinned hashes (`Test.CorpusHashes`,
   `Test.KeptDrawings`, `test/fixtures/p2-t05-svg-baseline.json` and any other the
   suites name), and remove from the ledger the entries that now pass. D09's
   line-end landing stays asserted.
4. The supervising session then shows the owner originals, old and new drawings
   side by side. Nothing is committed or published before the owner approves
   them.

The ledger gains nothing, and neither the start list nor `targets.json`
changes.

## Rules

- `tallLetter` goes into `metrics.json` by hand, as `build.py` would write it.
  The supervising session runs `build.py`, which needs the network, and
  compares the bytes.
- No new dependency. No gate changes but `scripts/fonts.mjs` and its tests.
- No sentence-specific number. Each new constant cites its ruling.
- Bring up to date the comments and documents that say "dotted", 7/8 em, 1/16
  em for this gap, or 3-4-5 for these strokes: the module headers,
  `docs/decisions/0002-notation-defaults.md`, the primer and the README's
  descriptions. Text that records history stays.
- Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes` and
  `readable-functional-code` first, and `gate-integrity` before changing
  `scripts/fonts.mjs`.
- Files keep to 250 lines and 80 columns.
- This project configures no `tl-test`. Run the check commands directly,
  `npm run build` and `node scripts/fidelity.mjs` among them.
- Run long commands in the foreground with a timeout, or start them in the
  background and wait for the completion notice. Never poll an output file.
- Leave no temporary file in the worktree.

## Done when

- `npm run format` has run. `npm run check`, `npm run test` and
  `npm run test:slow` pass.
- The handoff has the fidelity table's departures, the speed numbers, the list
  of changed tests with reasons, the ledger entries removed, and the list of kept
  files rewritten.

## For later tasks

- G2c takes the tail (ruling 7), with F7.
- C07's preposition has its adverb at the corner. If G4 must settle its tail,
  its F7 entry names "G2" and cannot be renamed: G2c must deal with it or ask
  the owner.
- The paper on rational rotations (Canny, Donald and Ressler) is still unread.
  A free copy is at Cornell (technical report 91-1247,
  hdl.handle.net/1813/7087), whose site refuses automated downloads.

## Task review

Codex, 2026-12-17 (`mxrwtcq1-ivtytb`): eleven findings, all accepted and
answered in the text above. None changes an owner's decision. F3 and F9: the
kept drawings and the ledger now change in the first handoff, so that every check
can pass, and the owner's approval comes before the commit instead. F1: the
paper is no longer a condition (see the design's provenance table); the
directions are Pythagorean triples, checked by the tests of G1.
