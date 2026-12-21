# G2e1: a closing fork's conjunct lines, and its adversarial review

2026-12-19. On 2026-12-19 the owner split G2e in two. G2e1 places a
closing fork's conjunct lines; G2e2 re-centers a line that is run on to a
port. This is revision 4 of the G2d procedure for the G2e1 half, written
before its task and reviewed adversarially first (owner, 2026-12-18). Model
and oracle: `~/Desktop/pinnule-state/geometry-design/g2e1/`. Crops of the
print: `.../g2e1/key-closing-forks/`.

## What the print does

All 28 closing forks measured in the *Key* (`print-measurements/
forks.json`, side "closes") were viewed by eye on the scans. Each crop
named below is in the folder above. Positions are pixels of the crop,
read by eye.

1. **A compound subject's lines end together at the joiner, and each
   starts where its own length puts it.** The left ends are ragged and
   the right ends are flush:
   - `n46_2578` ("lawn, grove, landscape, ocean, firmament"): every line
     ends at the joiner, about 562. They start at 372, 378, 335, 378 and
     328, and the long words have the long lines.
   - `n18_2913` ("Days, months, years, ages"): they start at 593, 570,
     580 and 597 and end at 720.
   - The same holds for "Plato / Aristotle", "Louis XVI / Marie
     Antoinette", "wife / children" and "Tobacco / potato" in the
     montages.
   No line in any of the 28 is carried on past its own length.
2. **Each word stands centered on its line**, as on any other line (A5).
3. **Every conjunct but the last keeps its content left of the joiner.**
   Examples are "of lever the" under "forms" (C16, *Key* 20.7), "of
   person" under "Stillness" (`n60_2843`), "one story" and "two story"
   (`n76_1217`), and "The verdant" and the rest in `n46_2578`. None of the
   28 has an upper conjunct whose content crosses the dashed line.
4. **The last conjunct's content may run on past the joiner, under the
   lower arm.** In C16, "of hinges" runs to about 690 against a joiner at
   490. Other cases are "of features" under "steadiness" and "with
   sky-lights" (`n76_1217`).
5. **Each conjunct stands wholly below the one above it.** Its words stand
   below the lowest point of the content above (C16: "the" under "lever"
   reaches 245, "kinds" starts at 262). No crop shows a word tucked in
   beside a deeper modifier above it.
6. **A fork that both opens and closes runs every line from its opening
   joiner to the closing arms, all of one length, each word centered on
   its line.** Examples are "tastes / smells", "blunt / callous",
   "Russia / Austria / Prussia", "rain / dew" and "took / held". None of
   the conjuncts seen has a divider or a modifier of its own.

## What Pinnule does today

Pinnule now (`now-c16-c19-c23.png`), checked against `c794b32`:

- `ForkFrame.edgesOf` puts a closing fork's joiner a hair past the greatest
  x that *any* conjunct occupies, the last one's deep phrases included.
  `lineOf` then runs every line from x = 0 to the joiner, so the lines
  are flush on the left and carried on to the right. "forms" and "kinds"
  (C16) stand at the start of lines carried past "of hinges", 5.50 and
  5.63 T left of center (ledger, F4, labeled G3). "stalk, bud, flower,
  seed" (C19) are left-aligned in the same way.
- Each conjunct's line is solved by G2d (`Line.lineAt`) and then
  lengthened by the frame without re-centering (G2d ruling 8).
- `ForkStack` stacks the conjuncts by Kennedy's fit on the transposed axis,
  in columns, each line reserved as a strip across the fork's edges.
  `ForkHeights` measures again where the stacking puts a line, for a fork
  that holds coordinated modifiers.

## The procedure (revision 4, for closing forks)

Let a closing fork have conjuncts 1 to m, top to bottom. A fork that both
opens and closes follows the same steps with the change in step 4.

1. **The joiner as each line's end piece.** Conjunct i's content must
   stay 1/16 em clear of the joiner in every band the joiner spans beside
   it: its line's own band, every band below its line unless it is the
   last conjunct, and every band above its line unless it is the first.
   In G2d's program these are rows of a kind it already has: content
   against the line's right end (`Location.Boundary`), with the joiner's
   distance past the line's end (hair plus half the joiner's stroke) in
   the bound. No new kind of row, no new variable.
2. **Each line solved alone** by G2d's exact shortest line with those
   rows: the least total T_i, its words and modifiers centered by one
   distance in each stretch.
3. **Right-aligned at the common end.** E = max T_i. Line i runs from
   E - T_i to E, and the joiner stands its distance past E. No line is
   lengthened, so nothing is re-centered after the solve.
4. **Both sides (opening and closing).** Every line starts at the
   opening joiner and runs to E = max T_i. A shorter line's last stretch
   takes the extra length, and its words and modifiers re-center on that
   stretch. The earlier stretches keep their solved widths. With one
   stretch, the usual case in the print, this centers the word on the
   whole line.
5. **The frame from there.** The arms run from the outer lines' ends at E
   to the apex, and the inner lines end at the joiner (or at E on a
   closing side without one). The labels and the apex are placed as
   today, against the new joiner.
