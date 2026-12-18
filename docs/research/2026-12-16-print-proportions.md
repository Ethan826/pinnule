# What the print looks like, and where Pinnule differs

Steps 1 and 2 of `docs/plans/2026-12-16-originals-first.md`. Nothing here
changes a drawing; each difference is the owner's to decide.

## Sources and method

- *Key*: Reed and Kellogg, *A Key Containing Diagrams* (1889), archive.org
  `keycontainingdia00reed`; printed pages 3 to 114 measured, pages 18 to
  39 and 41 to 114 also viewed.
- *HL*: *Higher Lessons in English* (1896), archive.org
  `higherlessonsine00alonrich`; printed pages 20 to 144 measured, pages 84
  to 173 viewed.

A script finds lines, dividers, slants, dashes and letters on each scan.
Its detections were drawn over two *Key* pages and checked by eye: one
false object tick among about 70 dividers. It misses slants that touch a
word or other ink, so counts are samples, not totals. Lengths are given
in **tall letters**, the height of a "d" or "h" (31 px in the *Key*, 34 px
in HL, 0.704 em in EB Garamond). Scripts, page images, results and the
side-by-side sheets are on the owner's machine in
`~/Desktop/pinnule-state/print-measurements/`.

## Measurements

Medians, with the 10th to 90th percentile in parentheses.

| What | *Key* | HL | Pinnule |
|---|---|---|---|
| Slant angle | 60.0° (58.5 to 61.6), n = 2887 | 63.1° (60.7 to 64.0), n = 68 | 53.1° |
| Dashed connector angle | 59.9° (58.7 to 61.0), n = 210 | 61.5°, n = 5 | 53.1° |
| Object tick, rise | 0.77 (0.51 to 0.97), n = 615 | 0.59, n = 33 | 1.24 |
| Subject divider, rise | 0.65 (0.55 to 0.77), n = 1194 | 0.50, n = 59 | 1.24 |
| Subject divider, drop | 0.65 (0.52 to 0.77) | 0.50 | 1.24 |
| Complement tick, angle | 50° (43 to 56), n = 289 | not measured | 53.1° |
| Complement tick, rise | 0.84 (0.72 to 0.97) | not measured | about 1.1 |
| Heavy line, thickness | about 0.26 | about 0.16 | 0.13 |
| Light line, thickness | about 0.09 | about 0.15 | 0.07 |
| Connector | dashed: 0.58 on, 0.27 off | dashed: 0.34 on, 0.12 off | dotted: 0.07 on, 0.07 off |
| Gap from line to letters | 0.26 | 0.24 | 0.09 |
| Fork arm, thickness | light (0.10), n = 217 | not measured | heavy (0.13) |
| Fork arm, angle | 35 to 50° in 166 of 217, 55 to 65° in 46 | not measured | 53.1° |
| Word's center against its stretch's center | 0.03 (-0.21 to 0.26), n = 2309 | not measured | at the left |
| Preposition slant, run past its object's line | 0.65 (0.49 to 0.82), on 860 of 971 | not measured | none |
| Modifier's word: start along its slant | 1.0 (0.81 to 1.45), n = 1440 | not measured | 1.9 at least, computed from the settings |
| Slant left after its word | 0.46 (at most 0.81), n = 1489 | not measured | 0.36 |
| Object relative: tick to where the connector lands | 1.03, n = 9 | not measured | joins elsewhere |
| Object relative: connector clear of the tick's top | 0.45 (0.36 to 0.55), n = 9 | not measured | joins elsewhere |

## Differences in arrangement

| # | The print | Pinnule | Pages |
|---|---|---|---|
| A1 | The connector meets an object relative before the word, after the tick (9 of 11; p. 101, s. 14 is the exception, twice) | at the line's end, after the word | *Key* 38, 75, 77, 79, 105 |
| A2 | A fork's dashed line joins the corners where arms meet lines; the conjunction stands inside the triangle | the lines run on past the corners, and the dotted line and conjunction stand in that stretch | *Key* 44 to 57, 77; HL 38 |
| A3 | Fork arms are light | heavy | the same |
| A4 | In a fork that opens, the conjunction reads upward; in one that closes, downward | always downward | opens: *Key* 50, 56, 77; closes: *Key* 45, HL 38 |
| A5 | A word stands in the middle of its stretch of line | at the stretch's left | throughout |
| A6 | A preposition's slant runs on a little past its object's line | stops at it | throughout; HL 32 |
| A7 | An adverb of a whole phrase hangs from a small triangle under the corner | its slant runs on from the preposition's | *Key* 43 s. 8, 49 s. 12; HL 33 |
| A8 | Joined modifiers: the dashed line is close under the main line; each word but the last starts just below it, and the last, to the right of the line's end, starts close under the main line | lower, with every word starting lower still | *Key* 44 s. 3, 45 s. 10 and 13, 46 s. 6 |
| A9 | Something in a connector's way: the connector bends | the antecedent's line is lengthened | *Key* 94 s. 6, 97 |
| A10 | A slanted word starts about one tall letter down its slant, and lower only where a divider or a dashed line is in the way; a divider's lower end then points into the body of the word's first letter, not above it | starts about twice as far down | throughout; measured 2026-12-16 after the owner's eye caught it |
| A11 | A stretch's modifiers hang as a group, about centered under it: the first 2.52 tall letters from its start (5th percentile 0.71), the last 2.83 from its end (5th 0.64), neighbors 3.21 apart (5th 2.55); 1 percent hang within 0.4 of the start (n = 1771 stretches, slants clear of other ink only) | the first hangs at or just after the stretch's start, 0 to 0.36 for most | throughout; measured 2026-12-17 (`inset.py`) |

