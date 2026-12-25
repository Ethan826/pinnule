# G3a: a fork's arms take their slope as an argument

First of two tasks for G3 (`docs/plans/2026-12-25-g3-forks-procedure.md`,
approved by the owner, 2026-12-25). No drawing changes: every drawing stays the
same, byte for byte. Roles, by the owner's word of 2026-12-25: Codex runs the
task review, implements and makes every correction; Claude runs every review,
the gate included.

## Task

G3 draws a fork's arms at one of two slopes, chosen by the fork's height, and
leaves some forks at (3, 4) until G5. Today every fork module reads one slope,
`Domain.Slope.forkArm`, through module constants. Make each function that
depends on the arms' slope take it as an argument, and set a fork's slope in one
place for all that use it. Pass (3, 4) everywhere.

Three modules stand within six lines of the 250-line gate, and G3b adds to all
of them. Split them now, while the bytes prove that nothing moved.

## What exists today

Checked against `1f60fab`.

- `Features.Layout.ForkStack`: `latticeStep` is `forkDimensions.fall`, and
  `leastDepth`, `latticeStepping`, `apexDepth`, `lineHeights`, `onLattice`,
  `closingStep` and `lastDepth` follow from it. `stackedOffsets`,
  `stackedClear` and `stackedClosing` reach it through `stackedWith`.
- `Features.Layout.ForkLabels`: `apexScale`, `closingRoom`, `apexBound`,
  `armRun`, `boxBounds`, `leftBound` and `rightBound` read `forkDimensions`.
- `Features.Layout.ForkFrame` calls `closingRoom`, `apexBound`, `armRun`,
  `apexDepth` and `lineHeights`.
- `Features.Layout.ForkHeights` calls `lineHeights`, `stackedClear` and
  `stackedClosing`.
- `Features.Layout.ForkDraw`: `strokePolygon` and `cornerPiece` pass `forkArm`
  to `strokePolygonWith` and `miterPolygonWith`, which already take a slope.
- `Domain.Slope.cornerScale` is twice the least common multiple of the lengths
  in the table. It already holds 5, 29 and 65 (`forkArm`, `phraseFigure`,
  `shared`), so all three fork slopes fit it.
- Lines: `Fork` 248, `ForkLabels` 247, `ForkFrame` 244.
- Tests that call these functions: `LayoutForkSpacing` (`apexBound`,
  `armRun`), `LayoutForkStackLeast`, `LayoutClosingHeights` and
  `LayoutReservedForks` (the stackings).

## Rulings

1. (Coordinator) Every drawing, pinned hash, fixture, gallery file, preview and
   ledger entry stays as it is.
2. (Coordinator) A fork's slope is chosen in one place, where `forkParts`
   builds its `Stacking`, and is `forkArm` for every fork. It is a field of
   `Stacking` and of `Frame`. Stacking, label rooms and the frame read it from
   the first, and drawing reads it from the second.
3. (Coordinator) After this task only `Features.Layout.Fork`, or the module
   ruling 5 splits from it, reads `forkArm` in `src/Features`, and no module
   there reads `forkDimensions`. `Domain.Slope` drops `forkDimensions` if
   nothing uses it.
4. (Coordinator) The argument has type `Slope`, whose constructor is private, so
   that no caller can pass a triangle of its own. Its position is first in
   every function that gains it.
5. (Coordinator) The splits. From `ForkLabels`, what places the apex goes to
   `Features.Layout.ForkApex`: `apexBound`, `armRun` and their helpers. From
   `Fork`, what the labels are written with goes to
   `Features.Layout.ForkWritten`: `labelOf`, `spacingOf` and
   `linkSixteenths`. From `ForkFrame`, the conjuncts' lines go to
   `Features.Layout.ForkLines`: `linesOf`, `lineOf`, `innerEnd` and the types
   they need. If an import cycle or the gates require another cut, choose it
   and name it in the handoff's rulings. `Fork`, `ForkLabels` and `ForkFrame`
   end at 215 lines or fewer each.