6. **Stacking unchanged.** `ForkStack` stacks the conjuncts as placed,
   each strip running from its own left end to the joiner. Because no
   x depends on the stacking, the stacking is computed once. For a fork
   that holds coordinated modifiers, `ForkHeights`' measuring again is
   unchanged too: each round measures, solves (steps 1 to 4) and stacks,
   and its bound argument holds as written.

### Why the stacking no longer feeds back

Step 1's bands are fixed by the conjunct's index alone (first, last,
neither), not by where the stacking puts the lines. Every conjunct's
content lies within the joiner's height. Below the line, conjunct i
(i < m) lies above line i + 1, whose strip reaches the joiner. Above the
line, conjunct i (i > 1) lies below conjunct i - 1. So writing the rows
for whole bands, and not for the depth the stacking happens to give,
loses nothing. The rows, and therefore each T_i, E and every x, are
fixed before stacking. Stacking then sees fixed columns. Revision 3's
loop (re-centering changes the columns, the columns change the stacking,
the stacking changes the joiner's height) cannot arise.

## 1. Claims ledger

| # | Claim | Backing |
|---|---|---|
| G1 | The placement meets every line's own G2d clearances, every line ends at E, and every conjunct's content clears the joiner where the joiner spans it | Oracle: `fork_violations`, independent of `place_fork` (results below) |
| G2 | Each line is the least line meeting its own clearances with the joiner at its right end, and its widths are the same as the brute force's | Oracle: `least_alone` (brute force over widths and fork offsets) against the solver, per line |
| G3 | E is the least common end: no fork with every line meeting G1 ends sooner | From G2: E = max T_i, and line i cannot end before T_i |
| G4 | Lengthening a line's last stretch (step 4) keeps every clearance | Argument: each row has a nonnegative coefficient on the last width, and the centered content moves right by half while the end moves by the whole (G2d R5). Oracle: every line extended by 0 to 24 units, checked by the semantics |
| G5 | Nothing in steps 1 to 4 depends on the stacking | By construction: the rows depend on the conjunct's index only (argument above). The task's test: the same fork stacked at two depths gives the same x for every shape |
| G6 | `ForkHeights`' measuring again still ends | Argument, not yet checked: its bound depends only on heights, and each round's x are a function of the measurement at those heights |
| G7 | It matches the print: right ends flush, left ends ragged, words centered; upper content inside the joiner; the last conjunct's content may pass it | 28 crops by eye (above). The task's fidelity check: C16's F4 entries clear |
| G8 | The fork is never wider than today's | Argument: today's joiner is past every conjunct's content in every band, and step 1 asks for less. Oracle: the "today" variant is never narrower |

## 2. Restrictions table

| Restriction | Why believed harmless | Challenge example |
|---|---|---|
| Rows are written for whole bands above and below the line, not for the depth between the first and last lines | Every conjunct's content lies within that depth (argument above) | Conjunct 1 has a deep phrase on its far left, and conjunct 2 is short and right-aligned. The column fit could let line 2 rise beside the phrase, so the phrase reaches below line 2. Its rows still keep it left of the joiner: more than needed, never less |
| The last conjunct's content may pass the joiner; nothing checks it against the lower arm | The arm rises above the last line, and the content hangs below it | Content of the last conjunct *above* its line (a raised relative-adverb slant) right of E. Step 1 keeps the above-line bands walled for i > 1, so it is kept left |
| The first conjunct's content above its line is not walled | The joiner and the arms lie at or below line 1 | None found |
| A both-sides fork gives the extra to the last stretch | The print's both-sides conjuncts have one stretch each, so it is the whole line | A both-sides conjunct with a divider. **No original seen**: an owner decision (open item 1) |
| Stacking keeps its columns | Unchanged code; every drawing in the print stacks wholly below, which the column fit allows | A fork whose second word could tuck in beside a deep modifier above. The fit lets it rise, and the print never shows that. Open item 2 |
| A conjunct's held line (`HeldLine`, a pending relative clause) may run past the conjunct's anchors | The clause is part of the conjunct's content, so its shapes are walled | A held line running right past E. Open item 3 |

## 3. Soundness pass

Inputs tried, to make the procedure accept a fork that crosses its
joiner:

- Long content (10 to 22 units) in every band of the upper conjuncts,
  under lines of one to three stretches, with fork slots and leaning
  dividers (the G2d generator): G1 held on every fork.
- Content only above the line on a lower conjunct, and only below on the
  first: covered by the band rule, held.
- The variant with no wall (each line bare, right-aligned): the content
  crosses the joiner on most forks (below). So the rows are what keeps
  the placement sound.

## 4. Completeness pass

Valid forks built from the semantics: for each line, the least total at
which a brute force finds widths and fork offsets with the joiner cleared
(`least_alone`). The procedure found the same total, and the same widths,
on every line the brute force finished within its bound.

## 5. Distinguishing examples

- **Today's rule** (joiner past every conjunct's content in every band):
  never narrower, and wider whenever the last conjunct's content runs
  past the others' lines (C16: "of hinges"). This separates G7 and G8
  from the variant that walls the last conjunct too.
- **No wall** (lines bare, right-aligned at the longest): narrower, and
  unsound. This separates G1 from "right-align the G2d lines".
