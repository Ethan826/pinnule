# G2a: a finer unit

Approved by the owner, 2026-12-17. First of G2's three parts in
`docs/plans/2026-12-16-print-geometry-design.md`. Every drawing changes by a
hair; none changes shape.

## Task

Layout counts in whole units, 1600 to the em. A slanted stroke must end on a
whole unit, so its drop moves in steps of its slope's fall: 4 units now, 56
at the print's slope. At 1600 to the em a step of 56 is 3.5 percent of an em,
enough to see. At 16000 it is 0.35 percent. So the unit becomes ten times
finer before the slope changes (G2b), and by itself, so that its small
effects are not mixed with the new geometry.

## What exists today

Checked against `6e527c9`:

- `src/Features/Layout/Settings.purs`: `referenceFontSize` is 1600 (line 92);
  `primaryWidth` is 150 and `lightWidth` 75 (lines 117 and 121), absolute
  numbers, while every other spacing is a fraction of the em.
- `src/Format/Svg/Number.purs`: 100 units to an SVG user unit, two decimals.
- Word widths round up to a whole unit. Of EB Garamond's 2091 advances, 1362
  are not whole at 1600 to the em and none is at 16000. Ascents, descents,
  descender ink and the steps of slants round on the same grid. Those
  roundings shrink or go away, which is why drawings move at all: each is
  tiny, and along a wide drawing they add up.
- Tried by the supervising session on 2026-12-17 with a real build in a
  separate copy: all 104 distinct drawings keep their elements and order; the
  farthest point moves 0.38 user units (seven drawings over 0.25); no two
  points within an em of each other shift by more than 0.09 against each
  other; the fidelity check finds the same 414 departures.
- 60 test files give sizes at 1600 to the em; layout is defined for any font
  size.

## Rulings

1. (Owner, 2026-12-16) The finer unit is G2's first step, measured by itself.
2. (Owner, 2026-12-17) Published drawings change with each task.
3. (Coordinator) Configured fonts are drawn at 16000 to the em, and 1000
   units make an SVG user unit. Drawings keep their size: 16 user units to
   the em.
4. (Coordinator) The two stroke widths become fractions of the em, 3/32 and
   3/64, which are today's 1.5 and 0.75 at 16 to the em (the owner's line
   weights). So layout at 1600 to the em gives exactly what it gives now.
5. (Coordinator) Lengths are written with three decimals, always, as they are
   written with two now. Angles keep two.
