# G0: a check that compares Pinnule's drawings with the print

Approved by the owner, 2026-12-16, and again the same day with the changes
from the task review (F5, F6, F14, F17 to F21, D02). First task of
`docs/plans/2026-12-16-print-geometry-design.md`. No drawing changes.

## Task

Every test Pinnule has compares its drawings with its own earlier drawings,
or looks for crossings. None can tell that a drawing does not look like
Reed and Kellogg's. On 2026-12-16 all 1756 of them passed on drawings whose
slants are seven degrees off and whose dividers are too tall.

Build a check that measures Pinnule's SVG files the way the scans were
measured, and compares the two. It reads only the finished SVG. It shares
no code with the layout, so a wrong rule in the layout cannot hide itself
in the check.

## What it reads

Three files in `docs/corpus/print/`, written by the supervising session, and
fresh drawings. The implementer changes nothing in the three files; a mistake
in one is reported, not worked around.

- `targets.json`: the facts below, each with its measures, value, allowed
  range (both ends included), unit and source.
- `glyphs.json`: advances and ink boxes of the letters used, and the heights
  of "d" (the tall letter) and "x". It names the hash of the font file it was
  read from, and the check verifies that hash.
- `parts.json`: for each sentence, the parts its drawing must show: every
  level word, modifier, preposition, divider, tick, fork, conjunction and
  connector. It comes from the analyses, not from the layout.
- The drawings are fresh: the check runs
  `node bin/pinnule.mjs render <analysis> --font eb-garamond` after the
  build and reads its standard output. It never reads a kept SVG or
  `.build/`. Exactly one SVG per sentence.

Fourteen sentences, all already in the corpus and all printed in the *Key*
(pages in `parts.json`): C02, C06, C07, C08, C09, C12, C13, C14, C16, C19,
C22, C23, D02 and D09. The targets are pooled over the whole book; a
sentence's own page is there for the eye.

Input domain: SVG as Pinnule writes it, of those sentences. The same SVG
element plays several roles, so the check matches each drawn text to a part
in `parts.json` and then sorts the strokes by how they stand to the texts
and to each other. Three outcomes are kept apart:

- a part that is drawn but wrong, or drawn without its expected shape (no
  triangle under "only", a connector without dashes): a **departure**, under
  the fact it breaks;
- a listed part that cannot be found, or a shape or text left over: an
  **error** that names it;
- an SVG that is empty, malformed or has an element the check does not know:
  an **error**.

Errors never enter the ledger.

## Facts

Lengths are in tall letters, the height of "d" in the font's own outline.

| # | Fact | Target |
|---|---|---|
| F1 | Angle of every modifier slant and connector | 58.5° to 61.6° |
| F2 | Object tick's rise | 0.51 to 0.97 |
| F3 | Subject divider's rise and drop | each 0.52 to 0.77 |
| F4 | Each level word is centered on its stretch between dividers or ends | within 0.4 (n = 2309, 5th to 95th percentile) |
| F5 | A modifier's word starts along its slant (prepositions and joined modifiers excepted) | 0.8 to 1.45; farther only where a divider or dashed line crosses the space before it, never nearer |
| F6 | Slant left after a modifier's word (prepositions excepted) | 0 to 0.81 |
| F7 | A preposition's slant runs past its object's line | 0.45 to 0.88 (n = 860, the same) |
| F8 | A fork's dashed line ends on the corners of its outer lines | exactly |
| F9 | Fork arms | 41° to 53° up to 7.0 high, 59° to 64° above |
| F10 | A fork's conjunction lies wholly between the arms and the dashed line, and reads upward where the fork opens, downward where it closes | yes |
| F11 | Connectors are dashed | 0.58 on, 0.27 off, each within a fifth |
| F12 | A connector to an object relative lands between the tick and the word | 0.86 to 1.08 after the tick |
| F13 | That connector, level with the tick's top, stands clear of it | at least 0.36 |
| F14 | Where the last modifier stands beside the subject divider, the divider's lower end points into the body of the word's first letter, and the word starts just past it | between the letter's base and its x-height; 0.2 to 0.75 past |
| F15 | Joined modifiers: the dashed line's depth | 1.4 to 1.7 (eight gaps in five diagrams, 1.48 to 1.65) |
| F16 | An adverb of a whole phrase hangs from a triangle under the corner | yes |
| F17 | Letters stand above the line's edge | 3/32 em (owner) |
| F18 | Line weights at 16 to the em, by role (owner) | 1.5 for main lines, dividers and ticks; 0.75 for slants, fork arms, dashed lines, object lines of prepositions and dependent clauses |
| F19 | Complement tick | 43° to 56°; rise 0.72 to 0.97 |
| F20 | An understood conjunction | drawn "x" (owner) |
| F21 | A joined modifier's word starts along its slant | all but the last 2.5 to 3.0; the last 0.7 to 1.85 |

F13 and F14 are there because the owner caught both by eye after separate
checks of slants, words and dividers had passed. Facts about how parts
stand to each other count as much as facts about one part.

Not checked here: blocked connectors (A9), because none of these sentences
has one; G5 adds a sentence and its fact. An empty ledger means only that
these facts hold on these sentences.

## How lengths are measured

As on the scans, so that both sides mean the same thing. T is a tall letter.

- Words are measured by ink, from the first letter's left ink edge to the
  last letter's right: text origin, advances and ink boxes at the font size.
  Kerning is off in these drawings.
- Rise and drop of a divider or tick (F2, F3, F19), and the dashed line's
  depth (F15): vertical, from the level line's nearer **edge**. F7's depth:
  vertical, from the object line's center.
