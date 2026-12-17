# G1: one home for the slope

Approved by the owner, 2026-12-16. Second task of
`docs/plans/2026-12-16-print-geometry-design.md`. No drawing changes: every
drawing stays the same, byte for byte.

## Task

Every slanted stroke runs along (3, 4), whose length is 5. That slope is
defined once (`src/Domain/Primitive.purs`, `threeFour`), but what follows
from it is written out again in many places: its length, the "tenths" that
hold a slanted corner exactly, the "fortieths" that hold a sheared one, its
normal (-4, 3), and proportions such as the miter's quarter of a width. G2,
G3 and G5 draw at the print's angles. With another slope put in, some of
these places would fail to build, and others would draw a wrong shape and say
nothing.

Give the slope one home, derive everything else from it, and keep drawing
(3, 4).

## What exists today

Checked against `ad002f9`. Not a complete list; the implementer's first step
is to complete it.

- The length: `slopeLength = 5` in `src/Features/Layout/TextBox.purs:65`.
- Tenths: `tenthsPerUnit` is defined in thirteen modules: `Domain.Extent`,
  `Domain.Translation`, `Domain.Curve`, and under `Features.Layout`
  `TextBox`, `SlotRaised`, `Descenders`, `AdverbOffset`, `AdverbDescenders`,
  `LegContact`, `Clearance`, `RaisedFloor`, `PortFloor` and `LineShapes`.
  `tenthsPerFifth` and `tenthsPerHalf` follow from it.
- Fortieths: `Domain.Shear` (40, 4, 30, 3 and 25), and again in
  `Domain.ReserveDrop` (10 and 4), `ConnectorPort` (40 and 30) and
  `RaisedFloor` (40).
- Axes along and across the slope, as literals: `Clearance.purs:43-52` and
  `Descenders.purs:82-85`.
- Shapes that would be silently wrong: `StrokePolygon.threeFourLength` takes
  any vector that is not level or upright for a multiple of (3, 4) or (4, 3);
  `ForkDraw.polygonFor` takes any such run for a slant or a rising arm;
  `StrokePolygon.levelJoinPolygon` puts the miter's tip a quarter of a width
  left, which holds only for (3, 4).
- A hidden coefficient: `Leg.leavesAheadOfWord` multiplies the leg's width by
  2, which is half the fall of (3, 4). For (33, 56) it is 28, and for (20, 21)
  it is not whole, so the comparison must be scaled. Look for others like it:
  a bare small number in a comment or formula that speaks of steps, a normal
  or a projection.
- A borrowed scale: `ReserveDrop.columnsFit` passes sheared corners to
  `Extent.columnsOf` as tenths of a quarter of a unit, with the gap and the
  column in quarters. `columnsOf` uses the corner scale both to clip and to
  convert, so the rounding to quarters must come out the same.
- The complement tick's lattice: `Settings.complementDividerRise` rounds its
  rise down to steps of the fall, and `StyleChecks.relationFailures` checks
  the rounded rise.
- About 25 layout modules already use `slopeRun`, `slopeFall` and
  `slopeLength`. They do not say which stroke they mean: a modifier's slant,
  a connector, a fork's arm or the complement tick.

## Rulings

1. (Owner, 2026-12-16) No drawing changes. The finer unit moves to the start
   of G2, because it adds a decimal to every coordinate.
2. (Owner, 2026-12-16, by the approved design) The slopes are a fixed list,
   run, fall and length: (3, 4, 5), (33, 56, 65), (20, 21, 29) and
   (48, 55, 73). No slope is computed or searched for.
3. (Coordinator) `Domain.Slope` holds the type, its constructor private, and
   the four named values. A slope gives its run, fall and length, and no
   other module writes any of those numbers for a slope.
