# G3: forks from the corners, at the print's angles (revision 3)

Approved by the owner, 2026-12-25, with the recommendations now under
"Decided by the owner". Two adversarial reviews rejected
revisions 1 and 2 (`2026-12-21-g3-forks-procedure.md`,
`2026-12-25-g3-forks-procedure-r2.md`); "What changed" answers the second. That reviewer then checked revision 3 and
said to approve it with fixes, which are written in here.
It extends G2e1 (`docs/plans/2026-12-19-g2e1-closing-forks-procedure.md`,
revision 7). T is a tall letter. **A fork's height is measured from its first
line to its last, line center to line center.** Model and checks:
`forkmodel10.py` and `forkruns10.py`; `sheet3.png` sets four bare forks beside
their originals. These, the earlier revisions and the reviews' scripts
(`review1/` to `review3/`, `r3checks/`) are on the owner's machine in
`~/Desktop/pinnule-state/geometry-design/g3/`.

G3 takes 33 of the 50 ledger departures, all in C16, C19 and C23: F4, F8,
F9, F10, F18 and F20.

## Decided by the owner

- Directions, line weights and "x" for an understood conjunction
  (2026-12-16); closing forks' common length and body-size labels
  (2026-12-19).
- Three-line forks have equal gaps, so that the middle line is level with the
  apex (2026-12-25), though "x, and" then comes out deeper than the print.
- Arms turn steep above 7.4 T, line to line, as a convention of ours
  (2026-12-25). The earlier 7.0 was measured between the arms' inked ends,
  which stop about 0.4 T short.
- Bare lines of a fork of four or more are evenly spaced too (2026-12-25).
- An opening fork with a correlative keeps today's layout for now
  (2026-12-25). No original was found among the opening forks viewed; the rest
  of the *Key* has not been searched by eye.
- C11 keeps its frame (HL p. 39) and takes the new angle and light arms
  (2026-12-25). Its printed arms are near 43 degrees and thinner than its lines.
- F9 in the fidelity check moves to 7.4 T with its bounds kept (2026-12-25).
- A relative clause under an upper line of an opening fork is drawn with a
  bent connector and a short line (`proposal-3.png`, 2026-12-16). G5 builds it.

## What the print does

`forks.json` holds 78 forks. The review's looser search refound 77 and
proposed 25 more; all 25 were viewed by the coordinator. Two inner forks
that neither search lists were read off the scans (`n59`, C19's object;
`n108`, "rivers and brooks and ponds"). That makes 105. Others may remain.

1. **An opening fork's lines start together on the dashed line** and mostly
   end ragged; each word is centered on its own line. Seven of the 50 crops
   also close, and those end flush. `n65_1855`, C23's original, only opens
   and looks flush by eye.
2. **The dashed line runs corner to corner.** The conjunction stands on the
   apex's side of it, inside the triangle, and reads upward in a fork that
   opens. `n92_1817` has neither line nor conjunction; `n80_1434` and
   `n81_1672` have the line alone.
3. **An understood conjunction is "x"** where one is shown.
4. **A middle line starts at the dashed line. In a three-line fork it is level
   with the apex:** within 0.10 T in all 11 such forks measured.
5. **Lines are evenly spaced where they are bare,** whatever the labels:
   3.35 and 3.37 T for "x" and "and" (`n60_985`); 3.73, 3.65 and 3.80
   (`n18_2913`). The widest difference on bare lines is 0.5 T (`n118_2385`). Three-line forks stay nearly even with content (6.55 and
   6.41, `n76_1217`). The five-line `n46_2578` does not: 5.93, 5.21, 7.33 and
   7.05.
6. **Arms are light.**
7. **Arms are steep on tall forks and gentle on low ones, with an overlap.**
   The lowest steep fork is 6.32 T (`n108`) and the highest gentle one 7.77
   (`n36_490`). A limit of 7.4 T gets five of the 105 wrong: `n108`, `n59`'s
   object and `n54_588` are steep below it, `n98_1157` and `n36_490` gentle
   above it. `n61_2594`, at 7.40, stands on the limit; any limit from 7.40 to
   7.44 gets the same five wrong. A limit of 7.0 gets six wrong.
