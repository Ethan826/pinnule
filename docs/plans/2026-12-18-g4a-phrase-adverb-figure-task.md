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
- The decoder (`Format.Analysis.NounModifier.phraseAt`) accepts any number of
  modifiers of a phrase, each an adverb, possibly with its own modifiers. A
  coordination cannot be written there: `PrepPhrase.phraseModifiers` holds
  `AdverbPhrase`s, which have no coordination, and
  `Format.Analysis.Modifier.adverbModifierAt` takes only the `adverb` key. Of
  the analyses under `docs/` and `test/fixtures/`, 7 have one and none has two;
  all 7 have a plain object (C07's "atmosphere").
- The fidelity check already reads the figure (`scripts/fidelity-figures.mjs`,
  R26): two solid sides meeting where the adverb's slant starts, one from the
  preposition's slant above the corner, the other from the object's line right
  of it, the meeting point left of the corner. C07 departs on F16 and on F7
  for "in", and on F4 for "atmosphere".

## Rulings

1. (Owner, 2026-12-18) The two lines meet 1.85 T below the center of the
   object's line and 0.3 T left of the corner, each rounded to the nearest
   whole point that rulings 2 and 3 allow. The two are rounded apart: the
   offset left of the corner to the nearest multiple of 33 units (so the upright
   meets the (33, 56) slant at a whole point), the depth to the nearest multiple
   of 21 (so the second line ends at a whole point); a tie goes to the larger.
   In the fixed metric (1600 to the em, tall letter 1120) that is 330 and 2079.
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
6. (Owner, 2026-12-18; corrected by the coordinator after the task review,
   F2) A phrase with more than one modifier of its own is refused, with a
   message that says the print draws one adverb of a whole phrase and no more.
   No original shows more. The refusal comes from validation, at the phrase, as
   other refusals name their place, wherever the phrase stands (a nested
   object, a later alternative). A coordinated modifier of a whole phrase
   cannot be written: the decoder refuses it today and keeps refusing it, and
   the grammar does not change. Any number of adverbs of the preposition alone
   is still accepted.
7. (Coordinator) Every line of the figure is light and solid, in the role of
   the preposition's slant.
8. (Coordinator, approved by the owner with the task) Where the adverb's word, the figure or the object's modifiers
   would come within 1/16 em of each other or of any other shape, the meeting
   point moves straight down a step at a time (keeping 0.3 T left of the
   corner) until all clear; the second line meets the object's line further
   right accordingly, and the object's first modifier stays at least 0.7 T
   after where it meets. Show the owner any drawing where this happens.
   (Owner, 2026-12-18, task review F3) A step is one multiple of 21 units of
   depth (ruling 1). The search starts at ruling 1's depth and takes the least
   depth at which all clear. It ends at a last step, past which lowering can
   clear nothing more, worked out and argued in the module's comment as
   `AdverbOffset` argues its own. If nothing clears by then, layout refuses as
   it does today (`Features.Layout.Failure.unplaceable`, naming the phrase and
   the adverb). Nothing else moves to make room. The connector reservations,
   the shelf clearance and every time limit stay as they are.
9. (Coordinator) What the figure replaces goes: the connector across the
   slant, its search, and the code that served only it. Code another part
   still uses stays, `unplaceable` among it (ruling 8).
10. (Owner, 2026-12-18, task review F4) A fork as the object, or an object
    with a compound appositive, keeps G2c's exceptions (its rulings 5 and 7):
    no centering, the tail drawn. The figure is drawn the same way: the second
    line meets the line the slant turns into (a fork's stem). Wherever that
    line, for any object, would end less than 0.7 T past where the second line
    meets, it grows to that length: a plain object's words stay centered on
    it, and a fork or an appositive moves right as a whole.
11. (Coordinator, task review F5) Where the figure's lines meet the
    preposition's slant, the object's line and the adverb's slant, they join
    and are not counted as clashing; nothing else is exempt. Every word keeps
    its angle allowance in every clearance. The adverb's word starts as G2b
    rulings 9 and 10 start any word on a slant.
12. (Coordinator, task review F7) The phrase figure's slope makes the exact
    corner scale 275210 and the sheared scale 15411760 (from 9490 and 531440).
    The independent geometry oracle in `test/Test/Overlap.purs` learns the
    (20, 21, 29) direction, staying independent of `src/`, and the tests that
    write the old scales take the new ones (`Test.Domain.Slope`,
    `SlopeShearProperties`, `Reserve`, `ShearProperties`,
    `LayoutSlopeBoundaries`, and any relative-clause test the build names), with
    each new value worked out in its comment. No assertion is dropped. This is
    the one change to a gate allowed.

## Input domain

Every analysis Pinnule accepts after ruling 6, in EB Garamond and in the fixed
test metric.

## Tests

Red first.

| Fact | Must also fail on |
|---|---|
| The lines meet 1.85 T below the object's line and 0.3 T left of the corner, at 16000 and 1600 to the em, and with a different tall letter (330 and 2079 in the fixed metric) | the meeting point at the corner; at today's connector; 1.85 T from the line's edge; 0.704 em written in layout; the next lattice point over; always rounding down |
| The first line is upright, starts on the preposition's slant and ends at the meeting point | a line that starts at the corner; one that leans; one that stops short of the meeting point |
| The second line runs along (20, 21) and ends on the center of the object's line, right of the corner and within the line | along (33, 56); ending above or below the line's center; ending past the line's end |
| Every line of the figure is light and solid (ruling 7) | a dashed or heavy line |
| The adverb's slant starts at the meeting point; its word starts as G2b starts words on a slant | the slant from the corner; the word at a different distance along it |
| The preposition's tail is drawn, at G2c's depth | no tail (R18 left in force); a tail too short or too long |
| The object is centered (F4), its words and its modifiers' attachments both, and its first modifier stands at least 0.7 T after where the second line meets; the modifiers clear the second line | the object left as at the base; words centered with attachments not; a modifier closer than 0.7 T; a modifier through the second line |
| A short object with no modifiers gets a line long enough for the second line (ruling 10) | the second line ending past the line |
| A fork as the object and an object with a compound appositive draw the figure, keep G2c's exceptions, and clear | a refusal; the fork centered |
| In a fixture where something demonstrably blocks ruling 1's depth, the meeting point moves down to the least depth that clears, and everything clears; where nothing blocks, it does not move | the meeting point fixed; always lowered; stopping a step short; lowered while a modifier stays through the second line |
| Where nothing can clear by the last step, layout refuses with `unplaceable`, naming the phrase and the adverb | a drawing with a clash; a search with no end |
| The figure clears every unrelated shape by 1/16 em; its joins (ruling 11) are its only contacts | a contact anywhere else |
| Two modifiers of a phrase are refused, naming the phrase and the rule, also in a nested object and in a later alternative; a coordinated one stays refused by the decoder | a second adverb drawn on a leg; a silent drop; two adverbs of the preposition alone refused |
| An adverb with its own modifier ("almost only") still draws, its modifier included | a refusal; the modifier dropped |
| The slope table's new entry is (20, 21, 29) and nothing else in `src/` writes those numbers; the figure's strokes are whole polygons | (20, 21) written in layout; a truncated stroke |
| The fidelity check finds C07's figure (F16), its tail (F7) and "atmosphere" centered (F4) | each of the three restored to its base state, one at a time, failing its assertion |

**Existing tests.** The tests of the connector and its search
(`LayoutPhraseOffset`, `LayoutPhraseOffsetSettings`, `LayoutPhraseAdverbs`,
`LayoutPhraseUnplaceable` where it concerns this, and any other the build names)
describe what ruling 9 removes. Replace each with the test of what the figure
does in the same case, or remove it where the case is now refused (ruling 6),
saying which in the handoff. G2c's tests of R18 change to ruling 5. These also
change (task review F8), each keeping what it protects:
`Test.PhraseAnalysisGenerators` generates at most one adverb of a whole phrase,
keeping its range of adverbs of the preposition and its depth;
`LayoutPhrases` takes the figure's worked geometry; `LayoutDescendersLine`
keeps its descender cases, its coordinated case becoming the decoder's refusal;
`LayoutDescendersBounds` keeps its deep-descender witness and its time limit;
`LayoutReservedPhrases` and `LayoutReservedSupports` keep the reserved ray and
both shelf cases with the figure. `Program.Messages` gets the message for
ruling 6's refusal, and `Program.Render` handles it. A worked
example gets its new value worked out in its comment, never copied from output.
No margin, property size, time limit or word count is loosened.

## The drawings

1. `node scripts/fidelity.mjs --raw --table` at the base and now: C07's F16,
   F7 for "in" and F4 for "atmosphere" pass; no departure that passes today;
   every measurement made at the base is made now.
2. Before any tracked drawing changes, compare the base and the new source:
   every format-2 JSON analysis under `docs/corpus/`, `docs/gallery/` and
   `test/fixtures/` (278 files, 290 alternatives, 115 distinct by content),
   each alternative, drawn by the command in EB Garamond into `$TMPDIR`, paired
   by file and alternative, and the fixed-metric drawings `Test.CorpusHashes`
   and `Test.KeptDrawings` write, each built in its own writable copy. Each one
   that draws at the base draws now, with the same texts in the same order.
   Only analyses with an adverb of a whole phrase may change; every other
   drawing stays byte for byte. List both in the handoff.
3. Then run `npm run gallery`; copy C07's kept drawing from `.build/corpus/` by
   hand under the procedure on `Test.Corpus.supersededRows`, adding no row to
   that list; update the pinned hashes, `test/fixtures/p2-t05-svg-baseline.json`
   among them, for the drawings that changed only, keeping every path and every
   other hash; and remove from the ledger the entries that now pass, changing
   nothing else in it.
4. The supervising session shows the owner originals, old and new drawings.
   Nothing is committed before the owner approves them.

## Rules

- No new dependency and no change to a gate but ruling 12's.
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

## Task review

Codex, 2026-12-18 (`mxt261lh-b3dj42`): nine findings, all accepted. The owner
decided F3 (ruling 8's search and its refusal) and F4 (ruling 10). F2 corrected
ruling 6: a coordinated adverb of a whole phrase never reaches validation. The
rest are answered in the text above: F1 and F9 in the drawings, F5 in rulings 1
and 11, F6 in the tests, F7 in ruling 12, F8 under existing tests.