- **Revision 3's rule** (for both sides, the lexicographically least
  widths at the longer total): changes the earlier stretches' widths
  where the extra could go elsewhere. Step 4 keeps them. The only
  original with two-stretch conjuncts ending together is the compound
  predicate (an opening fork), where "eye" and "retina", the last
  stretches, take the length.
- **Walling by depth, not by index** (rows only down to the next line):
  the same placement on every fork, by the argument above, but its rows
  depend on the stacking, and so it reintroduces the loop. G5 separates
  them by construction. The task's test pins it.

## 6. Oracle

`forkmodel.py` (semantics `fork_violations`, brute force `least_alone`,
procedure `place_fork`) and `runs.py`. It reuses revision 3's line
semantics `violations3` and its solver `solve_line`, both checked in G2d
against brute force (`2026-12-18-g2d-procedure-review.md`).

- Grammar: two to four conjuncts. Each conjunct line has one to two (or
  three) stretches from G2d's `runs4.gen`: centering spans 0 to 4, own
  widths 2 to 5 more, seven bands from -2 to 4, each empty, short (0 to
  3) or long (10 to 22), middle stretches mostly empty in deep bands,
  leaning dividers in 3 of 10, forks in 1 of 4, no port. Joiner distance
  J = 1, margin C = 1.
- Bounds: the brute force tries totals up to 40, 70 or 55, as given per
  run; a line past its bound is counted and not compared.
- Results (seed, forks, most stretches per line, bound):

  | Run | G1 sound | Lines least (G2) | Past bound | Same widths | Both sides sound (G4) | Extension 0 to 24 breaks | Today wider | No wall violates | Revision 3's rule moves earlier widths |
  |---|---|---|---|---|---|---|---|---|---|
  | 1, 40, 2, 40 | 40/40 | 87 | 32 | all | 40/40 | 0 | 12 | 39 | 1 |
  | 2, 150, 2, 70 | 150/150 | 446 | 5 | all | 150/150 | 0 | 36 | 131 | 1 |
  | 3, 60, 3, 55 | 60/60 | 138 | 42 | all | 60/60 | 0 | 10 | 49 | 4 |

  Slowest fork, solve only: 0.01 s in Python.
- Mutants of the band rule (`mutants.py`, seed 5, 200 forks), each run
  through the semantics: walling only below the line is caught on 76
  forks, only above on 125, only the line's band on 153. The oracle can
  tell the rule from each of them.
- No grammar changes between runs.
- Bounded evidence: lines of at most three stretches, shapes as band
  intervals, the joiner a straight wall. The arms, the labels and the
  stacking are not modeled. G5 and G6 rest on argument.

## 7. Open items

1. **A both-sides conjunct with a divider.** No original has been seen.
   Step 4 gives the extra to the last stretch, the same rule as the
   compound predicate original's flush right ends. That needs the
   owner's word, or a search of the *Key* for such a fork.
2. **A word tucked in beside a deeper modifier above.** The column fit
   allows it, and the print never shows it. Keep the fit (no change, and
   no corpus drawing does it, which the task can check), or stack each
   conjunct wholly below the one above? An owner decision. Today's
   behavior is kept unless the owner says otherwise.