A2 and A4 were in the fork rules the owner approved on 2026-12-02 "as
printed": the rules put the joiner "just inside" the corner and every
conjunction downward, and the print was not set beside the drawing. A7
comes from the Phase 1 notation reference, which misread HL p. 33.

Differences the owner has already chosen are not counted: words close to
the line and Pinnule's lighter line weights (confirmed 2026-12-16, beside
the originals), the configured font, an understood word in parentheses instead
of "x" (but an understood conjunction is now "x"), and the newer objective complement (decision 0002).

The books differ from each other on three points: the angle, the weight of
a dependent clause's line (heavy in the *Key*, light in HL p. 102, which
explains it by "the shading of the lines"; Pinnule follows HL), and where
"when" or "where" meets its clause (after the verb on *Key* p. 78 s. 14,
before it on HL p. 106; Pinnule follows HL).

## The published drawings

There are 42. Every one that has a slant or a divider carries the wrong
angle or height, so none matches as it stands. Sixteen were set beside a
crop of the original, twelve of them of the same sentence. Beyond angle and
height:

| Drawings | Differ by |
|---|---|
| the compound, shared, correlative and understood-joiner drawings | A2, A3, A4, A5 |
| coordinated adjectives, adverbs and phrases | A8, A5 |
| those with a prepositional phrase | A6, A5 |
| adverb-of-phrase | A7 |
| relative-object, and any clause with an object relative | A1 |
| relative-clause, relative-phrase-object, relative-possessive, relative-adverb | dashes only; the arrangement matches |
| the rest | A5 at most |

## The fifteen layout modules that say they have no source

| Module | Verdict |
|---|---|
| `Dividers` | source found: heights and slope above |
| `ConnectorPort`, `PortRun`, `SlotClauses` | right for subject and phrase relatives; wrong for object relatives (A1) |
| `HeldLine` | wrong: invented (A9) |
| `ClauseLevel`, `PortFloor` | right to keep clauses clear; must allow a bent connector (A9) |
| `SlotRaised`, `RaisedFloor` | source found: HL p. 106 |
| `PortFoot`, `LegContact` | source found: *Key* p. 76 s. 16 and 17 |
| `Parentheses`, `SlotAppositive` | source found: *Key* pp. 56 and 57; curve and gaps to be measured |
| `AdverbShelf` | built for the arrangement A7 replaces |
| `Descenders` | no counterpart: a consequence of setting words close to the line |

## Evidence added for G0's targets (2026-12-16)

- Word's center against its stretch's center: 5th to 95th percentile -0.39
  to 0.35, n = 2309. Preposition slant past its object's line: 0.45 to
  0.88, n = 860.
- Object relative, tick to where the connector lands, all nine: 0.84, 0.87,
  0.90, 0.93, 1.03, 1.04, 1.04, 1.07, 1.14 (10th to 90th percentile 0.86 to
  1.08). Clear of the tick's top: 0.24, 0.39, 0.39, 0.43, 0.45, 0.49, 0.52,
  0.53, 0.65 (10th percentile 0.36).
- Joined modifiers, dashed line below the main line's lower edge, in tall
  letters: p. 44 s. 3 1.52 and 1.55, s. 4 1.48; p. 45 s. 10 1.55 and 1.58,
  s. 13 1.55; p. 46 s. 6 1.65 and 1.65.
- The *Key* prints HL 59.6 ("The thirteen colonies", D09) on p. 75, s. 6:
  its connector leaves "measures" and lands between the tick after "framed"
  and "which".
- A preposition stands wherever its slant has room ("of" under "hero", p. 44
  s. 4, starts far down), so the figures for where a modifier's word starts
  and ends do not apply to prepositions.
- Prepositions, measured 2026-12-17 (`prepositions.py`, n = 637, twelve
  checked by eye), 10th, 25th, 50th, 75th and 90th percentile, along the
  slant: from the line's edge to the word 1.29, 1.68, 2.06, 2.42, 2.85; from
  the word to the object's line 0.88, 1.31, 1.70, 2.00, 2.68. The word stands
  about midway.
- Space around level words, measured 2026-12-17 (`relations.py`), 10th
  percentile and median: word to the divider after it 0.54 and 1.21 (n = 1744);
  divider to the next word 0.37 and 1.11 (n = 1721); line start to first word
  0.23 and 1.29, last word to line end 0.65 and 1.23 (n = 2700). Pinnule
  leaves 0.36.
- The figure for an adverb of a whole phrase, read off the scans 2026-12-18
  (Key p. 43 s. 8, p. 49 s. 12; HL p. 33), in tall letters: the lines meet
  2.0, 1.7 and 1.5 below the object's line, 0.3, 0.3 and 0.0 left of the
  corner; the first line nearly upright, leaning either way; the second meets
  the object's line 1.6, 1.7 and 1.1 right of the corner at 45, 40 and 53
  degrees; the preposition's tail 0.45, 0.58 and 0.7.

## Not yet done

Pedestals, stepped lines, introductory words and the spacing between
neighboring slants were not measured; later Phase 3 tasks need them. HL's
fork, tail and landing figures were not measured either.
