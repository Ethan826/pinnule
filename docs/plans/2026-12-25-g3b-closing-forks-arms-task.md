# G3b: closing forks at the print's angles, with light arms and even lines

Second of three tasks for G3 (`docs/plans/2026-12-25-g3-forks-procedure.md`,
approved by the owner, 2026-12-25). G3a landed (`aaed12d`). The coordinator
split the rest: this task takes forks that only close, and G3c takes forks that
open, with the fidelity check's new limit. That limit's measures are renamed,
and the ledger check refuses an entry under a new name, so the rename has to
come when the last F9 entry goes. Roles, by the owner's word of 2026-12-25:
Codex runs the task review, implements and makes every correction; Claude runs
every review, the gate included.

T is a tall letter (`Style.tallLetterOf`). A fork's depth runs from its first
line to its last. R, F and L are a slope's run, fall and length.

## Task

G2e1 put a closing fork's lines, dashed line and arms on its corners. Three
things still differ from the print. The arms run at 53.13 degrees on every fork,
where the print's are near 46 on low forks and near 60 on tall ones. They are as
heavy as the lines, where the print's are light. And each gap is sized to its
own label, so in a fork of three the middle line stands off the apex, where the
print has it level. An understood conjunction is also drawn "(and)", where the
print has "x". Draw forks that only close as the procedure says.

## The originals

The procedure's "What the print does" cites the scans. The implementer needs
none of them.

| Fact | Where |
|---|---|
| A low fork's arms are gentle and a tall one's steep, with an overlap from 6.32 to 7.77 T | 105 forks of the *Key* |
| A middle line of three is level with the apex, within 0.10 T | all 11 measured |
| Bare lines are evenly spaced whatever their labels | `n18_2913`: 3.73, 3.65 and 3.80 T |
| Arms are light | 217 arms |
| A conjunction beside an arm slides toward the inner line | `n18_2913`, `n46_2578`, `n76_1217` |
| An understood conjunction is "x" | C19's subject, scan page n59 |

## What exists today

Checked against `4667b4d`.

- `Fork.forkParts` sets `slope: forkArm`, (3, 4), in `Stacking`; `ForkStack`,
  `ForkLabels`, `ForkApex`, `ForkFrame`, `ForkLines`, `ForkHeights` and
  `ForkDraw` take the slope from there or from `Frame`.
- `ForkLabels.closingRoom` gives the first and last gap of a closing fork
  without a correlative twice an arm's depth and the label's advance, whatever
  the number of lines. Its `armMargin` uses `Spacing.lineWidth`, since an arm is
  as wide as its line.
- `ForkLabels.gapLabel` centers each label in its gap.
- `ForkStack.stackedClosing` places the lines one at a time, each as high as its
  room, the content above and any ray let it, and the last at an even number of
  falls. `ReserveBelow.droppedClear` tries later depths where a ray is in the
  way.
- `ForkHeights.settledConjuncts` measures a fork that holds coordinated
  modifiers again until a stacking puts every line where it was measured. Its
  header argues that the rounds end.
- `ForkDraw.stretchPiece` draws an outer line and its arm as one `Corner` in the
  line's role, with a miter.
- `Notation.Appositives.joinerLabel` writes "(and)" for forks and for joined
  modifiers (`Slants`).
- `LineShapes.hangingSlants`, which `Descenders` calls, takes any stroke on the
  modifiers' slope that leaves the line for a slant, and passes no apex to leave
  out. A steep arm has that slope.
- `Domain.Slope.cornerScale` is twice the least common multiple of the lengths
  in its table and already holds 5, 29 and 65.

## Rulings

Settled. "Closing fork" below means one whose sides are `Closing`.

1. (Coordinator) A fork that opens, whether or not it also closes, keeps
   today's layout whole: its slope of (3, 4), its heavy cornered arms, its rooms
   and labels. Drawings with no closing fork stay the same, byte for byte. In
   one place, where `forkParts` builds its `Stacking`, a fork is given either
   today's layout or the new one, as a closed type. Nothing downstream asks for
   the sides to decide it. G3c will change that one choice.
2. (Owner) A closing fork's arms run at (20, 21, 29) if its depth is at most
   7.4 T, and at (33, 56, 65) if it is more. The comparison is exact:
   5 × depth > 37 × T. The two slopes have names of their own in
   `Domain.Slope`'s table, beside today's `forkArm`.
