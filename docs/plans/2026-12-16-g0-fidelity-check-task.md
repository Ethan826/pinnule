# G0: a check that compares Pinnule's drawings with the print

Approved by the owner, 2026-12-16. First task of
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

- **Targets**: `docs/corpus/print/targets.json`, one entry per fact below,
  each with its value, its allowed range, its unit and its source (pages
  and sample count in `docs/research/2026-12-16-print-proportions.md`, or
  "owner" with the date). The supervising session writes this file from the
  measurements; the implementer does not change a number in it.
- **Drawings**: thirteen sentences, drawn in EB Garamond, all already in the
  corpus: C02, C06, C07, C08, C09, C12, C13, C14, C16, C19, C22 and C23
  (`docs/corpus/phase-2/`) and D09 (`docs/corpus/phase-3/`, HL 59.6: "The
  thirteen colonies were welded together by the measures which Samuel Adams
  framed."). No analysis is added.

Input domain: SVG as Pinnule writes it, of those sentences. Anything the
check cannot sort into a known part is an error that names it. It never
skips a shape in silence.

## Facts

Lengths are in tall letters, the height of "d" in the font's own outline.

| # | Fact | Target |
|---|---|---|
| F1 | Angle of every modifier slant and connector | 58.5° to 61.6° |
| F2 | Object tick's rise | 0.51 to 0.97 |
| F3 | Subject divider's rise and drop | each 0.52 to 0.77 |
| F4 | Each level word is centered on its stretch between dividers or ends | within 0.4 (n = 2309, 5th to 95th percentile) |
| F5 | A modifier's word starts along its slant | 0.8 to 1.45; farther only where a divider or dashed line crosses the space before it |
| F6 | Slant left after its word | at most 0.81 |
| F7 | A preposition's slant runs past its object's line | 0.45 to 0.88 (n = 860, the same) |
| F8 | A fork's dashed line ends on the corners of its outer lines | exactly |
| F9 | Fork arms | 41° to 53° up to 7.0 high, 59° to 64° above |
| F10 | A fork's conjunction lies wholly between the arms and the dashed line, and reads upward where the fork opens, downward where it closes | yes |
| F11 | Connectors are dashed | 0.58 on, 0.27 off, each within a fifth |
| F12 | A connector to an object relative lands between the tick and the word | 0.86 to 1.08 after the tick |
| F13 | That connector, level with the tick's top, stands clear of it | at least 0.36 |
| F14 | Where the last modifier stands beside the subject divider, the divider's lower end points into the body of the word's first letter | between the letter's base and its x-height |
| F15 | Joined modifiers: the dashed line's depth | 1.4 to 1.7 (six slants in three diagrams) |
| F16 | An adverb of a whole phrase hangs from a triangle under the corner | yes |
| F17 | Letters stand above the line's edge | 3/32 em (owner) |
| F18 | Line weights | 1.5 and 0.75 at 16 to the em (owner) |

F13 and F14 are there because the owner caught both by eye after separate
checks of slants, words and dividers had passed. Facts about how parts
stand to each other count as much as facts about one part.

## Failing today, on purpose

The check must fail on today's drawings, and `npm run verify` must still
pass until G5. So a ledger, `docs/corpus/print/departures.json`, lists each
sentence and fact that fails today. The check passes only if the failures
it finds are exactly the ones listed:

- a failure not in the ledger fails the check;
- an entry that no longer fails also fails the check, until it is removed.

Entries are only ever removed. A test holds the count, and raising it needs
the owner's word. G2 to G5 each remove theirs, and G5 ends with the ledger
empty and the file deleted.

## Tests

Red first. Each measuring function has a small SVG written by hand with a
known answer, and a twin that is wrong in that one respect.

| Fact tested | Must also fail on |
|---|---|
| Each of F1 to F18 on a drawing that meets it | the same drawing with only that fact broken |
| F13 | a connector that passes 0.1 from the tick's top but lands in the right place |
| F14 | a divider that ends just above the x-height (the mistake of 2026-12-16) |
| F9 | a fork 7.2 high with a 47° arm, and one 6.8 high with a 60° arm |
| An unknown shape is an error | a check that ignores it |
| The ledger, both ways | an unlisted failure; a listed one that now passes |
| The check finds every slant, divider, word and fork in each sentence | a count short by one |

The hand-drawn proposals in the supervising session's
`~/Desktop/pinnule-state/geometry-design/` are not test inputs.

## Rules

- Nothing in `src/` changes, and no drawing, hash or existing test.
- Put the check in `scripts/fidelity.mjs` with
  `scripts/fidelity.test.mjs`, run from `npm run test`. Load
  `gate-integrity` (this is a new gate), `test-first` and
  `readable-functional-code`.
- The script's header says what it checks and what it cannot see: beauty,
  overall balance, and any relation between parts not listed above.
- No new dependency.

## Done when

- The check runs on all thirteen sentences and its findings equal the
  ledger; F1 and F3 fail on every sentence that has a slant or a divider.
- `npm run check`, `npm run test`, `npm run test:slow` pass.
- The handoff gives, per sentence, the measured value beside each target,
  so the owner can read today's distance from the print.