3. **A conjunct with a pending relative clause** (`n110_2588`, "men /
   women" with "whom" clauses). Its held line is placed before the frame.
   The task must check that the held line lies within E - T_i to E, or
   take its ends as the line's own.
4. **G6** is argued, not tested. The task's test: a fork holding
   coordinated modifiers settles, and its rounds are counted.
5. **Opening forks** keep their lines and words as today (G3: C19's
   "figure, harmony" and C23's "brain, breath" F4 entries).

## 8. Adversarial review

An independent Claude reviewer, 2026-12-19, given this document, the
model, the crops and the code. Its scripts are in `.../g2e1/review1/`.
Checked by the coordinator where marked.

1. **The outer lines still run past E (blocker; confirmed in the code).**
   `ForkLabels.apexBound` puts the apex at least `armRun` past the
   joiner, and further where a label's box would meet an arm. `lineOf`
   then ends each outer line at the apex less its arm's run. The outer
   lines are drawn past E by J, plus the label push, which depends on the
   gaps' depth and so on the stacking. C19's ledger already records this:
   F8, the dashed line ending 2.06 and 1.78 T short of the corners. G1, G5
   and step 5 are false. In the print, the arms start at the lines' ends
   at the joiner ("Time / tide", "Washington / Lafayette").
2. **G8 is false (major).** Walling a centered stretch inside the solve
   costs twice its overhang, because the content moves half as far as the
   line's end. Today's joiner costs the overhang once. The proposal is
   wider on 90 and 98 of 150 forks, by up to 22 units, and the oracle's
   "today" variant was not today's rule. This may match the print
   ("Stillness" is lengthened with its word centered), but the claim must
   become an approved widening, measured on the corpus.
3. **The oracle is circular on the band rule (major; confirmed).**
   `fork_violations` uses the same `walled_bands` as `place_fork`. With a
   wrong rule everywhere, the oracle still reports every fork sound, while
   on 90 forks a phrase crosses the joiner. The semantics need geometry:
   stacked line heights, the joiner's span, label boxes and arms.
4. **Step 6 changes the stacking (major; confirmed in the code).** Today
   `stripOf` reserves a closing fork's lines from 0, which keeps each
   conjunct wholly below the one above. Ragged starts let a short lower
   line rise beside a deep phrase above, which the print never shows.
5. **Both sides (major).** No row keeps content right of the opening
   joiner (106 of 300 forks have content left of the line's start), and
   the closing apex, from `edges.high`, still includes the overhangs step
   1 now allows.
6. **G5 is false for forks measured in place (minor).** Their shapes
   change from round to round. Termination holds by `ForkHeights`'
   argument.
7. **Print claim 1 is overstated (minor; confirmed by eye).** "Time /
   tide", "Washington / Lafayette", "Rhine / Rhone", "horses / cattle",
   "desire / prayer" and "Stillness / steadiness" are flush at both ends,
   with the shorter word centered on the longer line. Ragged left ends
   appear where the lengths differ widely (`n46_2578`, "Plato /
   Aristotle", "Louis XVI / Marie Antoinette", "wife / children"), and
   "Tobacco / potato" is ragged too.
8. **The G4 run checked only the line's band (minor).** Rerun with each
   line's real bands: 0 breaks in 22,500 extensions.
9. **A fork slot as the last stretch does not re-center (minor).**
10. **`HeldLine` extends a conjunct's line on the left too (minor).**
11. **The lines past the oracle's bound are mostly ones with an active
    joiner row (minor):** 25 of 32, against 43 of 87 compared.

Tried and not broken: G4's argument, G6's termination, the gap labels
and the correlative against the walled bands, the last conjunct's content
past the joiner (lower arm, shared modifiers, next stretch), the content
to `Boundary n` row, print claims 3, 4 and 6.

## Decision

Reject as drafted. Revision 5 needs the owner's answer on line lengths
(finding 7), arms that start at the lines' ends with label room from the
stacking (finding 1), strips kept from the fork's low edge (finding 4),
rows against the opening joiner (finding 5), and semantics with geometry
(finding 3).

## Owner's decision, 2026-12-19

Line lengths (finding 7): every conjunct line of a closing fork runs the
length of the longest, flush at both ends, each word centered on its line
("Approved as recommended"). The ragged left ends of revision 4 go.

## Revision 5

Model and oracle: `forkmodel5.py`, `forkruns5.py`, `leastcheck5.py` and
`exact3s.py` in `.../g2e1/`. `exact3s.py` is revision 3's `exact3.py`
with one change: a divider may stand at the line's start (index 0), for
the opening joiner. Both its semantics and its program loop from 0 when
one does.

### The procedure

Let a fork that closes have conjuncts 1 to m, top to bottom. A fork that
only opens is unchanged (G3).

1. **The joiner's rows.** Conjunct i's content keeps 1/16 em from the
   closing joiner in its line's band, in every band below its line unless
   it is the last, and in every band above its line unless it is the
   first. These are G2d rows against the line's right end
   (`Location.Boundary n`), with the joiner's distance past the line's end
   in the bound. On a fork that both opens and closes, the same bands keep
   1/16 em from the opening joiner (rows against `Boundary 0`, the line's
   start). The bands depend only on whether the conjunct is the first,
   the last or neither.
2. **Each line solved alone** by G2d's exact shortest line, with those
   rows: its least total T_i.
3. **One length.** E = max T_i. Every line starts at the fork's common
   start (x = 0 on a closing fork, the opening joiner's line ends on a fork
   with both sides) and ends at E. A shorter line's last stretch takes the
   extra length, and its words and modifiers re-center on that stretch by
   their one distance. The earlier stretches keep their solved widths. A
   last stretch that is a fork slot is not centered (G2d ruling 6), so its
   extra becomes line after the fork.
4. **The frame at the lines' ends.** The closing joiner stands its
   distance past E. Both outer lines' arms start at their lines' ends, at
   E, and meet at the apex, halfway down the stack. The inner lines end at
   the joiner (at E on a closing side with no joiner). On a fork with
   both sides, the opening joiner and arms meet the lines' starts in the
   same way. The apex is no longer pushed out (`apexBound`'s push and
   `lineOf`'s `apex - armRun` go). Instead the room comes from the
   stacking, which gets two more floors on rows only:
   - each gap is deep enough that its label's box lies a hair inside the
     arms;
   - the last line lies an even number of lattice steps below the first,
     so the apex is exactly halfway and both arms have the same run.
5. **Stacking.** `ForkStack` as today, with the strips from the common
   start to the joiner as today, plus step 4's floors. No x depends on the
   stacking: the rows depend only on each conjunct's index, and E and
   every width are fixed before stacking. On a fork measured in place
   (coordinated modifiers, `ForkHeights`), each round measures, solves and
   stacks, so x may change between rounds. Its bound depends only on the
   heights and holds as written.

### Claims ledger, revision 5

| # | Claim | Backing |
|---|---|---|
| H1 | No content meets the joiner, a label, an arm or another conjunct's content or line, and every line is G2d-valid at its final length | Oracle: `geo_violations` computes each shape's row and x from the stacking and the frame and tests them pairwise. It does not use the band rule (finding 3) |
| H2 | Each line's solve, with the joiner rows (and the opening joiner's), is the least line and the brute force's widths | Oracle: `leastcheck5.py` against `brute3` on the same rows |
| H3 | Each band of step 1 is needed: dropping any of them lets content meet the frame | Oracle: five mutants of the band rule, each caught by `geo_violations` |
| H4 | The extra length kept at the last stretch breaks nothing | Oracle: H1 checks every line at its final length. G2d R5's argument |
| H5 | No x depends on the stacking (not for a fork measured in place) | By construction (step 5). The task's test: one fork, its floors forced to two depths, gives the same x |
| H6 | Step 4's floors end | Argument: each only lowers a gap, a lower gap moves the arms apart, and a gap deep enough for its label always exists |
| H7 | The fork is wider than today's where an upper conjunct's content runs past the other lines (finding 2) | Oracle: wider on 428 of 700 forks, median 6 and at most 21 units, and narrower on 65. The print lengthens such lines ("Stillness"). The task shows the owner every corpus drawing that widens |
| H8 | It matches the print: lines flush at both ends with words centered, arms from the lines' ends, labels inside the arms, upper content inside the joiner, the last conjunct's content free to pass under the lower arm | The crops by eye. The task: C16's F4 entry and C19's closing-side F4 and F8 entries clear |

### Oracle, revision 5

- Grammar as revision 4's (G2d's `runs4.gen`, two to four conjuncts, one
  to two or three stretches each), plus the frame: the joiner a column on
  every row from the first line to the last, J = 1 past the lines' end;
  each gap's label a box 1 wide and 2 rows tall, centered in its gap; the
  arms one column per row; stacking by Kennedy's fit on columns of rows
  (each conjunct one interval of rows per column, strips included).
- **Changed after a run:** the first run of `forkmodel5` stacked by rows
  without filling holes, so a line could sit between a conjunct and its
  own deeper content through an empty band. That gave 4 and 3 violations
  in 150 forks. `Domain.Extent` cannot do this, and the model now stacks
  as it does. Results below are from after the change.
- Results:

  | Run (seed, forks, stretches) | H1 closing | H1 both sides | Mutants caught (no wall, line band only, above only, no below for the first, below only; both sides no wall) | Wider than today / narrower |
  |---|---|---|---|---|
  | 1, 150, 2 | 150/150 | 150/150 | 98, 74, 50, 30, 22; 101 | 90 / 15 |
  | 2, 150, 3 | 150/150 | 150/150 | 95, 76, 52, 35, 22; 103 | 93 / 11 |
  | 3, 400, 2 | 400/400 | 400/400 | 264, 208, 149, 89, 59; 279 | 245 / 39 |

  H2 (`leastcheck5.py`, seed 7, 60 forks, bound 60): 170 lines identical
  to the brute force for each side, 5 past the bound. Seed 8, 25 forks of
  up to three stretches, bound 45: 45 closing and 44 both-sides lines
  identical, 32 and 33 past the bound, none different. A first try at
  seed 8 with 40 forks and bound 55 hit its 900 s limit and gave no
  result.
- Bounded evidence: the shapes are band intervals, the joiner is a
  straight column, the arms run one column per row, and the labels are
  boxes. The real arms' slope and the label sizes are the task's.

### Open items, revision 5

1. **Taller forks.** Step 4's floors may lower a gap to fit its label, or
   the last line by one lattice step, where today the apex moved right
   instead. The task shows the owner every corpus drawing that grows
   taller.
2. **`HeldLine`.** A conjunct's held line may extend past its anchors at
   either end (finding 10). The task checks that it lies within the line
   as drawn, from the common start to E, and fails loudly where it does
   not.
3. **Arms' angle** (F9, 53.13 degrees) and opening forks stay G3.

## Second adversarial review (revision 5)

An independent Claude reviewer, 2026-12-19; scripts in `.../g2e1/review2/`.
Checked by the coordinator where marked.

1. **A conjunct's pending relative clauses are not in the joiner's rows
   (blocker; confirmed in the code).** `ForkPlaced.conjunctLine` solves
   the line (`Line.lineAt`) and only then places its clauses
   (`ClauseLevel.conjunctLevel`, `HeldLine`). Today `edgesOf` sees the
   placed clause. DS05 ("The man who knows and the woman agreed"): the
   clause's line under conjunct 1 runs to about 121 px, against a joiner
   at 55.5. Open item 2's "fail loudly" would refuse DS05, and would refuse
   `n110_2588`, where the print lengthens "men" (478 to 695) to hold its
   clause (to 672) inside the joiner.
2. **The label floor makes forks 2 to 3 times as tall as the print
   (major).** Pinnule's labels are set at body size (`labelOf`; 1.305 em
   across for "and"). To lie inside arms of 3 across per 4 down, a
   two-conjunct fork needs about 8.15 T against C17's 2.35 T today; C11
   16.1 T; C19's subject 21.3 T. The print's 28 closing forks have a
   median depth of 4.05 T, 20 under 5 T, and its labels are smaller than
   its words.
3. **The joiner past E contradicts "arms from E" and "flush at both
   ends" (major; confirmed: F8's target is 0).** The joiner belongs on
   the corners, at E, with the rows against E less half its stroke and
   a hair.
4. **The correlative and its link are missing from the floor (major).**
   `apexBound` keeps them clear today (`boxesOf`).
5. **H6 is false where rays exist (major).** Lowering a gap and all below
   it can make a lower conjunct meet a ray from above
   (`Domain.ReserveBelow`). A floor set by the lower arm depends on the
   last line, which `ForkStack`'s single pass has not placed yet. The
   even-depth floor can trade parity with `droppedClear`'s search. An
   outer loop with its own bound is needed.
6. **The model's frame is a toy (minor).** Its label is 1 unit wide
   against a real 21, its arm runs 1 per row against 3, it shares
   `arm_x` and `label_rows` with the procedure, and it has no
   correlative, clause, ray or held line. H1 still holds with real
   proportions (`realistic.py`, 300 of 300), but the model could not have
   found findings 1 to 5.
7. **Wording (minor).** A both-sides fork has no closing joiner; step 5's
   "no x" means the conjuncts' x only (the apex and what hangs from the
   merged segment do depend on stacking); H2's run has nmax 2.

Tried and not broken: H1 with real proportions, H2 reproduced, the even
depth giving equal arms, the last conjunct's content against shared
modifiers and the next stretch, the first conjunct's unwalled content,
labels against content, `ForkHeights`' termination with the floors, the
compound appositive's parentheses.

## Decision, revision 5

Reject as drafted. The arms-from-the-corners design needs the owner's
answer on the labels' size (finding 2) before revision 6. Revision 6
also needs: the joiner on the corners (3), the correlative and its link in
the floor (4), the pending clauses' shapes in the rows (1), the stacking
floors as a stated loop with a bound and rays modeled (5), and a frame
model at real proportions written independently of the procedure (6).

## Owner's decision, 2026-12-19, on the labels

Option A: the fork's labels ("and", "or", the correlative) at the print's
size, measured on the crops, inside arms that start at the lines'
corners. Revision 6 builds on it.

### Correction, the same day: the print's labels are body size

The coordinator passed on review 2's "the print's labels are small"
without checking it. Measured since (`print-measurements/labels.py`,
`labels.json`; the frames drawn on `n56`, `n88`, `n92`, `n18` and checked
by eye), the 60 "and" labels have ink 2.19 T long at the median
(Pinnule's body-size "and" advances 2.04 T) and 0.77 T across (0.55 to
0.87 for the 10th to 90th percentile, slightly trimmed by the crop's
margin at the arms). They sit inside arms that start at the corners, in
forks 4 to 4.7 T deep. What makes revision 5's forks too tall is the
label's box: the font's ascender to descender, 1.3 em (about 1.9 T)
across, where the print fits the letters' ink. The owner confirmed option A
on that basis ("Yes"): labels at body size, their room measured by their
ink, arms from the corners.

## Revision 6

Model and oracle: `forkmodel6.py`, `forkruns6.py`, `leastcheck6.py` in
`.../g2e1/`, at the code's proportions: 16 units to the em, a band of 4,
arms of 3 across per 4 down, a lattice step of 4, "and" 23 long and 11
across (its ink, about T), the correlative's line 8.

### The procedure

A fork that closes (`Closing`) and the closing side of one that opens and
closes (`OpeningAndClosing`). A fork that only opens is unchanged (G3), and
so is the opening side's frame of a fork with both, labels included.

1. **Each conjunct measured with its clauses.** A conjunct's pending
   relative clauses are placed (`ClauseLevel.conjunctLevel`, `HeldLine`)
   with the conjunct at its own widths, *before* its line is solved, and
   their shapes, the held line's polygon included, become content of the
   stretch that holds their anchor. They move with that stretch by its
   one distance (review 2, finding 1).
2. **The rows.** Conjunct i's content keeps clear of the closing joiner
   (on a `Closing` fork) or of the closing corners (on one with both
   sides) in its line's band, in every band below its line unless it is
   the last, and in every band above its line unless it is the first.
   The rows are against the line's end (`Boundary n`): content at least
   half the joiner's stroke and 1/16 em inside the corners on a closing
   fork, and 1/16 em inside them on one with both sides. On a fork with
   both sides, the same bands also keep 1/16 em right of the opening
   joiner, which stands a hair and half its stroke before the lines'
   start (rows against `Boundary 0`), so nothing reaches left of the
   start and the opening joiner moves no line (review 1, finding 5).
3. **Each line solved alone** by G2d with those rows: T_i.
4. **One length.** E = max T_i. Every line runs from the common start to
   E. A shorter line's last stretch takes the extra length, and its
   content re-centers by its one distance. A last stretch that is a fork
   slot keeps its offset, and its extra becomes line after the fork.
5. **The frame from the corners.** On a closing fork the joiner stands on
   the corners, at E, from the first line to the last, and the inner
   lines end there (F8's target, 0). On both kinds, both outer lines'
   arms start at their corners at E and meet at the apex, halfway down
   the stack. `apexBound`'s push and `lineOf`'s `apex - armRun` go for
   the closing side.
6. **The labels' room from the stacking** (closing forks only; the
   labels of a fork with both sides stand on its opening side, as today).
   Each label is body size, and its box is its ink: from its baseline to
   the tallest of its letters (T for "and"), down to its deepest
   descender (`descenders.json`) where it has one (owner, 2026-12-19).
   Two floors, each local to the line being placed, join `ForkStack`'s
   ordering floor (`gapRooms`):
   - the first gap is at least 2 d + its label's length, where d is the
     least depth below the corner at which the upper arm clears the
     label's far edge by 1/16 em. With a correlative, the far edge is the
     correlative's box, past the link;
   - the last gap is at least 2 d + its label's length, for the lower arm.
   Every other label lies further from both corners, so these two suffice
   (argument below).
7. **The apex on the lattice.** The last line is placed an even number of
   lattice steps below the first: its candidates, in `ForkStack` and in
   `ReserveBelow`'s search for a depth that clears the rays above, step
   by two lattice steps. Both arms then have the same run, and the apex
   stands exactly halfway.
8. **No conjunct's x depends on the stacking.** The rows depend on each
   conjunct's index, and E and every width are fixed before stacking. The
   apex, the merged segment and what hangs from it do depend on it, as
   today. A fork measured in place (`ForkHeights`) solves again each round,
   and its bound adds the larger rooms, which are constants.

**Why the two floors suffice.** The upper arm's x grows with depth below
the first line, and the lower arm's with height above the last. A label
in gap g > 0 starts below line 1, which is already at least 2 d + length
below line 0, so it is deeper than d. A label in a gap before the last
ends above line m - 1, so it is more than d above the last line. Only the
first gap's label meets the upper arm's narrow end, and only the last
gap's the lower arm's.

**Why the clauses' placement stays valid.** Their shapes are content of
their stretch, so G2d's content rows keep them clear of every other
stretch's content in every band, whatever the widths. Re-centering moves
them with their stretch. The placement made at the conjunct's own widths
may not be the highest possible after the solve. It is valid, not
claimed least.

### Claims ledger, revision 6

| # | Claim | Backing |
|---|---|---|
| K1 | No content meets the joiner, an arm, a label, the correlative or its link, or another conjunct's content or line; every line is G2d-valid at its final length; the apex is on the lattice | Oracle: `violations` derives the frame from its corners (the arms by interpolation between corner and apex, the labels from the gaps) and tests shapes as rectangles. It shares no frame code with the procedure |
| K2 | Each line's solve with step 2's rows is the least line, with the brute force's widths | Oracle: `leastcheck6.py` |
| K3 | Each band of step 2 is needed, and so are step 6's floors | Oracle: five band-rule mutants, and "every gap only the label's length plus hairs", each caught by K1's semantics |
| K4 | The two floors suffice for every label | Argument above; K1 tests every label against both arms |
| K5 | A conjunct's clauses stay clear when their line is re-solved | Argument above (they are content). The task's test: DS05, and a conjunct whose clause reaches past E today (n110's shape) |
| K6 | Stacking ends, rays included | Argument: the floors are constants per gap, the last conjunct's candidates are finitely many even steps up to `boundOf`, and `ForkHeights`' bound adds the rooms. Not modeled: rays. The task's test: DS05 |
| K7 | Two conjuncts stand about 5.7 T deep, against the print's median of 4.05 and today's 2.35 (C17) | Oracle (smallest two-conjunct depth): 5.68 T. Most of the remainder is the arms' 53 degrees against the print's 47 (F9, G3) |

### Oracle, revision 6

- Grammar: revision 5's, with a correlative on 3 forks in 10. The
  procedure also runs on the same lines as a fork with both sides.
- **Changed after a run:** the first run flagged 2 of 60 forks where the
  first conjunct's words, above its line, touched the upper arm's corner.
  An arm runs down from its corner, so content wholly above the first
  line, or wholly below the last, cannot meet it. The semantics now skip
  that side. Results below are from after the change.
- Results:

  | Run (seed, forks, stretches) | K1 closing | K1 both sides | Mutants caught (no wall, line band only, above only, no below for the first, below only, plain rooms; both sides no wall) |
  |---|---|---|---|
  | 1, 60, 2 | 60/60 | not run | 51, 43, 32, 16, 11, 60 |
  | 2, 200, 2 | 200/200 | 200/200 | 161, 138, 89, 50, 47, 200; 127 |
  | 3, 150, 3 | 150/150 | 150/150 | 121, 104, 66, 40, 36, 150; 103 |

  K2 (seed 7, 60 forks, up to two stretches, bound 60): 165 closing and
  167 both-sides lines identical to the brute force, 10 and 8 past the
  bound, none different.
- Bounded evidence: rectangles for shapes, no rays, no clause placement,
  the labels all "and".

### Open items, revision 6

1. Forks taller than today's (K7). The task renders every corpus fork
   beside the print for the owner, with depths in T.
2. The arms' angle (F9) stays G3, and with it the rest of the gap to the
   print's depth.
3. A both-sides fork's opening side keeps today's labels and apex (G3).

## Third adversarial review (revision 6)

An independent Claude reviewer, 2026-12-19; scripts in `.../g2e1/review3/`.
Checked by the coordinator where marked.

1. **A correlative longer than its conjunction meets the arm (blocker;
   confirmed in the code).** `correlativeLabel` centers the correlative by
   its own advance, so a longer one stands higher than step 6's floor
   assumes. Clearance -0.47 for "Both / and" (C11), -6.2 to -12.2 for
   "Either / or", "Neither / nor", "Whether / or". The model gave every
   box the conjunction's length.
2. **The margin is weaker than the code's (major).** `apexBound` keeps a
   hair beyond the arm's stroke at right angles, 5/4 (hair + half the
   stroke) across, not 1/16 em across from a zero-width arm. The model's
   lattice of 4 sixteenths was 1000 times the code's and hid it.
3. **Where a label stands across is unstated (major; confirmed in the
   code).** `sideOf` and `correlativeLabel` put the baseline the font's
   whole descent (0.298 em) past the joiner. The model put the ink a hair
   from the joiner. Left as it is, that costs about 1 T more.
4. **The held line's polygon as content (minor to major).** It pushes the
   other stretches and costs half an em on a single stretch. The fork
   draws the line, so the polygon should be left out. The clause's rays,
   shelf and ports must move with its stretch too, not only its shapes.
5. **K7's account of the depth is wrong (minor).** Of the 1.6 T between
   5.68 and the print's 4.05: the angle about 0.64, the margins 0.71,
   lattice rounding 0.26, Pinnule's ink across T against the print's 0.81
   to 0.87 about 0.4.

Tried and not broken: K5 (a clause as content stays clear at any widths,
rays included), n110's clause hanging left of the start, K6's parity and
termination, K4 beyond the correlative (mixed sizes, three conjuncts, the
apex in the first or last gap), the start rows, the model's own
consistency at a fine lattice, step 5 against F8, labels against content.

## Decision, revision 6

Approve with fixes, as revision 7 below. Every finding is a correction
of the floor's arithmetic, the label's placement or the model, not of the
procedure's shape.

## Revision 7

Revision 6 with these changes. Model: `forkmodel7.py`, `forkruns7.py`.

- **Step 1.** A conjunct's clauses are placed before its line is solved,
  and the whole placed fragment (shapes, rays, shelf, ports) becomes
  content of the stretch that holds its anchor, moving by its one
  distance. The held line's polygon is not content: the fork draws the
  line.
- **Step 6, where a label stands.** Its baseline stands half the joiner's
  stroke, a hair and its ink's descent past the joiner (19 thousandths
  of an em for "and", through its "d", as Codex's task review found, F2;
  214 thousandths of an em for "(and)"), in place of the font's whole descent.
  The correlative stands the same way past its link.