6. (Coordinator) Layout tests keep working at 1600 to the em, with their
   numbers unchanged, through a size the tests name themselves and no longer
   through the production constant. They then also prove that layout did not
   change. A test that writes a drawing as SVG from a layout draws it at the
   production size, the fixed-metric ones (`CorpusHashes`' `fixedOf`) too, so
   that 16 user units stay an em everywhere. Primitives built by hand for the
   serializer's tests keep their whole-unit numbers; what they print changes.
7. (Owner, 2026-12-17, on the sheet `g2a-sheet.png` and the trial above)
   These movements are accepted, with the limits under "The drawings".
8. (Coordinator) A number in layout that means "one unit" for safety
   (`TextBox.angleAllowance`, `LegContact`, the step searches) stays one unit.
   A number that stands for a visible length becomes a fraction of the em.
   The implementer lists each such number and which kind it is.

## Input domain

Every analysis Pinnule accepts, in EB Garamond, which is the command's
default, and in the tests' fixed metric.

## Tests

Red first.

| Fact | Must also fail on |
|---|---|
| Layout at 1600 to the em gives today's numbers, stroke widths included | a fraction that rounds differently at 1600 |
| At 1000 and at 1001 to the em the widths are 94 and 47, rounded up | a width left at 150 or 75 for every size; rounding down |
| The production drawer works at 16000 units to the em, asserted on the drawing before it is written | 1600 with 100 units to a user unit, which prints the same size |
| That em prints as 16.000 user units | a drawing ten times too large or too small |
| 1234 units print as 1.234, -5 as -0.005, 16000 as 16.000, and a count beyond 2^53 exactly | two decimals; a lost zero after the point; a number passed through floating point |
| A rotation's angle keeps two decimals and its pivot has three | three for both |
| Stroke widths print as 1.500 and 0.750; a dotted stroke prints both its dash and its gap as 0.750, and a solid one prints neither | widths ten times too thin; a wrong gap beside a right dash |
| "Love", drawn by the production command, advances 30512 units | 30520, a width measured at 1600 and multiplied by ten |
| Every listed slope has 2 × run greater than fall | a slope with 2 × run equal to fall |
| A search-heavy analysis at 16000 to the em stays within the present time and measurement budgets | a search that takes one-unit steps across a gap |

Existing expected values change only where they hold printed SVG (the
serializer's tests, with curves, pivots, headers, embedding and font
instance; `Test.Program.FontFile`; the byte fixtures and pinned hashes) and
in `LayoutSettings`, whose expectations at 1000 and 1001 to the em rest on
absolute stroke widths. D09's line-end landing stays asserted. The handoff
lists each file and why.

## The drawings

First compare, then write. Before any tracked drawing changes, render every
analysis under `docs/corpus/`, `docs/gallery/` and `test/fixtures/` at the
base and at the new source into `$TMPDIR`, and the fixed-metric rows with
them. For each pair:

- the same elements in the same order, with the same text, path commands,
  fonts, rotations, stroke widths and dashes, but for the added decimal;
- two points within 16 user units (an em) of each other shift against each
  other by at most 0.1;
- no point moves more than 0.5 (1/32 of an em). Points are the ends of
  strokes, the points of polylines and curves, control points included, and
  the starts of texts.

Anything beyond these limits stops the work and goes to the owner, with the
two drawings. The handoff gives the three greatest values of each kind.

Then run `npm run gallery`, which rewrites the gallery, the previews and the
plain fixtures, and update the pinned hashes (`Test.CorpusHashes`,
`Test.KeptDrawings`, `test/fixtures/p2-t05-svg-baseline.json` and any other
the suites name).

The fidelity ledger may lose an entry that now passes by a hair (C12's "are
improved" stands 0.41 off its center against a limit of 0.40), and gains
none. The start list does not change. The handoff names any entry removed.

## Rules

- Nothing else about a drawing changes: no slope, gap, divider, dash or
  placement. Those are G2b and G2c.
- No loosening of a time or word-count budget. The searches that step by one
  unit could now take ten times the steps; if a budget fails, make the search
  skip and prove the same answer, or stop and report.
- No new dependency and no change to a gate. `scripts/fidelity.mjs` already
  takes the number of decimals from the drawing.
- Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes`
  and `readable-functional-code` first.
- Files keep to 250 lines and 80 columns.
- This project configures no `tl-test`. Run the check commands directly,
  `npm run build` and `node scripts/fidelity.mjs` among them.
- Run long commands in the foreground with a timeout, or start them in the
  background and wait for the completion notice. Never poll an output file.
- Leave no temporary file in the worktree.
- Bring the descriptions of the unit up to date in `Domain.Geometry` and
  `docs/dependency-intake.md`.
- From G1's follow-ups, while here: the slope test in the table, which
  `Domain.ReserveBelow.leftOfAll` relies on, and full lines for the
  stub-wrapped comments in `LineShapes.purs` and `StyleChecks.purs`.

## Done when

- `npm run format` has run; `npm run check`, `npm run test` and
  `npm run test:slow` pass.
- The handoff has the comparison's result, the list of numbers of ruling 8,
  and the list of changed test files and fixtures.

The supervising session then repeats the comparison. It also made the
owner's sheet; the implementer needs no scan or original for this task.

## Task review

Codex, 2026-12-17 (`mxrmyxkp-odgm97`): eight findings, all accepted. F1, the
0.25 limit that three drawings crossed, went to the owner with a trial build
and a sheet; ruling 7 and the new limits are the answer. F2: the worktree
built offline for G1 and needs nothing more. F3 to F8 are answered in the
text above.
