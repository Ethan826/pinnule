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
| A preposition stands about midway: 2.06 T from the line's edge to the word and 1.70 T from the word to the object's line | medians of 637 on the *Key*; 10th to 90th percentile 1.29 to 2.85 and 0.88 to 2.68 (`2026-12-16-print-proportions.md`, "Prepositions, measured 2026-12-17") |
| Joined slants stand 2.87 to 4.26 T apart | the *Key*'s measured groups, all but one (the G4b task, "The originals") |
| One group stands 5.73 T apart, and its two phrases hang level | p. 45 s. 15 (H06; the G4b task) |
| In C15 the print's gap is 3.13 T. "China" clears "other" because "other" hangs further along its line | p. 45 s. 12 (`joined-measured.json`, j 38, in the coordinator's `geometry-design/g4/`) |
| A subject's phrase stays level in C25, H06 and H09, and passes under in C10, C14 and H10 | the *Key*'s drawings of these sentences |

The sheet of every changed sentence is `g4e-final.png` in
`~/Desktop/pinnule-state/geometry-design/g4e/`. S02 and S05 are invented and have no
original. The implementer needs neither the sheet nor the prototype. The files that change:

- corpus: C08, C09, C10, C14, C15, S02, S05, H04, H05, H06, H10;
- gallery: adverb-of-preposition, compound-phrase-object, coordinated-phrases,
  phrase-on-noun; preview: mixed-phase-2. Each draws one of the sentences above.

Any other change, or one of these unchanged, needs a reason in the handoff.

## The procedure

1. **The word.** c is the least step with room for the word (`prepositionEnd`), nominally
   1.7 T before it and 1.3 T after. b is the step `Junction.lowestBound` gives, at which
   the word, where it stands today, clears the object's line and words whatever is drawn.
   With the junction drawn at a step s, the word moves down by the lesser of half of s - c,
   rounded down, and s - b, and never up. A phrase whose `dependents` (adverbs of the
   preposition alone) are not empty keeps its word where it is, because its legs are
   settled from it. `phraseDependents` (adverbs of the whole phrase) do not hold it.
2. **The junction search keeps the word where it is today**, in every check it makes. So
   for one phrase, attachment, measured object and requested floor, it finds the step it
   finds today. A whole drawing can still differ: what is fitted to the word can move, and
   then ask for another floor. That the moved word is clear as drawn is checked apart, by
   the polygon tests.
3. **Every other reader of the word's place uses the same function** of the drawn step: the
   drawing, the fit of a compound object beside the slant, the depth of an adverb of the
   whole phrase, and the known part in `PhraseBound`.
4. **Joined phrases.** Conjuncts are placed from the last to the first, as today. For each
   phrase before the last, `clearestPhrase` settles on a hanging, whose actual step is the
   scan's end. Its score is the fall of its actual junction, in layout units, plus
   `gapUsed`. Then each step from the phrase's own up to the end, the end left out, is
   requested in turn.
   - A hanging is scored by the step its junction actually takes, even past the end. It
     replaces the best only if its score is strictly smaller, so the first of equals stands
     among the requests, and the settled hanging stands against an equal.
   - A request is passed over unhung where the known part exists, by today's rule for when
     it does, and the requested step's fall plus `atLeast` is no smaller than the best
     score. That sum is a bound from below, since a junction never rises above its request.
   - The phrase hung at its own step, the settled hanging and the objects measured are
     reused, never hung again. The prototype hung its own step twice, and "measures the
     conjuncts before the last once" caught it.
   - `UnderRaise` keeps `clearestPhrase` and its blocked steps as they are.
5. **Passing under across a divider** is drawn only where the line would otherwise be more
   than 7/4 as long, in place of 3/2. `UnderBound` only gives a width, and
   `UnderLine.crossesAt` stays the one comparison, for the skip and the final choice.

## Provenance