- **Step 6, the floors.** For each box of the first gap (the conjunction,
  and the correlative with its link), and for the last gap's conjunction:
  the gap is at least 2 d + the box's own length, where d = 4/3 (far edge
  + 5/4 (hair + half the arm's stroke)): the depth below the corner at
  which the arm keeps a hair beyond its stroke from the box's far edge, at
  right angles, as `apexBound` measures. Each box is centered in its gap
  by its own length, as the code centers it.
- **K7 restated.** By the code's proportions, the smallest two-conjunct
  depths: "and" 5.68 T, "or" 4.79, "(and)" 7.28; with a correlative,
  "Both / and" 11.54, "Either / or" 12.07, "Whether / or" 13.49. The
  print's median for closing forks is 4.05 T. The remainder for "and" is
  the arms' angle (about 0.64 T, G3), the margins (0.71) and Pinnule's
  ink across against the print's (0.4).

### Oracle, revision 7

- The model now has each label's own length and ink (advances from
  `metrics.json`, descents from `descenders.json`), labels from "and",
  "or", "nor", "(and)", "x", "but", a correlative on 4 forks in 10 from
  "Both", "Either", "Neither", "Whether", "not only", a lattice step of 1,
  the joiner's and the arm's half strokes, and the semantics place the
  labels by the code's rule and test every label corner against each
  arm's stroke at right angles (`stroke_clear`), independently of the
  floor's formula.
