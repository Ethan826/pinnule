# Geometry from the print: design

Approved by the owner, 2026-12-16. G0 has landed (`3eb6b2a`), G1 (`3a727fd`), G2a (`52328b1`), G2b (`98dce6c`), G2c (`ceef53e`) G4a, the figure for an adverb of the whole phrase (`37f4ee5`), G2d (`5695d71`) and G2e1, closing forks (`3dfd41d`); G2e2, ports, was closed as not needed on 2026-12-21; G3's procedure is approved (`2026-12-25-g3-forks-procedure.md`), G3 has landed in three parts, G3a (`aaed12d`), G3b for forks that only close (`ead8744`) and G3c for forks that open (`f24d95b`), and it moves the height at which arms turn steep, below, to 7.4 measured line to line. G4 is split further: G4c, a last modifier close beside the subject divider (`5f587f1`), G4b, joined modifiers (`d2d62cb`), G4d, an earlier phrase passing under a later one (`0857dcc`), and G4e, prepositions midway along their slants (`09f4b94`), have landed. G5 is next.

## Intent

Pinnule's drawings should look like Reed and Kellogg's. The owner chose
the 1889 *Key* as the model and asked for all nine differences (A1 to A9)
in `docs/research/2026-12-16-print-proportions.md` to be fixed.

Goals: the printed angles, heights, dashes, joining points and
arrangements, with exact arithmetic kept. Non-goals: the printed typeface,
the print's generous spacing, and pedestals and stepped lines, which are
measured when their tasks come.

Choices the owner made earlier stand: words close to the line, the
configured font, the newer objective complement. One of them, "(and)", is
raised again below because it no longer fits.

## What it will look like

Sheets with the original beside each proposal are on the owner's machine in
`~/Desktop/pinnule-state/geometry-design/`: `proposal-1.png`,
`proposal-2.png`, `proposal-3.png` and `choices.png`. Their proportions are
the measured ones and their positions are read off the scans. They are
drawn by hand-written code to show the look; Pinnule did not lay them out.

| Part | Rule | Print |
|---|---|---|
| Modifier slants and connectors | 59.49° | 60.0°, n = 2887 |
| Fork arms, fork up to 7.4 tall letters high | 46.4° | 41° to 53° on 74 of 85 forks, with 11 outside the range |
| Fork arms, taller forks | 59.49° | 59° to 64° on 16 of 20 forks, with 4 outside the range |
| Object tick | 0.77 tall letters | the same |
| Subject divider | 0.65 up, 0.65 down | the same |
| Complement tick | 48.9°, 0.84 high | 50°, 0.84 |
| Dashes | 0.58 on, 0.27 off | the same |
| Preposition's slant past its object's line | 0.65 | the same |
| Connector to an object relative | lands 1.03 after the tick, before the word | the same |
| Connector past the tick's top | at least 0.36 clear | 0.45, tenth percentile 0.36 |
| Words | centered on their stretch of line | centered |
| Fork's dashed line | corner to corner, conjunction in the triangle, reading upward where the fork opens and downward where it closes | the same |
| A modifier's word on its slant | starts 1.0 along the slant; the slant ends 0.46 past the word, so the word sets its length | start 1.0 (0.81 to 1.45), tail 0.46 (up to 0.81), n about 1440 |
| A modifier's word beside the subject divider | the slant stands close enough (0.95 before the divider in EB Garamond) that the divider's lower end points into the body of the first letter, between its base and its x-height, and the word starts just past that end | *Key* p. 44 s. 3 (84 percent of the way up the body), p. 45 s. 10 (7), p. 46 s. 6 (70); the word starts 0.2 to 0.75 past the end |
| Joined modifiers | dashed line 1.5 below the main line; each word starts about 1.0 past it (2.5 to 3.0 along the slant), except the last, which stands right of the line's end and starts as an ordinary modifier does, or lower where a divider is in the way (0.7, 1.25, 1.3 and 1.85) | *Key* p. 44 s. 3, p. 45 s. 10 and 13, p. 46 s. 6 |
| Adverb of a whole phrase | two lines that meet under the corner, one from the preposition's slant above it and one from the object's line, then the adverb's slant from where they meet (owner, 2026-12-16) | *Key* p. 43 s. 8 |
| A blocked connector | down, across, down | *Key* p. 94 s. 6, p. 97 |

