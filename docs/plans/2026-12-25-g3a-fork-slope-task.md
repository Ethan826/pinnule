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
- Tests that call these functions or build their records: `LayoutForkSpacing`
  (`apexBound`, `armRun`); `LayoutForkStackLeast` and `LayoutClosingHeights`
  (the stackings, and a literal `Stacking` in the second);
  `LayoutReservedForks` (a stacking and a literal `Frame`); and
  `LayoutReservedSupports` (a literal `Frame`).
- `stackedOffsets` and `stackedClear` keep a last floor that is off the
  lattice: at (3, 4), a floor of 9 gives 9. Only `ForkHeights` passes floors, and
  its floors are earlier results, already on the lattice.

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

Red first for the new facts. A call with a new argument does not compile at
first, and that is not the RED wanted. Add the argument, let the function ignore
it and keep today's slope, and watch the test fail on its assertion at
(20, 21, 29) or (33, 56, 65). Then use the argument.

The existing tests prove that nothing moved. They change only in imports, in a
slope argument `threeFour` where a signature gained one, and in a field
`slope: threeFour` where they build a `Stacking` or a `Frame`. The handoff lists
each such file.

`test/Test/Tier/Fast.purs` stands at 250 lines, so register new specs through a
group it already runs, such as `LayoutForkSpacing`'s. A property that uses
`Test.Sampled` is registered in the slow tier too.

Each fact is tested for all three slopes in the input domain. R, F and L are a
slope's run, fall and length.

| Fact | Must also fail on |
|---|---|
| The last line of a closing stack lies at the least whole number of 2 F that its floor and its fit allow. With empty extents and a floor of 4 F + 1 that is 6 F | the fall of (3, 4) left in; rounding down; rounding up to 8 F |
| With floors on the lattice, the last line of an opening stack lies a whole number of falls below the first, and at least two: 2 F with empty extents and no floor. A fit of 2 F + 1 gives 3 F | the fall of (3, 4) left in; a least depth of one fall; no rounding up |
| A last line that meets a ray at its first place takes the next step of its own slope that clears: 2 F more in a closing stack, F more in an opening one | the search's step left at (3, 4); an odd step in a closing stack |
| The apex lies F times floor(depth / 2 F) below the first line. A depth of 3 F gives F, and 4 F gives 2 F | rounding to the deeper line of the lattice; another slope's fall |
| An arm's run for a drop is R times floor(drop / F): n R for n F, and 0 for F - 1 | the run of (3, 4) left in; flooring after the multiplication |
| `closingRoom` for a fork of two lines, where the arms set it: with a hair of 1, a line width of 2, half a joiner of 1, and a label 4 across with an advance of 2, the room is 26, 22 and 32 at the three slopes. The label's box, placed by `gapLabel`, then keeps a hair beyond both arms' strokes at right angles, by distances the test computes exactly from the corners and the apex. With the room 4 smaller it does not | the length of (3, 4) left in; the margin measured across |
| `apexBound` keeps every box a hair beyond both arms' strokes at right angles, and one unit nearer the joiner it does not. Four fixtures that are not symmetric: the upper arm sets the bound, then the lower, each opening and closing | the coefficients of (3, 4) left in; one arm left out; opening and closing exchanged |
| `bodyOf` draws a frame at the frame's slope: the arms' rectangles and the miters, on an opening fork, a closing one, and one with both whose line has no gap, so that its second arm is a stroke of its own | `forkArm` read again at the stroke; `forkArm` read again at the miter (two mutants) |
| A slope set in `Stacking` reaches everything: from a `Stacking` at another slope, the label rooms, the heights at which a fork is measured again, the `Frame` and the drawing all follow it. The fork is measured at least twice | `forkArm` read again at each of the four in turn |

The room's row tests today's formula. G3b gives taller forks another.

## The drawings

1. Before changing any source, run `npm run build`, so that the first drawings
   come from this commit's source. Write a list, one path a line, of every JSON
   analysis and every CoNLL-U file under `docs/corpus/`, `docs/gallery/` and
   `test/fixtures/`. Run the command on each path in EB Garamond, and record for
   each its exit status, its message if it is refused, the number of
   alternatives drawn, and the bytes of every drawing. The command prints a
   single alternative to stdout and writes several to `--out-dir`, so keep both
   forms. Do the same at the end, from the same list, after a fresh build. Every
   path has the same status, message, count and bytes both times. The handoff
   gives the number of paths, of drawings and of refusals, and the result. The
   list, the script and the drawings stay in `$TMPDIR`.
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

## Task review

Codex, 2026-12-25 (`my3f7t8u-gjgxyn`, at `57318c8`): eleven findings, all
accepted by the coordinator. None touches an owner decision. F1: the drawings,
step 1. F2 to F9: the tests table. F3 and F10: what exists today, and the edits
allowed to existing tests. F11: where new specs are registered.
