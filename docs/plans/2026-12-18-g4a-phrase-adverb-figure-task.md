# G4a: the figure for an adverb of a whole phrase

Approved by the owner, 2026-12-18, rulings 6 and 8 included. Taken out of G4 of
`docs/plans/2026-12-16-print-geometry-design.md` and done before G2d (owner,
2026-12-17). Only drawings with an adverb of a whole phrase change.

## Task

An adverb that modifies a whole prepositional phrase ("Genius can breathe
freely *only* in the atmosphere of freedom") hangs, in the print, from two
lines that meet under the phrase's corner: one drops from the preposition's
slant, the other comes down from the object's line (A7, F16). Pinnule hangs
it from the corner instead, by a short connector across the slant. Draw the
print's figure, give that preposition its tail (F7), and center its object
as G2c centers every other (A5, A11).

## The originals

The *Key* p. 43 s. 8 ("only") and p. 49 s. 12 ("even"), and *Higher Lessons*
p. 33, which explains it: "*Only* modifies the whole phrase, and *just*
modifies the preposition." The owner approved, on 2026-12-18, a proposal drawn
by hand from these measurements
(`~/Desktop/pinnule-state/geometry-design/figure-proposal.png`). The
implementer needs neither the sheet nor the scans.

| In tall letters (T) | *Key* p. 43 | *Key* p. 49 | HL p. 33 |
|---|---|---|---|
| Where the lines meet, below the object's line | 2.0 | 1.7 | 1.5 |
| Where they meet, left of the corner | 0.3 | 0.3 | 0.0 |
| First line, leaning from upright | right, slightly | left, slightly | right, slightly |
| Second line meets the object's line, right of the corner | 1.6 | 1.7 | 1.1 |
| Second line's angle | 45° | 40° | 53° |
| Preposition's tail | 0.45 | 0.58 | 0.7 |

Read off the scans at 31 px (*Key*) and 34 px (HL) to the tall letter.

## What exists today

Checked against `72b10be`:

- `Features.Layout.AdverbPlacing` and `AdverbOffset` hang the first adverb of a
  whole phrase m normal steps across the preposition's slant from the
  junction, joined by a short connector, searching m until its word clears.
  `PhraseAdverbs` hangs further ones on legs, and `PhraseParts.slantSteps`
  carries the slant on past them. `AdverbShelf` and `AdverbDescenders` serve
  that search.
- G2c's R18 (`ObjectCenter.centerableSlot`): such a phrase keeps its object
  uncentered and gets no tail.
- The decoder (`Format.Analysis.NounModifier`) accepts any number of modifiers
  of a phrase, each an adverb, possibly coordinated or with its own modifiers.
  Of the analyses under `docs/` and `test/fixtures/`, 7 have one and none has
  two.
- The fidelity check already reads the figure (`scripts/fidelity-figures.mjs`,
  R26): two solid sides meeting where the adverb's slant starts, one from the
  preposition's slant above the corner, the other from the object's line right
  of it, the meeting point left of the corner. C07 departs on F16 and on F7
  for "in", and on F4 for "atmosphere".

## Rulings

1. (Owner, 2026-12-18) The two lines meet 1.85 T below the center of the
   object's line and 0.3 T left of the corner, each rounded to the nearest
   whole point that rulings 2 and 3 allow.
2. (Owner, 2026-12-18) The first line is upright, from the preposition's
   slant down to the meeting point.
3. (Owner, 2026-12-18) The second line runs from the meeting point up and
   right along (20, 21), 46.40°, to the center of the object's line. It is a
   new entry of the slope table in `Domain.Slope`, the phrase figure, set to
   (20, 21, 29).
4. (Owner, 2026-12-18) The adverb's slant starts at the meeting point and is
   drawn as every modifier's slant is (G2b). Its own modifiers hang from it as
   from any slant.
5. (Owner, 2026-12-18) The preposition gets its tail (G2c ruling 1), and its
   object is centered as G2c centers every other; G2c's R18 ends.
6. (Owner, 2026-12-18; the coordinated case by the coordinator, approved with the task) A phrase with more than one modifier of its own, or
   whose one modifier is a coordination, is refused, with a message that says
   the print draws one adverb of a whole phrase and no more. No original shows
   more. The refusal comes from validation, at the phrase, as other refusals
   name their place.
7. (Coordinator) Every line of the figure is light and solid, in the role of
   the preposition's slant.
8. (Coordinator, approved by the owner with the task) Where the adverb's word, the figure or the object's modifiers
   would come within 1/16 em of each other or of any other shape, the meeting
   point moves straight down a step at a time (keeping 0.3 T left of the
   corner) until all clear; the second line meets the object's line further
   right accordingly, and the object's first modifier stays at least 0.7 T
   after where it meets. Show the owner any drawing where this happens.
9. (Coordinator) What the figure replaces goes: the connector across the
   slant, its search, and the code that served only it. Code another part
   still uses stays.

## Input domain

Every analysis Pinnule accepts after ruling 6, in EB Garamond and in the fixed
test metric.

## Tests

Red first.

| Fact | Must also fail on |
|---|---|
| The lines meet 1.85 T below the object's line and 0.3 T left of the corner, at 16000 and 1600 to the em, and with a different tall letter | the meeting point at the corner; at today's connector; 1.85 T from the line's edge; 0.704 em written in layout |
| The first line is upright and starts on the preposition's slant | a line that starts at the corner; one that leans |
| The second line runs along (20, 21) and ends on the center of the object's line, right of the corner | along (33, 56); ending above or below the line's center |
| The adverb's slant starts at the meeting point; its word starts 1.0 T along it | the slant from the corner |
| The preposition's tail is drawn, at G2c's depth | no tail (R18 left in force) |
| The object is centered (F4) and its modifiers clear the second line | the object left as at the base; a modifier through the second line |
| A tall adverb word or long object moves the meeting point down, and everything clears | the meeting point fixed; a word through the first line |
| Two modifiers of a phrase are refused, naming the phrase and the rule; so is one coordinated modifier | a second adverb drawn on a leg; a silent drop |
| An adverb with its own modifier ("almost only") still draws | a refusal |
| The slope table's new entry is (20, 21, 29) and nothing else in `src/` writes those numbers | (20, 21) written in layout |
| The fidelity check finds C07's figure (F16), its tail (F7) and "atmosphere" centered (F4) | |

**Existing tests.** The tests of the connector and its search
(`LayoutPhraseOffset`, `LayoutPhraseOffsetSettings`, `LayoutPhraseAdverbs`,
`LayoutPhraseUnplaceable` where it concerns this, and any other the build names)
describe what ruling 9 removes. Replace each with the test of what the figure
does in the same case, or remove it where the case is now refused (ruling 6),
saying which in the handoff. G2c's tests of R18 change to ruling 5. A worked
example gets its new value worked out in its comment, never copied from output.
No margin, property size, time limit or word count is loosened.

## The drawings

1. `node scripts/fidelity.mjs --raw --table` at the base and now: C07's F16,
   F7 for "in" and F4 for "atmosphere" pass; no departure that passes today;
   every measurement made at the base is made now.
2. Before any tracked drawing changes, compare the base and the new source:
   every format-2 JSON analysis under `docs/corpus/`, `docs/gallery/` and
   `test/fixtures/`, each alternative, drawn by the command in EB Garamond into
   `$TMPDIR`, and the fixed-metric drawings `Test.CorpusHashes` and
   `Test.KeptDrawings` write, each built in its own writable copy. Only
   analyses with an adverb of a whole phrase may change; every other drawing
   stays byte for byte. List both in the handoff.
3. Then run `npm run gallery`; copy C07's kept drawing from `.build/corpus/` by
   hand under the procedure on `Test.Corpus.supersededRows`, adding no row to
   that list; update the pinned hashes and remove from the ledger the entries
   that now pass, changing nothing else in it.
4. The supervising session shows the owner originals, old and new drawings.
   Nothing is committed before the owner approves them.

## Rules

- No new dependency and no change to a gate.
- No sentence-specific number. Each new constant cites its ruling.
- Bring up to date the grammar primer, the notation reference, the gallery
  README, the analysis skill's guide if it says how many adverbs a phrase may
  take, and the comments that describe the connector.
- Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes` and
  `readable-functional-code` first.
- Files keep to 250 lines and 80 columns.
- This project configures no `tl-test`. Run the check commands directly,
  `npm run build` and `node scripts/fidelity.mjs` among them.
- Run long commands in the foreground with a timeout, or start them in the
  background and wait for the completion notice. Never poll an output file.
- Put every list the handoff needs in the handoff message itself. Leave no
  file in the worktree that is not part of the change.

## Done when

- `npm run format` has run. `npm run check`, `npm run test` and
  `npm run test:slow` pass.
- The handoff has the fidelity table's departures, the drawings that changed,
  the tests changed or removed with reasons, and the ledger entries removed.