8. **A long conjunction beside an arm slides toward the inner line** in forks
   of three or more: "and" by 0.12 to 0.74 T. "x" is centered in five of the
   opening forks measured and slides in five forks.

## The procedure

1. **Clauses.** On a fork that only closes, clauses are placed before the line
   is solved, as in G2e1 revision 7, step 1. A fork that opens, whether or not
   it also closes, keeps today's layout until G5 if a relative clause is still
   pending when one of its conjuncts' lines is measured (`fragment.pending`).
   Only its labels change (step 3).
   - A clause on a conjunct's own word counts, and so does one on the object of
     a phrase hung there ("They rang bells in towns that we saw and drums").
   - A clause inside an inner fork's conjunct belongs to the inner fork alone
     ("They sang and rang bells that we saw and drums"). One on the inner
     fork's shared modifiers counts for the outer fork.
   - A clause on the fork's own shared modifiers does not count: it is placed
     further out.
2. **Lines.** Each conjunct is solved alone, as in G2d, with rows against the
   fork's sides. The rows cover the band just above the line, every band below
   it unless it is last, and every higher band unless it is first
   (`ForkRows.inside`).
   - Opening side, with or without a closing side: the dashed line stands at
     the lines' start, and content keeps 1/16 em from its stroke.
   - Closing side: G2e1's rows.
   - A fork that only opens keeps each line's own length. Any other gives
     every line the longest one's length.
3. **Labels.** Body size, room by ink. On an opening side they read upward,
   the mirror image of a closing side. An understood conjunction is "x"
   in every fork, those that keep today's layout included. Joined modifiers
   keep "(and)" until G4.
