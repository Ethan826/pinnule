# G4d: an earlier phrase passing under a later one

Draft, 2026-12-28. The owner chose the rule across a divider on that day, from a sheet
of originals beside two prototypes; the task is not yet approved. Roles as in G4b and
G4c: Claude implements and corrects, Codex reviews first and holds the gate.

T is a tall letter (`Style.tallLetterOf`), a hair is 1/16 em, and a step is one step of
a phrase's junction down its slant. A stretch is one part of a line between dividers.

## Task

Pinnule sets every phrase on a line beside the one before it, so two long phrases
stretch the line. The print runs the earlier phrase's slant further down and puts its
object under the later one. Do that where it shortens the line.

## The originals

`under.py` (in `~/Desktop/pinnule-state/geometry-design/g4d/`) traced phrase lines to
the line they hang from on 112 scans of the *Key* and compared 127 neighboring pairs. It
misses some phrases, so the counts are samples. The coordinator viewed every pair within a
stretch that did not follow the pattern, and 31 across a divider. The implementer needs no
scan.

| Pair | Earlier deeper | Level | Later deeper |
|---|---|---|---|
| Within a stretch | 45 | 8 | 1 (p. 43 s. 4, where nothing overlaps) |
| Across a divider | 19 | 33 | 21 |

- Within a stretch the earlier phrase is 2.6 T deeper at the median. Those that stand
  level have room: p. 48 s. 7, p. 45 s. 15.
- Across the subject divider the print passes under in p. 44 s. 4, 12 and 14 and p. 57
  s. 15, and stays level in p. 45 s. 12 and 15, p. 50 s. 11 and p. 55 s. 2. The length
  saved does not separate them.

## The procedure

1. **The base.** Solve the line as today, the close line (G4c) included.
2. **Which phrases may move.** A phrase in a plain slot with no appositive and no
   relative clause anywhere in it. Joined modifiers never move as a group. A line that
   holds placed clauses keeps the base.
3. **Within a stretch.** From the last part to the first, and in each from the last
   branch to the first, hang each phrase that has a later branch in its own slot a band
   below the lowest point of those branches as now hung (`Lowering.Beneath`). Solve. Go on
   only if that line is shorter than the ordinary one, the close line left out.
4. **Raise.** Keep that line's positions. In the same order, hang each moved phrase at
   the first step at which it clears everything to its right by a hair, as raised so far,
   dividers included (`CoordinationDepth.clearestPhrase`, with a gap of nothing).
5. **Finish.** Measure and solve the line with those steps, then try the close line on
   it. Take the result only if it is strictly shorter than the base.
6. **Across dividers.** Repeat 3 to 5 with every phrase that has anything hanging to its
   right on the line, whatever the stretch. Take this result only if step 5's line is
   more than one and a half times as long: 3 x this width < 2 x that width.

**Skipping blocked steps.** Step 4 alone made layout 5 to 8 times slower. The object moves
rigidly down the slant, but for a few units where it is measured again. So a convex shape
of the object, moved so, is blocked by a convex shape to its right for one open interval
of steps, found by separating axes with the right shape taken to reach right without end.
Steps inside an interval are passed over unhung. The interval is computed with a margin of
a hair less a tolerance for that remeasuring, so a skipped step is one the scan would
refuse. The prototype uses floating point; the task must use exact integers.

## Provenance

| Component | Source | Fidelity |
|---|---|---|
| The earlier phrase goes under | The pages above | Faithful |
| Only where it shortens the line | G4c's rule for the close line | Adapted |
| The one and a half | None: fitted to eight sentences, and right in six | Owner's choice |
| Fit and first clear step | Kennedy 1996; P2-T04b's scan | Reused |
| Blocked intervals | Separating axes for two convex shapes, one moving on a line (textbook) | Adapted: one shape has no right end |

## Claims, and what backs them