| Component | Source | Fidelity |
|---|---|---|
| The word midway | the medians above | Adapted: 1.7 T and 1.3 T are the nominal least (rounding, a descender or a divider can lower the start), so an uncapped equal split leaves 0.4 T more before the word than after, where the print's medians differ by 0.36 |
| A wider gap for a higher phrase | p. 45 s. 15 | Adapted: the print does it there, and in C15 makes the room another way |
| One of height for one of width | None | Owner's choice |
| 7/4 | None: fitted to eight sentences, and right in seven | Owner's choice |
| The scan with a bound | Branch and bound (Land and Doig, 1960), as in `CoordinationDepth` | Reused |

## Claims, and what backs them

| Claim | Backing |
|---|---|
| Sixteen files of 108 change, in eleven sentences | The fourth trial of the prototype, drawn on GitHub beside `0588ac3` |
| C15 is shorter and "China" stands left of "other" | The same |
| 7/4 agrees with the print in seven of the eight sentences that have a subject's phrase and later ones | The line kept over the line crossing, words moved: C10 1.81, C14 1.79 and H10 2.68, where the print passes under; C25 1.72 and H06 1.73, where it stays level. H09 stays level. C15 is held level by the count of phrases. C09 is missed: it stays level, and the print passes under |
| Layout takes at most three times `main`'s processor time on any one analysis (owner, G4d ruling 4) | Not shown yet. One pass on GitHub: H04 1.9 times, C15 1.7, H10 1.7, and noise on drawings under 0.1 s. The landing check below shows it |
| The fidelity ledger stands as it is | `scripts/fidelity.mjs` on the prototype: 811 measurements, 2 departures, 0 findings, as on `main`. It does not measure where a preposition starts |
| No generated sentence gains a fault | The prototype passes all 132 slow tests, the generated sentences among them |

## Task review

Codex reviewed `2b309c6` (2026-12-31, `myc93nvs-pau13g`, F1 to F11) and asked for changes.
All are taken up here. None changes a ruling of the owner's, except that step 4 now lets
a tie keep the settled hanging, where ruling 2 let it move (found on 2027-01-01). F2 found a wrong
count: the owner was told that 7/4 is right in eight of nine sentences, and it is seven of eight.
The owner confirmed 7/4 with the corrected count on the same day.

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
   Changed by the owner, 2027-01-01: only where it saves more height than it adds width.
   On a tie the phrase stays as it was. The revision after the task review had already
   written the tie that way (step 4), and the owner was not told then.
3. 7/4 replaces 3/2 at every divider, in place of G4d's ruling 2.

## Rulings by the coordinator

4. No target, ledger entry or script changes.
5. The coordinator refreshes the hashes in `test/fixtures/p2-t05-svg-baseline.json`.
6. The implementer builds, and runs chosen specs by the command under Rules, each new one
   seen to fail first. It lists each mutant as a file, the text to replace and the spec
   that should catch it, and runs none. After the handoff the coordinator runs them on
   GitHub, with both test tiers, and records each result with the assertion that caught it
   as a ruling, before the first review. A mutant that survives goes back as a correction.
7. Timing, by the coordinator on GitHub: every analysis that the trial drew (108),
   against `db0b6c4`, each tree in its own process on one runner. One unmeasured pass, then
   five measured for each tree by turns. Compare the median processor time of each, less the
   program's start. The limit is 3.0 on every analysis.
8. The coordinator runs the fidelity check and compares its departures by name.

## Tests