6. (Coordinator) Rounding keeps its direction in every formula.
   `closingRoom`'s and the apex bounds' formulas are already general in run,
   fall and length; comments that state them with 3, 4, 5, 6 or 8 are restated
   for any slope.
7. (Coordinator) Nothing of G3b is built here: no second slope in use, no
   choice by height, no new layout, no label change.

## Input domain

Every analysis Pinnule accepts, in EB Garamond and in the fixed test metric.
The new arguments take the slopes G3 will use: (3, 4, 5), (20, 21, 29) and
(33, 56, 65).

## Tests

Red first for the new facts. The existing tests prove that nothing moved: they
change only in imports and in a slope argument, `threeFour`, where a signature
gained one. The handoff lists each such file.

Each fact is tested for all three slopes in the input domain.

| Fact | Must also fail on |
|---|---|
| The last line of a closing stack lies an even number of the slope's falls below the first, and no less than the floors ask | the fall of (3, 4) left in; rounding down; rounding two pairs up |
| The last line of an opening stack lies a whole number of falls below, at least two | the fall of (3, 4) left in; a least depth of one fall |
| The apex lies on the slope's lattice, halfway or the step above halfway | rounding by another slope's fall |
| An arm's run for a drop of n falls is n runs, exactly | the run of (3, 4) left in |
| With the room `closingRoom` gives, a label centered in its gap keeps a hair beyond the arm's stroke at right angles, by a distance the test computes exactly from the corner and the apex; with a room 4 units smaller it does not | the length of (3, 4) left in; the margin measured across and not at right angles |
| The apex `apexBound` gives keeps every box a hair beyond both arms' strokes at right angles, opening and closing; one unit nearer the joiner it does not, where a box sets the bound | the coefficients of (3, 4) left in; opening and closing exchanged |
| A frame drawn with another slope has its arms' polygons along that slope | `ForkDraw` reading `forkArm` in place of the frame's slope |

The room is an upper bound rounded up, and the label's place in it is rounded
down, so the fifth row's "4 units smaller" is a margin the test may tighten if
the arithmetic allows it. It may not be loosened.

## The drawings

1. Before changing any source, draw every analysis under `docs/corpus/`,
   `docs/gallery/` and `test/fixtures/` that the command accepts, each
   alternative, in EB Garamond into `$TMPDIR/before`. Draw them again at the end
   into `$TMPDIR/after`, and compare the two with `diff -r`. The handoff gives
   the count and the result.
2. Run `npm run gallery` once at the end. `git status` then shows no drawing. If
   it shows one, a drawing moved: find why.
3. `node scripts/fidelity.mjs` passes with the ledger as it is.

## Rules

- Add no dependency, and change no gate.
- The module comments of the files touched stay true: each new module says what
  it holds, and those it came from no longer claim it. Write comments for a
  reader who knows Reed and Kellogg's diagrams and not this task's history.
- Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes` and
  `readable-functional-code` first. Load `gate-integrity` only if you write or
  change a gate, add an exemption, or judge whether a green run counts as
  evidence.
- Files keep to 250 lines and 80 columns.
- This project configures no `tl-test`. Run the check commands directly,
  `npm run build` and `node scripts/fidelity.mjs` among them.
- Run every shell command from the worktree's root. Do not use a shell
  here-document: the sandbox refuses the temporary file zsh makes for it.
- Run long commands in the foreground with a timeout, or start them in the
  background and wait for the completion notice. Never poll an output file.
- Put every list the handoff needs in the handoff message itself. Leave no file
  in the worktree that is not part of the change.

## Done when

- `npm run format` has run. `npm run check` and `npm run test` pass.
- `npm run test:slow` is not run in the session. The coordinator runs it, with
  the other two, in CI on the finished commit (owner, 2026-12-25). The handoff
  says it was not run.
- The handoff has the drawings' comparison, the tests changed with reasons, the
  mutants run for the tests table with the assertion each failed, and the line
  count of every fork module.