4. (Coordinator) One table in the code says which slope each kind of stroke
   takes: modifier slants (prepositions, adverbs and possessives with them),
   connectors, fork arms, and the complement tick. All four are (3, 4) now.
   Changing the drawings' slopes means changing that table and nothing else
   in `src/`. Connectors and modifier slants must take the same slope, since
   the sheared coordinates assume it; make a table where they differ
   impossible to write.
5. (Coordinator) Every function that depends on a slope takes it as an
   argument or reads the table's entry for its kind of stroke by name. None
   uses a bare `slopeRun`.
6. (Coordinator) The exact scales follow from the table. A corner is held in
   parts of a unit fine enough for half a width across every slope in the
   table and for half a unit: twice the least common multiple of their
   lengths, which is 10 now. That holds the corners of butt-capped strokes and
   of slanted text exactly. A join's tip may fall between parts, as it does
   now (2.5 parts for a stroke one unit wide), and is rounded away from the
   corner, which only enlarges the shape. A sheared length is held in that
   many parts times the fall of the connectors' slope, which is 40 now. Each
   scale has one definition. Names that state a number ("tenths",
   "fortieths") change, since the number will.
7. (Coordinator) A stroke's polygon comes from its slope, not from a guess
   about its run. Where a run must be classified, it is compared with the
   slopes it may have, and a run that fits none is a failure as a value, as
   `AGENTS.md` asks, never a default shape.
8. (Coordinator) Where a formula for (3, 4) uses a proportion, use the
   general one and say where it comes from. Rounding keeps its direction, so
   that today's numbers come out the same. The level join's tip is
   (length - run) / fall half widths left of the corner, which is 1/2 for
   (3, 4) and not for the others.
9. (Coordinator) The test oracles that hold (3, 4) on their own
   (`test/Test/Overlap.purs`, `test/Test/ForkReading.purs`) stay as they are.
   They are independent checks of today's drawings; G2 and G3 change them.

## Input domain

Analyses the decoder accepts today. The only slopes are the four in ruling
2, in any table ruling 4 allows.

## Tests

Red first. The existing tests are the proof that nothing moved, so their
expected values and byte fixtures do not change. An existing test file may
change only its imports, the names of renamed functions, and a slope or table
argument that gives today's values where a signature gained one; the handoff
lists each such file. New specs are registered in the tiers as
`scripts/tiers.mjs` asks, sampled properties at full size in the slow tier.
`test/Test/Tier/Fast.purs` stands at 250 lines and may be split. If ruling 7
adds a layout failure, `src/Program/Render.purs` must handle it. All suites
run on today's table; `StyleRelations` and the fixed oracles would rightly
fail on another.

| Fact | Must also fail on |
|---|---|
| Each listed slope is a right triangle: run² + fall² = length² | a list with (3, 4, 6); a missing, added or replaced slope, the four being pinned as numbers in the test |
| No slope outside the list can be made | a case in `negative/` that tries the constructor |
| The corner scale holds half a width across each slope in the table exactly, for odd widths too. It is 10 for today's table and 275210 for the swap trial's | a scale of 10 with (33, 56, 65) in the table; a scale from one role alone; a multiple finer than needed |
| The sheared scale holds the u of every such corner exactly, and is 40 for today's table and 15411760 for the swap trial's | a scale of 40 with (33, 56, 65) in the table |
| A point along a slope from another has the same u, for every slope a connector may take | a shear by 3/4 under (33, 56, 65); a constant u, by a level move that must change u by its length; whole points and corners that disagree |
| A connector's reach across u is that of its drawn polygon, for every slope a connector may take | 5/8 of the width under (33, 56, 65) |
| Connectors and modifier slants share one setting | a table that gives them two, which must not compile (`negative/`) |
| Slanted, rising and across polygons: each corner lies half a width from the stroke's line, square to it, for every listed slope | the normal (-4, 3) used for (33, 56); a collapsed, shifted or overlong rectangle, by asserting each corner's signed offset from its end |
| Join polygons hold the whole mitered join, for every listed slope | the tip a quarter of a width left, which is too little for (33, 56) and too much for (20, 21); rounding toward the corner |
| The slanted text polygon: exact sides, square, in order and direction, for every listed slope | the length 5 used for (33, 56) |
| The slanted text box holds that polygon, and still does after the printed angle is rounded | no allowance for the rounded angle |
| The clearance axes along and across a slope are square and have its length | (3, 4) axes beside (33, 56); the two axes exchanged; the along axis reversed |
| A run along no allowed slope is a failure that gives the run; each allowed direction is accepted | today's default to a slant; a run that fits another role's slope |
| A zero run, and a corner whose two runs are in line, do what they do today for (3, 4), by a stated rule | a malformed run hidden because the join returned early |
| The least lattice drop, the sheared column fit turned back into a drop, and the leg's projection, each just below, on and just above its boundary, for (3, 4), (33, 56) and (20, 21) | each formula with today's number left in |

