# G4e: prepositions midway along their slants, and shorter slants

Approved by the owner, 2026-12-31, from a sheet of every changed sentence beside its
original. The Claude steps may cost $40 in all; past that the coordinator stops and asks.
Roles as in G4b to G4d: Claude implements and corrects, Codex reviews first and holds the
gate.

T is a tall letter (`Style.tallLetterOf`), and a step is one step of a phrase's junction
down its slant.

## Task

Two things make a long slant look wrong. A preposition always starts 1.7 T from the line,
so on a long slant it stands near the top, where the print has it about midway. And some
slants are longer than they need be: in C15 "China" hangs below "other", so "period" hangs
lower still. Move the preposition, and let joined phrases stand further apart where that
shortens them.

## The originals

| Fact | Evidence |
|---|---|
| A preposition stands about midway: 2.06 T from the line's edge to the word and 1.70 T from the word to the object's line | medians of 637 on the *Key*; 10th to 90th percentile 1.29 to 2.85 and 0.88 to 2.68 |
| Joined slants stand 2.87 to 4.26 T apart | the *Key*'s measured groups, all but one |
| One group stands 5.73 T apart, and its two phrases hang level | p. 45 s. 15 (H06) |
| In C15 the print's gap is 3.13 T. "China" clears "other" because "other" hangs further along its line | p. 45 s. 12 |
| A subject's phrase stays level in C25, H06 and H09, and passes under in C10, C14 and H10 | the *Key*'s drawings of these sentences |

The sheet of every changed sentence is `g4e-final.png` in
`~/Desktop/pinnule-state/geometry-design/g4e/`. S02 and S05 are invented and have no
original. The implementer needs neither the sheet nor the prototype.

## The procedure

1. **The word.** The least step with room for the word (`prepositionEnd`) leaves 1.7 T
   before it and 1.3 T after. Call it c. `Junction.lowestBound` gives a step b at which the
   word, where it stands today, clears the object's line and words whatever is drawn. With
   the junction at a step s, the word moves down by the lesser of half of s - c, rounded
   down, and s - b, and never up. So it stays as clear as at b, and moving it never asks
   for a deeper junction. The junction search stays as it is. A preposition with an adverb
   of its own does not move, because its legs are settled from it.
2. **Every other reader of the word's place uses the same function:** the drawing, the fit
   of a compound object beside the slant, the depth of an adverb of the whole phrase, and
   the known part in `PhraseBound`, which becomes a function of the step.