4. **Room for a label.** Let d be the depth below a corner at which the arm
   keeps 1/16 em beyond its stroke, at right angles, from the label's far
   edge. For an arm of run r, fall f and length l,
   d = f/r (edge + l/f (1/16 em + half the arm's stroke)), rounded up.
   Let c be 1/16 em plus half the line's stroke.
   - In any gap a label needs its length + 2 c.
   - In a fork of two lines it also needs its length + 2 d.
   - In the first or last gap of a taller fork it also needs its length
     + d + c.
5. **Stacking.** Every gap of a fork is at least the largest room any of its
   labels needs. No line is placed higher than an earlier stacking of the same
   fork put it, whether the fork is stacked again at the steep angle or measured
   again by `ForkHeights`. Beyond that:
   - Two lines, or four or more: each line goes as high as the content above
     lets it, the last an even number of steps of the arm's fall below the
     first. So bare lines are even and content may widen a gap.
   - Three lines: one gap g, a whole number of the arm's falls, the least at
     which the second line clears the first and the third, at 2 g, clears
     both. Its floors are the second line's last offset and half the
     third's. With rays, each g is tried in turn, because a deeper place does not
     always clear a ray.
6. **Angle.** Stack at (20, 21, 29). If the fork is at most 7.4 T deep, keep
   that. If not, stack again at (33, 56, 65). Step 5's floors keep that second
   stacking above 7.4 T. Both sides of a fork take one angle. A fork that
   `ForkHeights` measures again keeps the steep angle once it has it.
7. **Labels placed.** Each is centered in its gap. If an arm is too near, it
   slides toward the inner line until step 4's d is met.
8. **Frame.** Arms run from the outer corners to an apex exactly halfway. Each
   is a light stroke of its own that ends at the corner of its line. Changed by
   the owner, 2026-12-25: the arm meets the line with no notch. At a heavier
   line it starts behind the line's end, on its own slope, by the fewest whole
   lattice steps that hide its square end. At a line as light as the arm, the
   two are one mitered corner.
9. **Correlatives.** A fork that opens and has "both", "either" and the like is
   laid out as today. One that only closes keeps the frame of HL p. 39 (G2e1
   ruling 8) and takes step 6's angle and step 8's light arms.

## Restrictions

| Restriction | Why thought harmless | Challenge |
|---|---|---|
| The apex is exactly halfway | The print's lean is at most 0.21 T in three-line forks | `n91_1046`, two lines, leans by 10% of its height |
| Three-line gaps are equal even with content in one | The print's differ by at most 0.5 T | Deep content under the first line alone also deepens the second gap |
| One room for every gap | Bare lines are even in the print | "x, x, and" is 13.1 T; with own rooms it would be less |
| Height alone sets the angle | Best simple limit found | The five forks in point 7 |
| Every gap has a label | The analysis format gives one | `n80_1434`, `n81_1672`, `n92_1817` |
| Lines that only open are ragged | Most are | `n65_1855` |
| Forks that open and hold a clause keep today's layout | It lasts only until G5 | They keep the 53-degree heavy arms beside new ones |
| One deep line doubles its cost in a fork of three | Even gaps are the owner's choice | A three-line inner fork on an outer line: 11.04 T, 9.90 with separate gaps |
| An inner fork may reach level with, or past, an outer line that is short | Today's code does it (`review2/out/nest_past.png`) | Not seen in the originals viewed (`n61`, `n108`) |
| Correlative forks keep today's frame | The owner's choice for C11 | None seen that opens |
| "x" takes a tall letter's height across | Conservative | A lone "x" fork is 3.33 T |

## Claims

| # | Claim | Backing |
|---|---|---|
| F1 | No content meets the dashed line, an arm or another conjunct; no label meets an arm or a line's stroke; every label is inside its triangle | `violations`, which rebuilds the frame from its corners |
| F2 | Every fork's angle matches its final depth | `violations`; `forkruns10.py boundary` (2,500 box depths about the limit, none wrong) |
| F3 | The middle line of three is exactly level with the apex; bare lines of a taller fork are even to under two of the arm's falls | `violations` |
| F4 | Each rule is needed: opening rows, the line's stroke, both arms for two lines, common gaps | Mutants |
| F5 | Bare depths: "and" is 0.2 T above the print's deepest and 1.5 above its shallowest; "x, and" and "and, and" are within 0.9 T of every original | Table |
| F6 | Measuring again ends (`ForkHeights`), given step 5's floors | `r3checks/settle.py`, the second review's simulation at 7.4 T: 1,000 forks without rays, at most 11 rounds; 400 with rays, at most 9; no line rose. The bound in `ForkHeights`' header must double for a fork of three |
| F7 | On a closing fork, placed clauses and their connectors are content, and F1 covers them | The model has a clause's box. Connectors: argument, from reading the code |

**Results.** The grammar is in `forkruns10.py`. It differs from revision 2's in
one way, made before any run at 7.4 T: a fork with a clause is only closed.
Seeds 1 and 2, 250 forks each: 1,094 placements, none in violation. Mutants
caught in seed 1, of 548 placements: line's stroke left out 395, each gap by
its own label 278, three lines not centered 185, one arm's room for two lines
129. Of 149: G2e1's rows on the opening side 37, no rows at the dashed line 42.
The second review's own check (`r3checks/indep2.py`), which shares no code with
the model, also passes at 7.4 T, its 40 nested forks included.

Revision 2's separate hold above the limit is dropped, because the floors do its
work: over 484 placements and 200 limits (`review3/floors.py`), 64,781 steep
choices, the floors alone never landed at or under the limit.

`violations` shares with the procedure where content stands and how large a
label is. Not modeled: rays, shared modifiers, real glyph shapes.

| Joiners, bare lines | Model | Print, line to line |
|---|---|---|
| and | 4.80 T | 3.33 to 4.58 |
| x, and | 7.15, gentle | 6.40 to 7.78; five gentle, `n26_2795` steep |
| and, and | 7.15, gentle | 6.32, steep; 7.29, gentle; 7.44, steep |
| x, x, and | 13.14, steep | 11.17 (`n18_2913`) and 12.22 (`n59`), both closing and steep |
| x, x, x, x | 11.68, steep | 13.21, steep, with a modifier on each line (`n43_2023`) |

**Known cost of 7.4 T:** C19's object fork is about 7.10 T today and stays gentle;
its original is steep.

## For the implementation

- `ForkStack` (`latticeStep`, `apexDepth`, `leastDepth`), `ForkLabels`
  (`armRun`, `closingRoom`, `apexScale`) and `slopes.forkArm`, which `ForkDraw`
  uses for its polygons and miter, take one fixed slope. They must take the
  fork's.
- `ForkRows.wallRows` has no `Opening` case, and its start row assumes the
  dashed line stands before the line's start. `ForkFrame.edgesOf` must stop
  taking the least left edge, except for forks that keep today's layout.
- The fidelity check's F9 changes, as the owner approved. 7.0
  becomes 7.4 in `targets.json` (`upTo`, `above` and the measures' names),
  `gentleForkHeight` and its comment, the names and four heights in
  `fidelity-forks.test.mjs` and `fidelity-mutant-cases.mjs`, and the design's
  lines 31, 32 and 49 to 51. The samples become 85 up to 7.4 T and 20 above.
  The bounds stay (41 to 53 and 59 to 64 degrees) but no longer hold every
  sample: 11 of the 85 and 4 of the 20 fall outside. The rename lands in the
  same change that removes the F9 ledger entries. `departures-start.json` is
  pinned and stays as it is.
- `joinerLabel` (`Notation/Appositives.purs`) also labels joined modifiers
  (`Slants.purs`), so forks need a label function of their own; changing the
  shared one would alter C12.
- Which forks keep today's layout must be known before their rows are built: a
  walk of the diagram like `InPlace.forkHolds`. Today's layout keeps its (3, 4)
  slope, corner strokes, `apexBound`, lattice step and left edge, as
  correlatives need too. `Fork`, `ForkLabels` and `ForkFrame` have 244 to 248
  lines against a limit of 250, so the task plans a split.
- Tests: the "bells" drawings in `Test.KeptDrawings` stay byte for byte, and
  new ones nest a kept fork in a new one and the reverse.
- Steep arms have the modifiers' slope. `LineShapes.hangingSlants`, which
  `Descenders` calls, finds slants by slope and leaves out no apex, so a test
  must show it does not take an arm for one.
- Tests that read arms as corners change: `Test.DrawingShapes.metricsFor`,
  `ForkReading`, `LayoutForks`, `LayoutForkMargins`, `LayoutClosingLabels` and
  `CompoundAppositiveReading`.
- A light arm with a square end leaves a small notch at a heavy line's corner
  (about 0.27/16 em by the review's arithmetic). Show it enlarged. The owner saw
  it on 2026-12-25 and had it removed (step 8).
- Landed drawings change, 29 files: C16, C17, C18, C19, C23, S01 to S05, D03,
  D04, D05, D07, DS05, H08, H09, and in the gallery compound-appositive,
  -complement, -object, -phrase-object, -predicate and -subject,
  shared-complement, -modifier and -object, and understood-joiner; and, in their arms
  alone, C11 and the gallery's correlative (`review2/armed.py`).

## What changed from revision 2

| Finding of the second review | Answer |
|---|---|
| 1. Print heights ran between arm ends | Every height restated line to line; limit 7.4 T |
| 2. The lengthened line under a clause | Withdrawn; step 1 leaves those forks to G5 |
| 3. The list of changed drawings | 27 files |
| 4. A last line's clause past the apex | Same as 2 |
| 5. Step 5's floors | Stated; `ForkHeights`' bound doubles |
| 6. F7's premise | Restated |
| 7. Statements about the print | Points 5, 7 and 8, F5, the table |
| 8. A band the code does not wall | Step 2 and the model follow `ForkRows.inside` |
| 9. Code and tests left out | Added |

## Tasks

- G3a makes the fork modules take their arms' slope as an argument and
  splits the three that stand near the line limit. No drawing changes.
- G3b builds this procedure for forks that only close
  (`2026-12-25-g3b-closing-forks-arms-task.md`). Landed on 2026-12-25
  (`ead8744`).
- G3c builds it for forks that open
  (`2026-12-25-g3c-opening-forks-task.md`), and moves F9 to 7.4 T. Landed on
  2026-12-26 (`f24d95b`). The ledger check
  refuses an entry under a renamed measure, so the rename waits for the last F9
  entry to go (coordinator, 2026-12-25). It also gives "x" to the forks that
  keep today's layout, and rounds a floor from the gentle lattice up to the
  steep one, which an opening stack does not do today.