State laws as properties where the repository already does, with exact
equality.

## The swap trial

Run once by the implementer and again by the supervising session; nothing of
it is committed. In the worktree, change only the table of ruling 4: modifier
slants and connectors to (33, 56, 65), fork arms to (20, 21, 29), the
complement tick to (48, 55, 73). Run `npm run build` and
`node scripts/fidelity.mjs --raw --table`, never the gallery or the test
suites, then put the table back and build again. The handoff shows that the
table is back. If the sandbox will not allow it, say so; the supervising
session's run then decides.

The command exits 1, since departures are expected. The trial passes when:

- each of the fourteen sentence IDs has measurements, and no line reports an
  error of drawing or measuring;
- every F1 measurement passes, on slants and connectors, and F19's angle
  passes;
- every F9 arm measures 46.40 degrees to two decimals. Whether F9 calls that
  a pass depends on the fork's height as drawn, and a tall fork departs until
  G3 chooses the angle by height.

If a sentence cannot be laid out at these slopes, the table is not the only
place: find the other. If the cause is today's coarse unit, stop, show it
with numbers and report it, without a way round it. G1 then waits: accepting
a failed trial, or moving the finer unit back into G1, is the owner's
decision.

## Rules

- No file under `docs/gallery/`, `docs/previews/`, `assets/`,
  `test/fixtures/` or `docs/corpus/` changes, and no pinned hash. Run
  `npm run gallery` once, with the table as it is today; afterward
  `git status` shows no drawing. If it shows one, restore the file and report
  the difference, since it means a drawing moved.
- The fidelity ledger does not change: 414 departures.
- No new dependency. No change to a gate, except that a new case in
  `negative/` is expected. No loosening of a time or word-count budget.
- Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes`,
  `readable-functional-code` and `decision-core-architecture` first.
- Files keep to 250 lines and 80 columns. Four of the modules concerned
  stand at 250 now; split by meaning, not by line count.
- Do not restructure what the slope does not touch.
- Run long commands in the foreground with a timeout, or start them in the
  background and wait for the completion notice. Never poll an output file.
- Leave no temporary file in the worktree.

## Done when

- A search of `src/` for the numbers of a slope, its length or its scales
  finds them only in `Domain.Slope` and the table. The handoff gives the
  search and explains any hit that remains.
- `npm run format` has run, `npm run check`, `npm run test` and
  `npm run test:slow` pass, and the swap
  trial gives the results above.
- The handoff holds the completed inventory of "What exists today", each
  entry with what became of it; the list of test files changed by name only;
  and the swap trial's table for F1, F9 and F19.

The supervising session then renders every analysis in `docs/corpus/` and
every gallery example at the base and at the new tree, with EB Garamond and
with the default metrics, and compares the bytes.

## Task review

Codex, 2026-12-16 (`mxqzgd8y-typicn`): nine findings, all accepted and
answered in the text above. None changes an owner's decision. G1-01: the
trial runs in the worktree, which is writable and already builds, so it needs
no second copy or cache.