3. **Joined phrases.** `clearestPhrase` finds a step for each phrase but the last, as today.
   Then every step from the phrase's own to that one is considered, and the phrase takes
   the one with the least sum of height (the junction's fall) and gap width, the first of
   equals. A step is passed over unhung where `atLeast` of its known part already makes
   the sum no smaller than the best so far. Keep the phrase as first hung at its own step
   from `clearestPhrase`; the prototype hung it again, and a test that counts measurements
   caught that. `UnderRaise` keeps `clearestPhrase` as it is.
4. **Passing under across a divider** is drawn only where the line would otherwise be more
   than 7/4 as long, in place of 3/2. `UnderBound` skips by the same comparison.

## Provenance

| Component | Source | Fidelity |
|---|---|---|
| The word midway | the medians above | Faithful: equal shares keep the print's difference of 0.36 T as one of 0.4 T |
| A wider gap for a higher phrase | p. 45 s. 15 | Adapted: the print does it there, and in C15 makes the room another way |
| One of height for one of width | None | Owner's choice |
| 7/4 | None: fitted to nine sentences | Owner's choice |
| The scan with a bound | Branch and bound (Land and Doig, 1960), as in `CoordinationDepth` | Reused |

## Claims, and what backs them

| Claim | Backing |
|---|---|
| Sixteen files of 108 change, in eleven sentences | The fourth trial of the prototype, drawn on GitHub beside `0588ac3` |
| C15 is shorter and "China" stands left of "other" | The same |
| 7/4 agrees with the print in eight of nine sentences | Ratios with the words moved: 1.81, 1.79 and 2.68 where the print passes under (C10, C14, H10), and 1.72 and 1.73 where it stays level (C25, H06). H09 stays level too. C15 is held level by the count of phrases. C09 is missed, as today |
| Layout takes at most three times `main`'s time | One pass on GitHub: H04 1.9 times, C15 1.7, H10 1.7. A single pass cannot time drawings that take under 0.1 s (one read 3.4 times); the landing check times each several times |
| No generated sentence gains a fault | The prototype passes all 132 slow tests, the generated sentences among them |

## Restrictions

| Restriction | Why |
|---|---|
| The margin around 7/4 is thin, 1.73 against 1.79 | A new sentence or font could fall on the wrong side. No other rule tried separates these sentences |
| In H04 "shores" hangs 18 px lower than today, and in C09 "Seville" slightly lower, both further from the print | With the word halfway down, the two slants can stand 2.9 px closer. The line gets shorter, and the object no longer fits at its old height. Step 3's trade, applied to phrases that are not joined, might prevent it; that has not been tried |
| C09's "in Europe" stays level | As in G4d |
| "Other" does not move along its line | That would change how every object's modifiers are centered |
| A preposition with an adverb of its own does not move | Its legs would have to be settled again at every step |

## Rulings by the owner, 2026-12-31

1. The word's move in step 1, and the drawings on the sheet.
2. Joined phrases stand further apart where that saves at least as much height as it adds
   width. Two for one was offered and not taken: C15 improves less with it, and H06's joined
   phrases do not change.
3. 7/4 replaces 3/2 at every divider, in place of G4d's ruling 2.

## Rulings by the coordinator

4. No target, ledger entry or script changes.
5. The coordinator refreshes the hashes in `test/fixtures/p2-t05-svg-baseline.json`.
6. Test tiers, mutants and timing run on GitHub. The implementer builds, and runs chosen
   specs by the command under Rules.

## Tests

| Fact | A counterexample the test must catch |
|---|---|
| At its least step a preposition stands where it does today | the word moved by a step |
| With an even and an odd number of extra steps the word moves half, rounded down | rounded up; all of the extra |
| A preposition with an adverb of its own does not move | the exclusion left out |
| The moved word clears the object's line and words, and a compound object's upper line, by an independent polygon test | the fit reading the old place |
| The known part in `PhraseBound` lies within what the phrase draws at that step | the old place used there |
| Moving the word never deepens a junction: every junction's step is the one found with the word fixed | the cap at s - b left out (the third trial's fault: a step of 2903 for 2000) |
| A joined phrase takes the step with the least sum, the first of equals | the last of equals; the weight doubled |
| The scan with its bound and without it choose the same step, on generated groups | the bound made strict on the wrong side |
| At exactly 7/4 the line does not cross, and one unit more crosses | the comparison made `>=`; 3/2 |
| C25, H06, H09 and C15 keep the subject's phrase level, and C10, C14 and H10 pass it under | 3/2 |

Existing tests that state the old arrangement, from the fast tier on the prototype (17
fail):

- Kept drawings: `docs/previews`, twice; C06, C07 and C09; C04, C05 and C08; C11, C16 to
  C19 and S01 to S04.
- The 3:2 rule: "does not cross at one and a half times", "crosses only where the finished
  widths are short enough", "counts a third phrase joined", "keeps a moved phrase's step in
  the first slot on the close line" and "bounds H09's crossing line below its width". Give
  each a line on the right side of 7/4, so that it still tests what it names.
- The least depth of joined phrases: "lowers them no further than they must", "gives the
  corridor's first phrase the least step", "scans the corridor's phrase past a band period"
  and "scans each small case past a band period". The scans still need cases that pass a
  band period.
- Counts of work: "counts the words measured for one line", "counts the hangs of the
  phrases on one line" and "measures the conjuncts before the last once". The last must
  pass unchanged.

All 132 slow tests pass on the prototype unchanged, and must still pass unchanged.

Each kept fixture of a changed drawing is rewritten by `npm run gallery`. List each changed
test in the handoff with its reason. Never loosen a bound or delete a case.

## Steps

1. Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes` and
   `readable-functional-code`, and `gate-integrity` for the mutants' evidence.
2. Build steps 1 and 2 with their tests, then step 3, then step 4.
3. Correct the headers this makes stale: `PhraseBound`, `PhraseRigid`,
   `CoordinationDepth`, `UnderLine` and `UnderBound`. Run `npm run gallery` and
   `npm run format`.

## Rules

- Keep every module under 250 lines. The word's place gets a module of its own.
- Do not touch the integer program, any target or any script.
- Run commands in the foreground with a 600000 ms timeout. Do not run `npm run test` or
  `test:slow`. Run `npm run check` once, before the handoff.
- To run chosen specs after `node scripts/build.mjs`:
  `PINNULE_TEST_TIER=fast node -e 'import(process.cwd()+"/output/Test.Main/index.js").then(m=>m.main())' x -E "PATTERN"`
- Do not commit or push.

## Done when

- `npm run format` changes nothing and `npm run check` passes.
- The handoff lists every changed drawing, each mutant with the assertion that caught it,
  and anything left undone.

The coordinator then runs both test tiers, the mutants and the timing on GitHub, and shows
the owner any drawing that differs from the approved sheet before landing.