3. (Coordinator, procedure, step 6) Stack at the gentle slope. If the depth is
   over 7.4 T, stack again at the steep one, with no line higher than the gentle
   stacking put it. A fork measured again by `ForkHeights` keeps the steep slope
   once it has it. The slope and the offsets come from one function and travel
   together, so that no caller can pair one stacking's slope with another's
   offsets.
4. (Coordinator, procedure, step 4) A label's room. Let the far edge be half
   the joiner's stroke, a hair and the label's ink across. Let d be F/R (far
   edge + L/F (hair + half the arm's stroke)), rounded up, and c a hair and half
   the line's stroke. In any gap a label needs its advance + 2 c. In a fork of
   two lines it also needs its advance + 2 d. In the first or last gap of a
   fork of three or more it also needs its advance + d + c. The arm's stroke is
   now ruling 7's.
5. (Owner for three lines and for bare lines of more; coordinator for the rest)
   Every gap of a fork is at least the largest room any of its labels needs.
   - Two lines, or four or more: as `stackedClosing` places them today.
   - Three lines: one gap g, a whole number of falls, the least at which the
     second line clears the first and the third, at 2 g, clears both. Its floors
     are the second line's floor and half the third's. Where a ray is in the
     way, each g is tried in turn, since a greater one does not always clear.
     The search is bounded, and says by what.
6. (Coordinator, procedure, step 7) A label is centered in its gap. In a fork
   of three or more, if that brings a first or last gap's label nearer its arm
   than d below or above the corner, it slides toward the inner line until it
   does not.
7. (Owner) A closing fork's arms are light: solid, at the width of
   `Secondary`'s stroke, whatever the role of its lines. Each arm is a stroke of
   its own from its line's corner to the apex. The line ends square at the
   corner, and there is no miter.
8. (Owner) A closing fork with a correlative (C11) keeps the frame of
   *Higher Lessons* p. 39 as G2e1 ruling 8 left it: its dashed line inside the
   corners, its outer lines running on to the arms, its rooms, its centered
   labels and `apexBound`. It takes rulings 2, 3 and 7. Rulings 4 to 6 do not
   apply to it, except that `apexBound` measures from the arm's own stroke.
9. (Owner) An understood conjunction on a closing fork is written "x", whether
   or not the fork has a correlative. Forks get a label function of their own;
   `joinerLabel` stays for joined modifiers and for forks that open.
10. (Coordinator) No modifier search takes an arm for a slant. Give
    `hangingSlants`' callers the apexes to leave out, or show with a test on a
    steep fork that no arm can start on the line they search.
11. (Coordinator) `ForkHeights`' header is brought up to date: the slope
    changes at most once, floors never fall, and with one gap the third line may
    lie at twice the greatest pairwise need, so the bound doubles.
12. (Coordinator) The independent oracles (`Test.DrawingChecks`,
    `Test.DrawingShapes`, `Test.Metrics` and what they read) find a closing
    fork's arms as single strokes at either new slope, and an opening fork's as
    corners at (3, 4). They work out positions without the layout's code, and
    keep every pair they check and every clearance they require.
13. (Coordinator) The fidelity check, its targets and its fixtures do not
    change. Its ledger loses exactly the ten parts that now pass:
    - C16, F9 and F18: four parts.
    - C19, F9 and F18, at "0: fork": four parts.
    - C19, F20, at "1: fork conjunction and" and "2: fork conjunction and".

    It keeps the other 40 of its 50 as they are,
    and gains none. If a closing fork among the fourteen sentences lies between
    7.0 and 7.4 T, the check would still ask for steep arms. Stop there and
    report it.

## Input domain

Every analysis Pinnule accepts, in EB Garamond and in the fixed test metric.

## Tests

Red first. Work out each expected value in the test, never by copying output.
Register new specs through a group the fast tier already runs.

| Fact | Must also fail on |
|---|---|
| Arms are (20, 21) on a closing fork at most 7.4 T deep and (33, 56) on a deeper one; a depth of exactly 37 T / 5 is gentle and the next even depth is not, in a metric where a lattice depth falls there | a limit of 7.0; `>=` for `>`; T taken as a number of the font |
| A fork that needs the steep slope is no less deep than its gentle stacking, and stays above 7.4 T | the floors dropped at the second stacking |
| A fork measured again stays steep once steep, where a later round alone would be gentle | the choice made afresh each round |
| Three lines: the middle line's y is the apex's exactly, on bare lines and with content on each line in turn | each gap sized by its own label; the second line placed greedily |
| Three lines: g is the least that works. Cases where the room, the first pair, the second pair, half the outer pair and a floor each set it | g one fall more; half the outer pair rounded down; a floor ignored |
| Three lines and a ray: a g that a ray refuses, and a later one that clears | stopping at the first g; stepping the third line alone |
| Four and five bare lines with different labels: every gap equal but the last, which is less than 2 F more | each gap sized by its own label |
| Content widens one gap of four and leaves the others | one gap for forks of four |
| Rooms at both slopes, for labels the size of "x", "and" and "(and)". A gap of a fork of two, an outer gap of three and the inner gap of four each follow their own formula | the two-line room for three lines; no line stroke in c; the line's stroke for the arm's in d |
| Every label keeps a hair beyond both arms' strokes at right angles, and a hair from both lines' strokes, by exact distances from the corners and the apex | a label centered that should slide; a slide the wrong way; a slide past the inner line |
| Arms are solid strokes of `Secondary`'s width from the corners to the apex, on a main clause and on a phrase's object; the lines keep their own weight and end at the corners | the line's role for the arm; a corner primitive left; the joiner's dashes |
| A closing correlative fork: today's frame, the new slopes by depth, light arms, "x" where understood | the corners' frame for it; (3, 4) left; its labels slid |
| "x" on a closing fork; "(and)" on an opening one and on joined modifiers (C12) | the shared function changed |
| Every fork that opens is as it was: `forkRows` in `Test.KeptDrawings` that only open keep their hashes, and so does every drawing without a closing fork | the new layout chosen for a fork that opens and closes |
| A closing fork inside a conjunct of an opening one, and the reverse, clear each other by the oracles | one slope read for both |
| A steep closing fork whose merged line has a descending word over a slant: the slant moves as today and no arm does | ruling 10's search left as it is, if an arm can be found |
| Rounds end: a closing fork that holds coordinated modifiers and turns steep settles, with its count of rounds asserted | an unbounded loop |

**Existing tests** that pin a closing fork's arms, labels, depth or corners
describe what these rulings change: among them `LayoutForks`,
`LayoutForkMargins`, `LayoutClosingLabels`, `LayoutClosingHeights`,
`LayoutForkStackLeast`, `LayoutReservedForks`, `ForkWorking`, `ForkReading`,
`CompoundAppositiveReading`, the G3a slope tests, and the corpus and kept
drawings' hashes. Update each by working out the value in the test's comment,
and say in the handoff which changed and why. No margin, property size, time
limit or word count is loosened. `LayoutForkStackLeast`'s brute force gains the
single gap of three lines.

## The drawings

1. Before changing any source, run `npm run build`, and write a list, one path a
   line, of every JSON analysis and CoNLL-U file under `docs/corpus/`,
   `docs/gallery/` and `test/fixtures/`. Run the command on each in EB Garamond
   and record its exit status, its message if refused, the number of
   alternatives, and every drawing's bytes, from stdout and from `--out-dir`. Do
   the same at the end from the same list, after a fresh build. Status, message
   and count are the same for every path, and so are the bytes of every drawing
   without a closing fork.
2. These 15 drawings have a closing fork and should change: C11, C16, C17, C19,
   S01, S05, D05, DS05, H08, and in the gallery compound-object,
   compound-subject, correlative, shared-complement, shared-object and
   understood-joiner. List any other that changes, and any of these that does
   not, with the reason. A CoNLL-U file or a fixture with a closing fork changes
   too; list those apart.
3. For each closing fork in the 15: its depth in T before and now, its slope, and
   how much wider or narrower the drawing is.
4. Run `npm run gallery`. Copy the kept corpus drawings it does not write under
   the procedure on `Test.Corpus.supersededRows`, adding no row. Update the
   pinned hashes, keeping every path. Remove ruling 13's ledger entries.
5. The coordinator shows the owner the originals beside the old and new drawings.
   Nothing lands before the owner approves them.

## Rules

- Add no dependency, and change no gate.
- No sentence-specific number. Each new constant cites its ruling.
- Bring up to date the notation reference, the gallery README and the comments
  of the modules that describe what changes. Write comments for a reader who
  knows Reed and Kellogg's diagrams and not this task's history.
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
- `npm run test:slow` is not run in the session; the coordinator runs it in CI
  (owner, 2026-12-25). The handoff names the slow-tier tests the change touches.
- The handoff has the drawings' comparison and lists, the tests changed with
  reasons, the mutants run for the tests table with the assertion each failed,
  and the ledger entries removed.