- Along a slant (F5, F6, F14, F21): from where the slant leaves the line's
  lower edge to the word's first ink; from its last ink to the slant's end.
  A modifier of a modifier starts at its leg's corner, and an adverb of a
  whole phrase at the foot of its triangle.
- A stretch (F4) runs between the centers of dividers or ticks, line ends,
  fork corners and the points of forks. A word and its one-line appositive,
  parentheses included, count as one word.
- A fork's height (F9) is the distance between its first and last lines'
  centers; exactly 7.0 counts as the lower kind. Each arm is measured.
- F12: from the tick's center to where the connector's center line meets the
  line's upper edge. F13: level with the tick's top, from the tick's right
  edge to the connector's center line.
- F14 applies where the divider, carried straight down, meets the first
  letter of the last modifier of the simple subject, or passes before it.
  Its height is measured square to the slant, from the word's base.
- F17: from the base of the letters to the edge of the line they stand on,
  square to it. Heavy, light and slanted lines each use their own edge, as in
  the sheet the owner approved (`gaps.png`).
- "Exactly" (F8, F17, F18) allows only what rounding explains: two units of
  the last decimal printed.

## Failing today, on purpose

The check must fail on today's drawings, and `npm run verify` must still
pass until G5. So a ledger, `docs/corpus/print/departures.json`, lists every
departure found today: the sentence, the fact, the measure, the part (by its
word or its place in `parts.json`), and the reason in a few words naming the
task (G2 to G5) that removes it.

- A departure not in the ledger fails the check.
- A ledger entry that is no longer a departure fails it too, until removed.
- An entry twice, an entry for an unknown sentence, fact or part, and a
  missing ledger file each fail it.

Entries are only ever removed. The same list is kept as
`departures-start.json`, which no later task edits; every ledger entry must
be in it, so one departure cannot be traded for another. A test pins that
file's count, and raising it needs the owner's word. The supervising session
reviews the first list before it lands. G5 empties the ledger and deletes
both files and the code that reads them.

`node scripts/fidelity.mjs` gives the ledger's verdict. With `--raw` it
ignores the ledger and fails on any departure; with `--table` it prints every
measured value beside its target.

## Tests

Red first. Each measuring function has a small SVG written by hand with a
known answer, and twins wrong in one respect. Each case asserts the fact, the
part and the verdict by name, not only that something failed.

| Fact | The twins must include |
|---|---|
| F1 | a bad slant beside a good connector, and the reverse, with the word's own rotation right |
| F2, F3 | just under and just over each bound; a bad rise with a good drop, and the reverse |
| F4 | a word centered on the whole line but not on its stretch, off to each side |
| F5 | late with a real crossing (passes), late beside a line that does not cross, early with a crossing |
| F6 | a slant ending too far past the word, and one ending before it |
| F7 | no tail, too long a tail, and a tail right along the slant but wrong in depth |
| F8 | each end in turn moved by three units of the last decimal |
| F9 | 7.2 high at 47°, 6.8 high at 60°, exactly 7.0 high at 47° (passes), one bad arm of two |
| F10 | reversed but inside; right way but partly outside with its origin inside; a fork of each kind |
| F11 | dash wrong, space wrong, and a solid connector |
| F12 | in the band but past the word's start; before the word but outside the band |
| F13 | 0.1 from the tick's top with F12 asserted to pass |
| F14 | just above the x-height (the mistake of 2026-12-16), just below the base, right height but the second letter, right height but starting too far past |
| F15 | the dashed line above and below the band, with another dashed line at the right depth |
| F16 | a triangle nearby but not attached; one under the wrong corner |
| F17 | the offset from the center kept while the weight changes; a slanted word |
| F18 | each weight wrong, and the two swapped between roles |
| F19 | angle and rise each wrong alone |
| F20 | "(and)", and a spoken "and" drawn "x" |
| F21 | a last word where the others belong, and the reverse |

And for the gate itself, from `gate-integrity`'s standard block: an unknown
element, a known element that fits no role, empty and malformed SVG, a shape
inside a comment or in text, a missing sentence, a missing target, a part
left out of the drawing and one too many; a deliberately broken copy of the
checker that the fixtures catch; each of the ledger's failures above,
including a second departure under a fact already listed and a swap that
keeps the count.

The hand-drawn proposals in the supervising session's
`~/Desktop/pinnule-state/geometry-design/` are not test inputs.

## Rules

- Nothing in `src/` changes, and no drawing, hash or existing test.
- Put the check in `scripts/fidelity.mjs` with
  `scripts/fidelity.test.mjs`. Helper modules, their tests and fixtures may
  stand beside them, so that each file keeps to 250 lines and 80 columns.
  The existing glob in `npm run test` finds the tests; run the check itself
  as one more plain step there. Do not change the glob or any other step. Load
  `gate-integrity` (this is a new gate), `test-first` and
  `readable-functional-code`.
- The script's header says what it checks and what it cannot see: beauty,
  overall balance, and any relation between parts not listed above.
- No new dependency.

## Done when

- The check runs on all fourteen sentences, with no error, and its
  departures equal the ledger. F1 is a departure on every slant and
  connector, and F3 on every subject divider.
- `npm run check`, `npm run test`, `npm run test:slow` pass.
- The handoff gives the `--table` output and the `--raw` verdict, so the
  owner can read today's distance from the print, and lists anything in the
  three supplied files that looks wrong.

## Task review

Codex, 2026-12-16 (`mxqe25k8-sn9y9x`): eleven findings, all accepted.
G0-01 to G0-03 and G0-07 to G0-11 are answered in the text above. G0-04:
sources corrected and the missing evidence added to the research record.
G0-05: D09's original found (*Key* p. 75, s. 6); the targets are pooled, and
the text now says so. G0-06: F14's second half, F18 by role, F19 to F21 and
D02 added; blocked connectors left to G5.
