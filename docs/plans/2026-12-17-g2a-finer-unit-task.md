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
  are not whole at 1600 to the em and none is at 16000. Those roundings go
  away, which is why drawings move at all.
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
   change.
7. (Coordinator) A number in layout that means "one unit" for safety
   (`TextBox.angleAllowance`, `LegContact`, the step searches) stays one unit.
   A number that stands for a visible length becomes a fraction of the em.
   The implementer lists each such number and which kind it is.

## Input domain

Every analysis Pinnule accepts, in EB Garamond and in the default metrics.

## Tests

Red first.

| Fact | Must also fail on |
|---|---|
| Layout at 1600 to the em gives today's numbers, stroke widths included | a width left at 150 for every size; a fraction that rounds differently at 1600 |
| A configured font is drawn at 16000 units to the em, 16 user units | a drawing ten times too large or too small |
| 1234 units print as 1.234, -5 as -0.005, 16000 as 16.000 | two decimals; a lost leading zero after the point |
| Stroke widths print as 1.500 and 0.750, the dots as 0.750 | widths ten times too thin |
| A word whose advances are whole at 16000 is as wide as the font says | a width still rounded at 1600 |

Existing expected values change only where a test reads a finished drawing
made at the production size: the number printer's tests, the byte fixtures
and the pinned hashes. The handoff lists each file and why.

## The drawings

- Run `npm run gallery`, which rewrites the gallery, the previews and the
  plain fixtures. Rewrite the corpus fixtures and pinned hashes
  (`Test.CorpusHashes`, `Test.KeptDrawings`,
  `test/fixtures/p2-t05-svg-baseline.json` and any other the suites name)
  only after the comparison below has passed.
- Compare each tracked drawing with its version at the base: the same
  elements in the same order with the same text, and the greatest distance
  any coordinate moved, in user units. The handoff gives the greatest for each
  drawing over 0.1 and explains it.
- A move over 0.25 (1/64 of an em), or any change of order, count or
  arrangement, means a search chose another place. Stop and report it with
  the two drawings. It goes to the owner.
- The fidelity ledger may lose an entry that now passes by a hair (C12's "are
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
- From G1's follow-ups, while here: a test that every listed slope's run /
  fall is over one half, which `Domain.ReserveBelow.leftOfAll` relies on, and
  full lines for the stub-wrapped comments in `LineShapes.purs` and
  `StyleChecks.purs`.

## Done when

- `npm run format` has run; `npm run check`, `npm run test` and
  `npm run test:slow` pass.
- The handoff has the comparison's result, the list of numbers of ruling 7,
  and the list of changed test files and fixtures.

The supervising session then repeats the comparison over every corpus,
gallery and fixture analysis, in both metrics, and the owner sees one sheet
of drawings before and after.