| Fact | A counterexample the test must catch |
|---|---|
| With s = c, the label starts where it does today | the word moved by a step |
| The exact move in four cases: s - c even, s - c odd, s below b, and the cap active with a move still left | rounded up; all of s - c; the cap left out |
| A preposition's own adverb holds its word, on a phrase that moves without it. An adverb of the whole phrase does not, and its figure still clears the moved word | the two fields confused; the figure's depth read from the old place |
| The word as drawn clears the object's line and words, by an independent polygon test, with the cap active | the cap left out |
| The same beside a fork and beside a compound appositive, each where the old place would allow a closer fit | the fit reading the old place |
| With the phrase, its object and its floor fixed, the junction found is today's, by a reference kept in the test | the search reading the moved word (the third trial's fault: step 2903 for 2000) |
| At a step where the word moves, a known part exists and its word lies within the phrase as drawn | the old place used there; a bound that is always nothing |
| A joined phrase takes the least score, by an exhaustive scorer written in the test, on generated groups in the slow tier and fixed ones in the fast. The cases include both ends, an exact tie, and a request that lands deeper | the last of equals; the gap's weight doubled; the requested step scored for the actual one |
| A request whose bound equals the best is not hung, and one that improves on it is; the count of hangs is as expected | `>=` changed to `>`; a strict improvement skipped; the own step hung again |
| At exactly 7/4 (350 against 200) the line does not cross, and at 351 it does, through the skip and the final choice together | the comparison made `>=`; 3/2 in either |
| The same rule at an object's and a complement's divider | the subject's divider alone |
| The subject's phrase stays level in C09, C25, H06, H09. It passes under in C10, C14, H10 | 3/2, which C25 and H06 must catch |
| C15 stays level by its count of phrases, with a control that reaches the widths | the count left out |
| In C15 "China"'s line ends left of "other"'s slant, and "China" and "period" hang less deep than today | the wider gap left out |

Existing tests that state the old arrangement, from the fast tier on the prototype (17
fail):

- Kept drawings: `docs/previews`, twice; C06, C07 and C09; C04, C05 and C08; C11, C16 to
  C19 and S01 to S04.
- The 3:2 rule: "does not cross at one and a half times", "crosses only where the finished
  widths are short enough", "counts a third phrase joined", "keeps a moved phrase's step in
  the first slot on the close line" and "bounds H09's crossing line below its width". Give
  each a line on the right side of 7/4, so that it still tests what it names.
- Widths compared with two thirds: `crossed` in `LayoutUnder` and `crossedShorter` in
  `LayoutUnderCrossing`, used by "crosses the divider when moving within the stretch is not
  taken", "raises a crossing phrase only as far as the divider lets it" and "raises a
  crossing phrase clear of a stretch beyond the next". They can pass and still test the old
  limit, so change them to four sevenths. Keep what each line is for: the attempt within
  the stretch not taken, the divider as the only obstacle, and the obstacle beyond the next
  stretch. The first shares `crossing` with the close-line test above.
- The least depth of joined phrases: "lowers them no further than they must", "gives the
  corridor's first phrase the least step", "scans the corridor's phrase past a band period"
  and "scans each small case past a band period". The scans still need cases that pass a
  band period.
- Counts of work: "counts the words measured for one line", "counts the hangs of the
  phrases on one line" and "measures the conjuncts before the last once". The last must
  pass unchanged.

All 132 slow tests pass on the prototype unchanged, and must still pass unchanged. The
coordinated scan's oracle looks only above the chosen step, so it cannot replace the
scorer above. A generated property is registered in the slow tier, as `tiers.mjs` asks.

Each kept fixture of a changed drawing is rewritten by `npm run gallery`. List each changed
test in the handoff with its reason. Never loosen a bound or delete a case.

## Steps

1. Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes` and
   `readable-functional-code`, and `gate-integrity` for the mutants' evidence.
2. Build steps 1 to 3 of the procedure with their tests, then step 4, then step 5.
3. Correct the headers this makes stale: `PhraseBound`, `PhraseRigid`,
   `CoordinationDepth`, `UnderLine` and `UnderBound`. In
   `2026-11-30-notation-reference.md`, give 7/4 and the moved word. In
   `2026-12-16-print-geometry-design.md`, note under the ruling of 2026-12-17 on a
   preposition's start that G4e supersedes it on longer slants. Run `npm run gallery` and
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
- The handoff lists every changed drawing, the mutants as ruling 6 asks, each changed test
  with its reason, and anything left undone.

The coordinator then runs both test tiers, the mutants and the timing on GitHub, and shows
the owner any drawing that differs from the approved sheet before landing.