- **Changed after a run:** the first run passed the joiner's half stroke
  (3/8) into the integer solver's row, which rounded it away. Two of 150
  forks then had content 1/8 unit inside the joiner. The row now uses it
  rounded up. Results below are from after the change.
- Results: seed 1, 150 forks of up to two stretches, and seed 2, 150 of up
  to three: 150/150 sound each, closing and both sides. Mutants caught on
  every fork: revision 6's floor (150 and 150), "plain rooms" (150 and
  150). The band-rule mutants: no wall 128 and 123, line band only 105
  and 102, above only 66 and 65, no below for the first 36 and 37, below
  only 38 and 34.

### Open item, revision 7: correlatives

The print's only correlative closing fork found is C11 in *Higher
Lessons* p. 39 (`review2/c11_print.png`). Its labels are small, "Both"
stands beside "and" on a dotted line, and its dashed joiner stands inside
the corners, the lines running on past it to the arms. No *Key* closing
fork among the 28 has a correlative. With body-size labels inside arms
from the corners, "Both / and" needs 11.5 T. An owner decision.

## Owner's decision, 2026-12-19, on correlatives

Option A: a closing fork with a correlative follows *Higher Lessons* p. 39
(C11): it keeps today's frame (the joiner inside the corners, the apex
pushed out by `apexBound`, the outer lines running on past the joiner to
their arms). Equal lengths, centered words and the joiner's rows apply to
it as to every closing fork; its lines' common end is then the joiner's
side of the frame as today, not the corners.

## Approval

The owner approved revision 7, with the decisions above, and the task
(`2026-12-19-g2e1-closing-forks-task.md`) on 2026-12-21 ("Yes to all").