Lengths are in tall letters (the height of "d"; 0.704 em in EB Garamond).
A fork's angle changes above 7.4 tall letters, measured from the center
of its first line to the center of its last. The two angles overlap in
the print. The steep forks measured go as low as 6.32 tall letters, and
the gentle forks as high as 7.77.

**One extension.** No original shows a relative clause under an item that
is not the last of a fork that opens ("They rang bells that we saw and
drums"). `proposal-3.png` combines two things the print does: a clause
between spread lines (p. 101) and a bent connector (p. 94).

## Keeping the arithmetic exact

Pinnule needs slants whose length is a whole number, because text boxes
and stroke edges are measured along and across them. Whole-number right
triangles give such directions at any angle wanted; the present (3, 4) is
the smallest. The ones nearest the print:

| Direction | Length | Angle | Use |
|---|---|---|---|
| (33, 56) | 65 | 59.49° | slants, connectors, tall forks |
| (20, 21) | 29 | 46.40° | ordinary forks |
| (48, 55) | 73 | 48.89° | complement tick |

Half a degree from 60 is inside the print's own spread (half its slants lie
between 59.1° and 60.8°). Nearer directions exist, such as (120, 209) with
length 241, at 60.14°, but their larger numbers make every step coarser for
a difference nobody can see.

**A finer unit.** Slant ends must fall on whole units, so a slant's drop
moves in steps of 56. At today's unit (1600 to the em) that is 3.5 percent
of an em, enough to push things visibly apart. With the unit made ten
times finer (16000 to the em) the step is 0.35 percent, close to today's
0.25. Coordinates are then written with three decimals.

**Alternatives.** Keep the unit and accept coarse steps: simplest, looser
drawings. Use a slope such as (4, 7) whose length is irrational: smaller
steps, but every text box and stroke edge would need rounding and the
layout laws would hold only approximately. Compute in an exact field with
the square root of 3: the true 60 degrees, at the cost of replacing the
integer core. The first two of these give up something the finer unit does
not, and the third costs far more.

## Provenance

| Component | Source | Fidelity |
|---|---|---|
| Every visible rule above | The measurements and pages cited | Faithful, to the half degree |
| Directions of whole-number length | Pythagorean triples (textbook); Canny, Donald and Ressler, "A rational rotation method for robust geometric algorithms", SoCG 1992, for the idea of choosing small rational rotations near a wanted angle | Adapted: a fixed short list, no search. The paper's record was checked; its text is unread (no copy could be fetched on 2026-12-16 or 17; Cornell's report 91-1247 can be had by hand) and nothing here rests on it |
| Clause in an opening fork | *Key* p. 101 s. 14 with p. 94 s. 6 | Extension, for the owner to approve |
| When a connector bends, and where | The print shows the shape in two places and no rule | Adapted: straight when it fits, otherwise the bend with the shortest level part. Adversarial review before G5 |
| Finding the room a conjunction needs in the triangle | None: the print fits it by eye | Adapted: exact clearance tests as elsewhere. Adversarial review before G3 |

## What changes in the code

A survey on 2026-12-16 found the slope defined once
(`src/Domain/Primitive.purs`, `threeFour`) and its length, its "tenths" and
"fortieths" and two sets of axes repeated in about 20 places. Fork arms,
connectors, the complement tick and modifier slants all share it. Two
places would draw a wrong shape without any error if given another
direction (`StrokePolygon.threeFourLength`, `ForkDraw.polygonFor`). Two
test oracles hold (3, 4) as well. 136 of 165 tracked drawings contain the
old angle.

So a direction becomes a type that holds its run, fall and length, can only
be one of the listed ones, and is passed to whatever needs it.

## Tasks

