# G2d: placing a line's stretches, and its adversarial review

2026-12-18. The procedure G2d needs (owner, 2026-12-17: "centering between
dividers, with the line's words and modifiers placed after the dividers are,
by a new procedure that gets an adversarial review first"), reviewed before
its task is written. Model and oracle:
`~/Desktop/pinnule-state/geometry-design/g2d/`.

## What changes

Today (`Features.Layout.Line`) each slot is laid out from its own left end,
words and modifiers starting at its start. Then the next divider is fitted
half an em after everything before it, in every band, and the next slot
after the divider. The G2c trials centered the words within each slot's
own extent. Because modifiers' words hang down and to the right, the divider
then stood well right of the words, which sat 0.5 to 1.0 T left of the
middle between the dividers.

G2d instead chooses where each divider stands and then centers what lies
between. A line is a row of stretches: from the line's left end, or a
divider, to the next divider, or the line's right end. Stretch k has a width
W[k]. Its words stand centered on it (A5). Its modifiers hang centered
under it as a group, by their attachments (A11), as G2c does on a phrase's
object's line.

## The procedure

Per stretch, its least width alone, its *own width*, is the least W with all
of:

1. at least 0.5 T of line each side of its words (owner, 2026-12-17);
2. its first attachment at least 0.7 T after its start and its last at
   least 0.64 T before its end (A11), with the group centered;
3. its content clear of its own left divider, if it has one, and its right
   divider, if it has one: 1/16 em between the divider and the nearest word
   or stroke, in the bands the divider occupies (owner: "a divider stands
   1/16 em clear of the last modifier's word");
4. its own modifiers' slants clear of its own words' descenders. Centering
   moves both by the same amount, so the group moves right of center by the
   least distance that clears, and the stretch grows by twice that so the
   words stay centered (G2c ruling 4).

Then, left to right, each stretch k starts at its own width, and while
anything is violated:

- if its right divider fails to clear earlier content, W[k] grows;
- else, if its content meets content of a stretch two or more before it,
  W[k-1] grows: its left divider moves right, taking all of stretch k with
  it at full rate;
- else (its content meets the stretch just before it), W[k] grows.

Content is every shape a stretch draws: its words with their descenders,
its modifiers' slants and words, and whatever hangs from them (phrases,
joined modifiers, clauses' connectors). It is compared band by band as
today's fit compares it (Kennedy's contours): later content stays right of
earlier content in every band, by the margin.

Widths grow by search, not one unit at a time. Each constraint's gap is
nondecreasing in the width that grows, so the least clearing width can be
found by doubling, then bisection, or in closed form.

## 1. Claims ledger

| # | Claim | Backing |
|---|---|---|
| C1 | Every placement the procedure returns meets every constraint above | Oracle: 0 violations in 1,190 sampled lines and all 4,096 lines of the exhaustive grammar |
| C2 | It always returns a placement: a line is never refused | Argument: every gap grows without bound as the chosen width grows, and no growth shrinks another gap (the next row). Oracle: never failed where a placement exists; no line in either grammar lacked one |
| C3 | No growth undoes a constraint already met | Argument: growing W[k] moves stretch k's content right by half and everything after by the whole; growing W[k-1] moves stretch k-1's content by half and stretch k by the whole. Every gap is later-minus-earlier, so none shrinks. Not checked directly by the oracle, which checks only the end state |
| C4 | The line is as short as any placement that meets the constraints, within 1 unit | Oracle: excess 0 in 1,170 sampled lines, 1 unit in 20, never more; 0 in all 4,096 exhaustive lines. Bounded evidence only. The 1 unit comes from rounding a half when centering |
| C5 | It terminates, with work bounded by the number of conflicts times a bisection's steps | Argument, from C2 and C3: each search ends at a finite width. Not yet timed on real lines |
| C6 | Words are centered between their dividers within half a unit, unless rule 4 moved the group | By construction; to be tested in the task |
| C7 | The modifiers are centered within half a unit, unless rule 4 moved them | By construction; to be tested in the task |

## 2. Restrictions table

| Restriction | Why believed harmless | Challenge example |
|---|---|---|
| Content is compared by band extents, not by its exact shapes | Today's fit does the same; the print's spacing is looser than the bands | A slant passing under a word's descender gap. The bands make room it did not need, so the line is longer than the print's; never a clash |
| Later content must lie right of earlier content in every band | Today's fit assumes the same | A subject's phrase whose object's line runs on under the verb, and a verb's modifier hanging above that line, would interleave. Today this is placed by the same contour order, so G2d keeps it |
| A conflict with a stretch two or more before is answered by the left divider, not by the stretch's own width | Moving the divider moves the whole stretch at full rate, and growing the stretch moves its centered content at half rate | Distinguishing example E1 |
| A conflict with the stretch just before grows the current stretch | Both choices move the gap at the same rate; growing the earlier stretch wastes width when the current one grows later anyway | Distinguishing example E2 |
| Centering rounds a half down | One unit is 1/16000 em in EB Garamond, 1/1600 in the test metric | E3: the line comes out 1 unit longer than the least |
| The group is centered by its attachments, so its two insets cannot both be at their least | The print centers (A11) | With 0.7 T before and 0.64 T after, a centered group needs 0.7 T on both sides; the 0.64 never binds |
| A fork's conjunct line is laid out by the same procedure (`ForkPlaced` uses `lineAt`), its ends at the arms | "Every other line" (owner, 2026-12-17) | Open: does the owner want a conjunct's words centered between an arm and a divider? No original has been measured for it |
| A relative clause's connector lands on a word that now moves when its stretch grows | The connector's landing is computed after the line | Open: today's connector tests pin landings relative to the word, but the clause below may now move, and lowering may change |

## 3. Soundness pass (trying to make it accept a bad placement)

Each of these inputs passed, so none produced a bad placement:

- A subject modifier whose deep band reaches past the verb stretch, under
  the object: E1. The object's content clears it.
- Neighbor conflicts in the deepest band: E2.
- A modifier group wider than the words (a = 4, w = 1): the stretch is set
  by the insets, the words are centered in more line.
- Empty bands between filled ones (None in band 1, filled in band 2), so a
  conflict appears only deep down.
- Inset sizes swapped (first 2, last 3), so the larger inset is at the
  end: 150 lines, 0 violations, excess at most 1.

## 4. Completeness pass (valid placements built by hand)

- E1, built by hand with the verb stretch long (W = 9, 20, 8; total 37): the
  procedure finds 9, 21, 7 (37), and greedy growth of the last stretch
  finds 9, 7, 34 (50).
- The oracle's least placements, as reference, for all 4,096 exhaustive
  lines: the procedure matched each one's length.

## 5. Distinguishing examples

The model's units: P = 2, I1 = 3, I2 = 2, C = 1, D = 1; bands numbered down
from the line.

- **E1 (C4 against "grow the stretch that conflicts").** Three stretches,
  words 3 wide, one attachment each. The subject's content occupies (2, 30)
  in band 2, the verb's nothing there, and the object's (2, 5). Growing the
  object's stretch: 9, 7, 34, total 50, the object's words left in a long
  line. The procedure: 9, 21, 7, total 37, the least.
- **E2 (C4 against "always move the left divider").** Words 3, 2, 3;
  attachments span 0, 4, 3; band 2 holds (3, 10) in both the first and
  second stretches. Moving the left divider for every conflict: 9, 13, 9.
  The procedure: 7, 13, 9, the least.
- **E3 (the 1-unit bound in C4).** Words 6, 4, 6; spans 0, 2, 4. The
  procedure gives 10, 12, 10 (32) where 11, 10, 10 (31) exists: the half
  rounded down.
- **E4 (own width against the simple lower bound).** Span 4, I1 = 3,
  I2 = 2: words + padding and span + insets give 9, but centered at 9 the
  first attachment stands 2 from the start. The own width is 10.
- **E5 (rule 4).** A word's descender over its own first modifier's slant.
  Growing the stretch moves both alike, so no width clears it; only moving
  the group off center does. Not in the model (open item 1).

## 6. Oracle

The model (`model.py`) holds only the semantics: centered placement given
widths, and the constraints. The procedure is in `twopass.py`; the two
rejected variants are `model.greedy` and `push.py`.

- Grammar: n stretches; per stretch, words 1 to 6 wide, attachments
  spanning 0 to 4, three bands each holding nothing (1 in 4) or an
  interval starting at -2 to 3, 0 to 7 long; dividers occupy bands 0 and 1.
  Padding 2, insets 3 and 2, margin 1.
- Sampled runs, each against every width vector up to the bound: n = 2, 600
  lines, bound 40; n = 3, 200 lines (two seeds), bound 34; n = 4, 40 lines,
  bound 26; n = 3 with insets swapped, 150 lines.
- Exhaustive run: n = 2, two bands; words in {1, 3}, spans in {0, 2}, each
  band one of {none, (0, 0), (-2, 3), (2, 8)}: 4,096 lines, bound 30.
- Results: no violations, no failures; excess over the least length 0 on all
  exhaustive lines, at most 1 on sampled ones.
- Changes after a run: the first `twopass` run failed on 232 of 600 lines
  because its own-width helper ignored padding and insets, a bug in the
  helper, not the grammar. After the fix it never failed. The first greedy
  run looped because it checked a divider only once the stretch after it
  was placed; fixed before any result was kept. The rule "always move the
  left divider" (`push.py`) gave excess 2 (E2), and was replaced by the
  rule above, which was then rerun on the same seeds.
- Bounded evidence: small widths, at most four stretches and three bands,
  intervals for shapes. It is not a proof, and it has not met real
  polygons, descenders or forks.

## 7. Open items

1. Rule 4 (a word's descenders over its own modifiers) is argued, not in the
   model. It changes a stretch's own width only, so C3 should hold; check
   it in the model before the task.
2. Fork conjunct lines: center between an arm and a divider or not
   (restrictions table). An owner decision.
3. Connectors to relative clauses land on words that move: the task must
   pin every landing and say what may move.
4. C5's cost on real lines is not measured. The timing references in the
   tests stay as they are.
5. The adversarial reviewer's findings (section 8).

## 8. Adversarial review

An independent Claude reviewer, 2026-12-18, given this document, the model
and the code, asked to find a false statement. Each finding checked by the
coordinator:

1. **C4 is false (major, confirmed by running).** The far rule moves a left
   divider without looking ahead, and the stretch after moves with it, so a
   later neighbor conflict gains nothing. Four stretches, words 1 wide, no
   attachment span; band 2 holds (0, L) in the first stretch and (0, 0) in
   the third; band 3 holds (0, L) in the third and (0, 0) in the fourth. The
   procedure gives 6, 10, 6, 26 (48) at L = 15, 63 at L = 20, 93 at L = 30;
   placements with no violation exist at 43, 53 and 73. The excess grows
   with L. The oracle missed it: its shapes are at most 7 long. In Pinnule
   terms: subject | verb | object | objective complement, the subject and
   the object each with a deep phrase. No local rule found so far is least;
   a solve over the whole line is.
2. **The worked examples lack inputs (minor).** E1 reproduces as stated
   (9, 21, 7 against 9, 7, 34). E2 and E3 omit some intervals; they must be
   stated in full.
3. **Rounding (major for the task).** The model floors the words' and the
   group's centering separately, so their distance swings by a unit as the
   stretch grows, and rule 4 (descenders against the stretch's own slants)
   is then not monotone. G2c moves both by one distance. The procedure must
   do the same.
4. **A fork as a slot is not covered (major, missing case).** A compound
   subject or predicate has apexes and arms, not words on the stretch: what
   is centered, what is padded, and whether the line between a divider and
   an apex may grow.
5. **The margin between stretches' content is unstated.** Today it is half
   an em in every band (`slotGap`). The owner's ruling sets only the
   divider's clearance (1/16 em). The model used one margin for both.
6. **Blind spots in the oracle (minor).** Nothing above the line (words,
   relative adverbs' raised slants, parentheses), dividers all alike (the
   complement's leans back), no content tied to the words, none far left.
   No failure found from these; untested.
7. **The model's branches differ from the prose (minor).** One branch in
   `twopass.py` cannot fire; the prose's first branch was never reached by
   the oracle.

Tried and not broken: C1, C3 and the monotonicity of every gap in every
width; termination (C2, C5); the leaning complement divider; bisection
giving the same result as single steps.

## Decision

Reject as drafted. Every constraint's gap is a sum of widths with
coefficients 0, 1/2 or 1, never negative, so the least line is a small
covering problem: minimize the total width subject to lower bounds on such
sums. Lines have at most a handful of stretches. The revision: solve it
exactly per line (the least total, ties to the least widths from the left),
with words and group centered by one distance, the content margin and the
fork slot settled by the owner, and the oracle extended (long shapes, five
stretches, content above the line, leaning dividers). Then a second
adversarial review.

## Owner's decisions, 2026-12-18

1. Placement: the exact shortest line. Each line is solved for the least
   total length that meets every clearance, written in-house and checked
   against a brute-force oracle, then a second adversarial review before the
   task.
2. Margin: the content of neighboring stretches keeps 1/16 em apart, as the
   divider does, in place of today's half em.
3. A fork as a slot keeps its shape relative to its apex, as G2c ruling 7:
   at least 0.5 T of line between a divider and an apex, the divider 1/16 em
   clear of the fork, nothing centered there.
4. A fork's conjunct lines center their stretches too, an arm counting as a
   stretch's end.

Coordinator, from finding 3: a stretch's words and modifiers are centered by
one distance, as G2c does, so their arrangement never changes as it grows.

## Revision 2: the exact shortest line

Model, solver and oracle: `exact.py` and `runs3.py` in
`~/Desktop/pinnule-state/geometry-design/g2d/`.

### The procedure

1. Each stretch's content is its words and modifiers in their own
   arrangement (G2c's one distance). Its centering span s is what is
   centered, and its own width L is the least at which, centered, the words
   have 0.5 T of line each side and the attachments their insets, with rule
   4's offset included. A fork as a slot is not centered: it stands at the
   least offset from the stretch's start that is at least 0.5 T and clears
   its own left divider.
2. For a line of n stretches with widths W, every clearance is a lower
   bound on a sum of terms, each nondecreasing in one width: an earlier
   block's right side moves with ceil((W_j + s_j) / 2), every width between
   counts whole, and a later block's left side moves with
   floor((W_k - s_k) / 2). Per pair of stretches (or divider and stretch)
   only the band with the greatest bound matters, so a line has at most
   n + 3n(n - 1)/2 rows.
3. For each of the 2^n parities of the widths, W_k = s_k + p_k + 2 t_k makes
   every floor and ceil exact, and the rows are linear in t with
   coefficients 0, 1 and 2. The least total under each parity is found by
   branch and bound (Land and Doig, 1960) on the rational relaxation, which
   is solved exactly by enumerating the vertices of its polytope. The answer
   is the least total over the parities, ties to the lexicographically
   least widths.
4. Margin 1/16 em throughout: content against content and content against a
   divider (owner, 2026-12-18).

### Claims ledger, revision 2

| # | Claim | Backing |
|---|---|---|
| R1 | The widths returned meet every clearance | Oracle (below): no violation in any run |
| R2 | They are the least total, and among those the lexicographically least | Oracle: identical to the brute-force answer on every line it could finish |
| R3 | A line always has an answer, unless a fork cannot clear its own left divider, which rule 1 prevents | Argument: every row's left side grows without bound in t, so the region is nonempty. Oracle: no line without an answer |
| R4 | The search terminates | Argument: the relaxation is bounded below in each coordinate by the own widths and the objective's weights are positive, so its least lies at a vertex; branch and bound on integers bounded below and by the incumbent ends |
| R5 | Words and modifiers move together | By construction (one distance); the task's tests |
| R6 | The solve is cheap enough per line | Argument only: 2^n parities, each a few nodes of at most C(rows, n) vertices. Measured in Python only. The task must time it against the existing references |

### Oracle, revision 2

- Semantics in `violations2`, shared with nothing in the solver: centered
  placement by one distance, every clearance per band, leaning dividers,
  content above the line (two bands) and below (up to five), fork slots.
- The brute force (`brute2`) tries totals upward and widths in
  lexicographic order, so its first hit is the least total, ties
  lexicographically least.
- Generator: per stretch a centering span 0 to 4, an own width 2 to 5 more,
  six bands each empty, short (0 to 3) or long (10 to 22), the middle
  stretches mostly empty in deep bands (so that far pairs bind), dividers in
  the three bands around the line, leaning in 3 of 10, forks in 1 of 4.
- The first generator (shorter shapes, full middle stretches) could not tell
  a mutant solver that ignores far pairs from the real one (40 lines, all
  passed). It was changed to the one above, and the mutant is now caught.
- Results so far: three stretches, 150 lines (no forks) and 100 lines (forks
  in 1 of 4): the solver's widths identical to the brute force's on every
  line, ties included. The mutant that drops far pairs gave a violating
  placement on 8 and 3 of them. Four stretches: 6 lines finished, all
  identical; the mutant failed on 1. The reviewer's case: 43, 53 and 73,
  the least.
- A first run of four and five stretches was stopped by the machine's memory
  pressure, not by a failure. Rerun, four stretches, 30 lines (seed 14,
  bound 100, 12 minutes, 11 MB): 28 identical, 2 past the oracle's bound.
  The far-pair mutant passed all 28: in this sample no far pair binds that
  a nearer one does not already cover, so the four-stretch evidence is
  weaker than the three-stretch evidence. Five stretches: not run.

## Second adversarial review (revision 2)

An independent Claude reviewer, 2026-12-18; scripts in
`~/Desktop/pinnule-state/geometry-design/g2d/review2/`. Checked by the
coordinator where marked.

1. **A fork's offset must be free, not fixed (major; confirmed by the
   coordinator).** The owner's words are "at least 0.5 T". Pinned at its
   least, a fork after a stretch whose deep phrase runs under it can only be
   cleared by growing that stretch, at half rate: widths 37, 7 (44) where
   7, 22 with the fork 17 in (29) has no violation. Fix: the extra offset is
   a variable, and a fork's width is tied to its offset by a row.
2. **The solve's cost does not stay small (major).** Four stretches: 22
   rows, up to 56 relaxations and 500,000 square systems per line, up to 22 s
   in Python; five stretches did not finish in 280 s. Nothing in the code
   limits a line's stretches. Vertex enumeration grows as C(rows, n). An
   exact simplex (Bland's rule) or an enforced limit on stretches is needed.
3. **Decision 4 has no shape (major, missing).** A closing fork's shorter
   conjunct lines are carried on to the joiner after they are laid out
   (`ForkFrame`), which under decision 4 would re-center them and couple the
   conjuncts' solves; content of an upper conjunct is not checked against
   the closing arm.
4. **Widths change after the solve (major, missing).** A relative clause's
   port run lengthens a line after it is placed (`PortRun`, `PortFloor`,
   `ClauseLevel`), and `CenteredPort` measures a centered line again at a
   required width. Whether that length is centered, and how the loop ends, is
   not said. Also: `LineDescenders` lets a descender lie either side of a
   slant; the band rows allow one side only (conservative).
5. **Evidence (minor; remedy shown).** An independent derivation of the rows
   from the semantics matched the solver's rows on 3,600 lines of three to
   six stretches, and caught the far-pair mutant on 2,727. That settles the
   rows at any n; the brute force then need only check the integer solve.

Not broken: the parity substitution, the rows' signs and per-band maximum
(36,000 probes), branch and bound with its tie-break, the vertex search, R3,
R4 once a first answer exists, the row count.

## What the print does where a line is lengthened (coordinator, 2026-12-18)

Measured on the crops in `print-measurements/audit/` (pixels of the crop):

- *Key* p. 75 s. 6 (`which-original.png`): "colonies" 80 to 235 on 38 to
  278 (middle 157, stretch 158); "were welded" 310 to 565 on 278 to 588
  (437, 433); "framed" 600 to 765 on 580 to 785; "which" 820 to 950 on 785
  to 990. "measures", whose line runs on to the dashed connector of "which":
  570 to 725 on 550 to 750 (648, 650), centered on the whole line, the run
  included.
- Compound predicate (`compound-predicate-original.png`): both conjunct
  lines end together at the right; "eye" is centered on its stretch from the
  divider to that common end.

So a lengthened line re-centers its words on the whole length. For revision
3: a port's run is part of its stretch's own width (a row: the stretch's
right end at least the run past the port, which is monotone in the width),
and a closing fork's conjunct lines are solved together to a common end,
the last stretch of each taking the extra length.

## Revision 3

`exact3.py`, `runs4.py`, `runs5.py` in the same folder.

- A fork's offset is free: d = a + u, u >= 0; its width W = a + u + v, v at
  least its own extent and stub on the right. Rows stay sums with
  nonnegative coefficients in (t, u, v).
- A port's upward ray and the run past it are the line's end piece: shapes
  per band at the line's end, which every stretch's content clears. The
  stretch's words center on the whole line, run included, as the print does.
- A closing fork's conjunct lines: the least common end E at which every
  line fits, then each line the lexicographically least widths of total
  E - its left end, so the last stretch takes the extra length.
- The relaxation is solved by an exact simplex on its dual (whose origin is
  feasible because the objective's weights are nonnegative), with Bland's
  rule. Branch and bound for the least total; then, total fixed, each width
  least in turn, then each fork's offset.
- Oracle: `brute_at` enumerates widths and offsets at a given total. Because
  every gap grows with every width, nothing fits below a total T if nothing
  fits at T - 1, so the check is: nothing at T - 1, and the lexicographically
  first fit at T equals the solver's.

Results: both reviewers' cases at the least (43, 53, 73; the fork case 30,
which the brute force confirms). Three stretches with forks, ports and
leaning dividers: 19 of 20 lines (one past the bound) and then 30 of 30
identical to the brute force. Solver time in Python: four stretches under
0.03 s, five 0.21 s, six 0.73 s, eight 2.9 s at the slowest, most of it the
2^n parities. A far-row mutant was caught on 1 of 30 lines; row exactness
rests on an independent derivation of the rows, still to be redone for
revision 3. Not yet tested: conjunct lines to a common end against a brute
force.

## Third adversarial review (revision 3)

Scripts in `.../g2d/review3/`. Confirmed by the coordinator where marked.

1. **A solve at a fixed total does not finish on real lines (blocker;
   confirmed).** With no fork every width is s + p + 2t, so half the
   parities cannot reach an odd total, and branch and bound walks the whole
   lattice to prove it. Line A (three stretches, a 20-long phrase under the
   first): 0.4 s at total 28, 2.5 s at 32, unfinished at 60.
2. **The extra length does not go to the last stretch (major; confirmed).**
   The lexicographically least widths at a larger total shrink the middle
   stretch: line A at 24, 28, 32 gives 18, 14, 10 for it. The print gives
   the extra to the last stretch.
3. **The common end ignores content past a line's end (major).** A phrase
   reaching past its line's end is not kept from the joiner or the closing
   arm; the real ends also differ by line (outer lines end at the arm).
4. **A port on a phrase's horizontal (major).** Its ray must clear shapes
   of other solves, so `CenteredPort`'s and `PortFloor`'s re-measuring
   loops stay, each re-measuring a new solve; revision 3 neither restates
   nor bounds that loop.
5. **Minor.** No row keeps the end piece clear of a divider; the model's
   run past the port has no counterpart in `runOnTo`.
6. **Cost.** The 2^n parities can be avoided: d_k an integer variable with
   2 d_k <= W_k - s_k <= 2 d_k + 1, one branch and bound.

Not broken: `covering_lp` against an independent vertex enumeration on
4,500 LPs; `integer_least` against a box search on 3,445 programs; the rows
against `violations3` at 180,000 points on 3,000 lines of three to six
stretches; feasibility at an exact total grows with the total; fixed-total
answers exact when they finish (77 of 77).

### Where this leaves G2d

The solve of one line is exact and checked. What remains is how lines meet:
a closing fork's common end, and ports whose rays cross into other lines.
Revision 4 would: give the extra length to the last stretch only (the
earlier widths stay at the line's own least, so no fixed-total solve is
needed), put the joiner or closing arm into each conjunct line as its end
piece, restate the port loops as raised own widths with a termination
argument, and drop the parities.

## Owner's decision, 2026-12-18: split G2d

G2d: the exact solve for each line (revision 3's single-line solve, with
the parities dropped), and today's lengthening of lines afterward kept as
it is: a line run on to a closing fork's joiner or to a port does not
re-center. G2e: closing forks' common ends and ports with re-centering,
after revision 4 and its own adversarial review.