| Claim | Backing |
|---|---|
| Skipping changes no drawing | The prototype drew all 104 analyses the same with and without it, by option B. A generated test must compare them |
| No fidelity finding, and no measurement lost | The prototype: 811 measurements, 2 departures, as today |
| Layout stays near today's time | The prototype on a loaded machine: C10 0.8 s, C14 0.7 s, C15 2.6 s, where today takes 0.6, 0.6 and 2.7 |
| Work cannot multiply through nested clauses | By construction, as in G4c: a slot that holds a clause is never measured again. A test must count it |
| Generated sentences stay faultless | The prototype passes all 132 slow tests and 1763 of 1766 fast specs. The three that fail are named under Tests. `check` and the gates' own tests were not run on it |
| The work stays bounded | The prototype passes the four "work bounded" tests, but slowly: 475 s alone on a loaded machine, where CI takes 199 for today's code. The handoff reports the count of phrases hung |

Drawings that change: C08, C09, C10, C14, C15, H04, H05 and H10, and in the gallery
adverb-of-preposition, coordinated-phrases and phrase-on-noun. Any other needs a reason in
the handoff.

## Restrictions

| Restriction | Why |
|---|---|
| C09 stays level across the divider, and C15 passes under, unlike the print | The rule's two misses, seen by the owner |
| Phrases on an object's line stay side by side | The print moves them (p. 46, 54, 61 and others), but no sentence here has any. A follow-up |
| Slots with an appositive or a clause, joined modifiers as the earlier branch, and a fork's shared modifiers never move | Left out to bound the work |
| Crossing is all or nothing for a line | One choice for each line, as the owner saw it |

## Rulings

1. (Owner, 2026-12-28) Within a stretch, pass under wherever it shortens the line.
2. (Owner, 2026-12-28) Across dividers, only where the line would otherwise be more than
   one and a half times as long.
3. (Coordinator) No target, ledger entry or script changes.
4. (Coordinator) The coordinator refreshes the hashes in
   `test/fixtures/p2-t05-svg-baseline.json`; the implementer's sandbox cannot.

## Tests

| Fact | A counterexample the test must catch |
|---|---|
| The earlier of two phrases passes under, at the first clear step | today's line; one step higher or lower |
| Phrases that fit side by side stay level, and equal widths keep the base | `<` changed to `<=` |
| At exactly one and a half times the line does not cross; one unit more and it does | the comparison made `<=`; the widths compared before the close line |
| Three phrases stack in order, the first deepest | left to right in place of right to left |
| A plain modifier between or after phrases is cleared | only phrases taken as obstacles |
| A crossing phrase clears the divider and every later stretch | the next stretch alone |
| The close line still applies to a line whose phrase passes under | step 5's close line left out |
| An appositive, a clause, joined modifiers as the earlier branch and a held clause keep the base | each exclusion left out in turn |
| The skipping scan and the plain scan choose the same step, on generated phrases, both metrics | the tolerance's sign turned; the open right end closed |
| A conjunct's line and a relative clause's line follow the same rule | the main line alone |
| Slot measurements three clauses deep stay within a fixed count | the exclusion of clauses left out |

Existing tests that state the old arrangement: `LayoutPhrasePacking` ("keeps the next
phrase's slant an em / 16 clear") and `Test.Corpus` (C08, C09, byte for byte). List each changed test in the handoff with its
reason. Never loosen a bound or delete a case.

## Steps

1. Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes` and
   `readable-functional-code`. Load `gate-integrity` only if you touch a gate.
2. Build steps 1 to 5 with their tests, then step 6, then the skipping.
3. Correct the notation reference and the module headers this makes stale. Run
   `npm run gallery` and `npm run format`.

## Rules

- Keep every module under 250 lines; the procedure and the intervals each get their own.
- Do not touch the integer program, any target or any script.
- Run commands in the foreground with a 600000 ms timeout, none in the background. Run the
  fast tier at most eight times, and never `test:slow`: the coordinator and CI run it.
- Do not commit or push.

## Done when

- `npm run format` changes nothing, and `npm run check` and `npm run test` pass, but for the
  hashes of ruling 4.
- The handoff lists every changed drawing, each mutant with the assertion that caught it,
  and anything left undone.

The coordinator then checks outside the sandbox, runs CI, and shows the owner every
changed drawing beside today's and its original before landing.