| Task | Result | Drawings |
|---|---|---|
| G0 | A fidelity check: numbers pooled from the scans of the whole *Key*, compared with Pinnule's drawings of sentences the *Key* prints. It must fail on today's drawings | none change |
| G1 | The slope's type and table, no repeated constants, still drawing (3, 4) | none change, byte for byte: the proof that the refactoring is safe |
| G2a | The finer unit, measured by itself: a tenth of today's, three decimals written | all, by a hair |
| G2b | The marks: 59.49° slants, dividers, ticks, dashes, the 3/32 em gap, and where a word starts and ends on its slant (A10) | all change |
| G2c | A preposition's tail past its object's line (A6), and the object's words and modifiers centered on that line (A5, A11) | those with a phrase change |
| G2d | At least 0.5 tall letters of line beside each word, the divider 1/16 em clear of the last modifier's word, and every other line's words and modifiers centered between its dividers (A5, A11); the fidelity check gains A11 | all change |
| G3 | Forks | forks change |
| G4a | The figure for an adverb of a whole phrase | those change |
| G4c | A subject's last modifier close beside the divider (F14); a group off center moves to the nearer side | those change |
| G4b | Joined modifiers | those change |
| G4d | An earlier phrase passing under a later one | those change |
| G5 | Relative clauses: where connectors join, bent connectors, spread fork lines; the run of a line to its port without re-centering is removed, or refused by name (G2e2's closure) | those change |

G1 to G5 will meet gates that pin today's drawings: the Phase 2 byte
comparisons (`test/Test/Corpus.purs`, `CorpusPlain.purs`), D09's hash and
its line-end landing (`CorpusHashes.purs`, `RelativeRows.purs`), the gallery
comparison and the SVG baseline. Each task file says which it changes. G5
adds a sentence with a blocked connector to the fidelity check (A9).

Each task that changes drawings ends with a sheet of originals beside
Pinnule's output for the owner. P3-T02d's session is closed without
landing; its spread lines and their tests go into G5, its lengthened line
does not. P3-T02e (dashed connectors) is absorbed by G2.

Published drawings stay as they are until G5, or are replaced task by task;
the owner decides at G2.

## Decisions

Owner, 2026-12-16:

- The extension for a clause in an opening fork is allowed.
- An understood conjunction is drawn "x", as printed. Other understood
  words keep their parentheses.
- Words sit on the line like writing on notebook paper, their descenders
  crossing it, with Pinnule's present line weights (1.5 and 0.75 at 16
  units to the em) and the gap between letters and line raised from 1/16
  to 3/32 of an em. The owner chose this by eye over floated words and
  over both books' heavier lines, after seeing each beside the originals
  (`gaps.png`, `float-2.png`). It is a recorded departure from the print:
  there, the tails on the pages compared stop at the line or just short
  of it, and main lines are heavier.

Owner, 2026-12-17, on a sheet of originals, today's drawings and proposals
(`g2-sheet.png`: *Key* p. 42 s. 8, p. 43 s. 5, p. 51 s. 7, p. 57 s. 14):

- The proposed look for G2 is approved.
- A11 is added to G2: a stretch's modifiers hang centered under it as a
  group, the first at least 0.7 and the last at least 0.64 tall letters from
  its ends, and the fidelity check tests it.
- Published drawings change with each task, not all at once after G5.
- Codex implements and corrects G2, and Claude reviews, the gate included.

Owner, 2026-12-17, on `g2b-sheet.png` (*Key* p. 43 s. 5 and 9, p. 51 s. 7,
p. 57 s. 14, beside trial builds):

- A preposition's word starts 1.7 tall letters along its slant, and its
  object's line lies 1.3 past the word: the print's lower quartile.
  G4e (owner, 2026-12-31) supersedes this on longer slants: 1.7 and 1.3
  stay the least, and where the slant is longer the word moves down by the
  lesser of half the steps past the least, rounded down, and the steps past
  the one at which it clears whatever is drawn; so it keeps at least the
  clearance it has at that step. It never moves up: where the object's line
  is no further down than that step, the word stays where it was. This moves
  it toward the print's medians of 2.06 and 1.70. A preposition with an adverb of its own keeps its word at the least.
- The tail past the object's line moves from G2b to G2c, which makes room for
  it.

Owner, 2026-12-17, after two trials of G2c (`g2c-trial-1.png`):

- G2 gets a fourth part. G2c: tails, and centering on a preposition's object's
  line, the only line with no divider. G2d: centering between dividers, with
  the line's words and modifiers placed after the dividers are, by a new
  procedure that gets an adversarial review first.
- Beside each word at least 0.5 tall letters of line (the print's 10th
  percentile; its median is about 1.2), then centered.
- A divider stands 1/16 em clear of the last modifier's word, not half an em.
- F14 moves to G4: its three samples are all joined modifiers.

Nothing is open. The owner approved the design as a whole on 2026-12-16, and
P3-T02d was closed without landing; its work is kept on the local branch
`p3-t02d-not-landed`.
