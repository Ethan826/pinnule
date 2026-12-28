# G4d: an earlier phrase passing under a later one

Approved by the owner, 2026-12-28, who chose the rule across a divider on the same day
from a sheet of originals beside two prototypes. The Claude steps may cost $60 in all;
past that the coordinator stops and asks. Roles as in G4b and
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
- P. 45 s. 12 shows both. "Period" passes under "China" within its stretch, which is what
  the Phase 3 plan cites it for, and the subject's "gunpowder" stays level.
- Across an object's tick the print passes under in p. 58 (three phrases under "brought"
  and "cup") and p. 109 ("war" under a compound object), and stays level where there is
  room (p. 51 s. 12).

The coordinator holds the sheet, `g4d-rule-c.png`: each changed sentence's original,
today's drawing and the prototype's. The owner sees it with this task. The implementer
needs neither the sheet nor the prototype.

## The procedure

Three lines are compared, all by their finished width, after G4c's close line is tried:
the base (W0), the line with phrases moved within their stretches (W1) and the line with
phrases moved across dividers too (W2).

1. **The base.** Today's line, the close line included.
2. **Which phrases may move.** A phrase hanging from a plain slot that has no appositive
   of its own and holds no relative clause at any depth. An appositive inside the
   phrase's object does not matter (H10's "daisy, day's-eye"). A group of joined
   modifiers never moves, but is an obstacle like any other. A line whose clauses
   are already placed (`prepareClauses`, a closing conjunct) keeps the base.
3. **Hang low.** From the last part to the first, and in each from the last branch to the
   first, hang each phrase that has an obstacle to its right by `Lowering.Beneath`, given
   a depth one band below the lowest point of those obstacles as now hung. Obstacles are
   branches and forks. Within a stretch, only later branches of the phrase's own slot
   count. Across dividers, all of them on the line do. A divider or a bare word is not a
   reason to move. Solve the line.
4. **Raise.** Keep that solve's positions. In the same order, bring each phrase up to the
   first step, from its own step on, that is not blocked (below) and at which its fit
   against everything to its right, as raised so far and dividers included, needs no
   further distance (`clearestPhrase` with a least gap of nothing). If no step does, it
   takes the step `clearestPhrase` settles on.
5. **Finish.** Measure the slots again with those steps and solve the line, whose rows
   check every pair of parts as today. Then try the close line, with the same steps kept
   when it measures the first slot again. This solve alone decides what is drawn, so no
   choice in step 4 can cause a collision.
6. **Choose.** Do 3 to 5 within stretches; W1 replaces W0 if strictly shorter. Then, if
   crossing would move any phrase more, do 3 to 5 across dividers whether or not W1 was
   taken. Its line is drawn only if 2 x (the width kept so far) > 3 x W2.
   A candidate that fails to measure, or has no solution, is dropped and the line kept so
   far stands. The prototype passes such a measuring failure on; do not copy that.

**Blocked steps.** Trying each step in turn made layout 5 to 8 times slower. So take the
shapes of the object and its line as hung at the phrase's own step, and move them rigidly
down the slant. `Descenders.forbiddenAlong` already gives, in exact integers, the open
interval of steps at which one convex shape so moved meets another; use it with no
margin, once for each pair of a moving shape and one to the right. Step 4 passes over a
step inside any interval without hanging the phrase. These steps are passed over by
rule, and nothing here claims that the plain scan would refuse each of them: an object measured lower down can stand a few units from its rigid
copy, so the plain scan might once in a while stop a step sooner.

## Provenance

| Component | Source | Fidelity |
|---|---|---|
| The earlier phrase goes under | The pages above | Faithful |
| Only where it shortens the line | G4c's rule for the close line | Adapted |
| The one and a half | None: fitted to eight sentences, and right in six | Owner's choice |
| Fit and first clear step | Kennedy 1996; P2-T04b's scan | Reused |
| Blocked steps | `Descenders.forbiddenAlong` (P2-T04d), separating axes | Reused, stepping down the slant |

## Claims, and what backs them

| Claim | Backing |
|---|---|
| Blocked steps change no drawing here | The prototype drew all 104 analyses the same with and without them |
| No fidelity finding | The prototype: 811 measurements and 2 departures, as today; C08's two F14 values pass (0.501 and 0.384). The handoff compares the measurements and departures by name |
| Every accepted line is clear | By construction: step 5's solve has the same rows as today's |
| Layout stays near today's time | Processor time, today and prototype: C10 0.7 and 0.8 s, C14 0.5 and 0.7, C15 1.1 and 2.7, H04 0.6 and 1.1, H10 0.8 and 1.0, C25 0.5 and 0.8 |
| Work cannot multiply through nested clauses | By construction, as in G4c: a slot that holds a clause is never measured again |
| Generated sentences stay faultless | The prototype passes all 132 slow tests and 1764 of 1766 fast ones. The two that fail are named under Tests. The scripts' own tests pass, but for the hashes and for formatting |

Drawings that change: C08, C09, C10, C14, C15, H04, H05 and H10, and in the gallery
adverb-of-preposition, coordinated-phrases and phrase-on-noun. Any other needs a reason in
the handoff.

## Task review

Codex reviewed `b4df66c` (2026-12-28, `my7ld3g6-vjlzu2`, F1 to F11, none blocking) and asked
for changes. All are taken up in this revision. F7 changed the rule: the blocked steps
were a claim about the scan that nobody could prove, and are now part of the procedure.

## Restrictions

| Restriction | Why |
|---|---|
| C09 stays level across the divider, and C15 passes under, unlike the print | The rule's two misses, seen by the owner |
| Phrases on an object's line stay side by side | The print moves them (p. 46, 54, 61 and others), but no sentence here has any. A follow-up |
| Slots with an appositive of their own or a clause, joined modifiers as the earlier branch, and a fork's shared modifiers never move | Left out to bound the work |
| Crossing is all or nothing for a line | One choice for each line, as the owner saw it |

## Rulings

1. (Owner, 2026-12-28) Within a stretch, pass under wherever it shortens the line.
2. (Owner, 2026-12-28) Across the subject divider, only where the line would otherwise be
   more than one and a half times as long.
3. (Owner, 2026-12-28) The same rule holds across every divider, the object's
   and the complement's too. The survey found no original for the complement's.
4. (Owner, 2026-12-28) Layout may take up to three times today's processor time
   on any one analysis of the corpus.
5. (Coordinator) No target, ledger entry or script changes.
6. (Coordinator) The coordinator refreshes the hashes in
   `test/fixtures/p2-t05-svg-baseline.json`; the implementer's sandbox cannot.
7. (Coordinator) For mutants, the relevant specs run alone, by the command under Rules, in
   place of the whole fast tier. The coordinator runs the slow tier.

## Tests

Each fixture for an exclusion comes with a control: the same line without the excluded
feature, which does move.

| Fact | A counterexample the test must catch |
|---|---|
| The earlier of two phrases passes under, at the first clear step, checked in the final drawing by an independent polygon test | today's line; one step higher, which must fail the hair; one step lower |
| Phrases with room stay level; and a candidate of equal width, visibly different, loses | `<` changed to `<=` |
| At exactly one and a half times the line does not cross, and one unit more crosses | the comparison made `>=` |
| The crossing test uses finished widths | widths taken before the close line, on a line where that flips the choice |
| Crossing is still tried when the move within stretches is not taken | the attempt skipped |
| Of three phrases, each one's step is the expected one, the first depending on the second as raised | the second left at its low step while the first is raised |
| A plain modifier alone blocks a step | only phrases taken as obstacles |
| A crossing phrase clears the divider, on a line where only the divider blocks | dividers left out |
| It clears a stretch beyond the next | the next stretch alone |
| A moved phrase in the first slot keeps its step when the close line is taken | the slot measured again without its steps |
| Slots with an appositive of their own, slots holding a clause, joined modifiers, a held clause, a fork's shared modifiers and an object's own line keep today's drawing | each exclusion left out in turn |
| A phrase whose object has an appositive moves | the exclusion made recursive |
| All phrases cross or none does, on a line where one crossing alone would do | each phrase judged alone |
| A candidate that fails to measure, or has no solution, leaves the line kept so far | the failure passed on |
| A step at either end of a blocked interval is tried, and one inside is not | each end closed; the interval moved by one |
| The count of phrases hung for one fixed line is as expected | the blocked steps switched off |
| A conjunct's line and a relative clause's line follow the rule | the main line alone |
| With clauses nested three deep around a line that does move, slot measurements stay within a fixed count | the clause exclusion left out |

Existing tests that state the old arrangement: `LayoutPhrasePacking` ("keeps the next
phrase's slant an em / 16 clear") and `Test.Corpus` (C08, C09, byte for byte; `npm run
gallery` rewrites their fixtures). `LayoutCenteredExtensions`' "grows the verb stretch"
fails if every line may cross, but passes under ruling 2; leave it alone.

Generated files that go stale until `npm run gallery` runs: the gallery, its panel and
plain copies, and the README previews. `svg-baseline.test.mjs` then fails until the
coordinator refreshes its hashes. `FidelityWitness` (C08's two F14 measurements) and
`LayoutCoordinated`'s assertions on C14's joined slants and "land" must pass unchanged.
List each changed test in the handoff with its reason. Never loosen a bound or delete a
case, and leave the existing timing limits as they are.

## Steps

1. Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes` and
   `readable-functional-code`, and `gate-integrity` for the mutants' evidence.
2. Build steps 1 to 5 with their tests, then step 6's crossing, then the blocked steps.
3. Correct the notation reference and the module headers this makes stale. Run
   `npm run gallery` and `npm run format`.

## Rules

- Keep every module under 250 lines; the procedure and the intervals each get their own.
- Do not touch the integer program, any target or any script.
- Run commands in the foreground with a 600000 ms timeout, none in the background. Run
  `npm run test` at most four times, and never `test:slow`.
- To run chosen specs after `node scripts/build.mjs`, with a pattern for their full names:
  `PINNULE_TEST_TIER=fast node -e 'import(process.cwd()+"/output/Test.Main/index.js").then(m=>m.main())' x -E "PATTERN"`
- `npm run test` stops at its first failing part. Until the hashes are refreshed, run its
  later parts by themselves: `node scripts/tiers.mjs`, `node scripts/fidelity.mjs` and
  `node --test scripts/*.test.mjs`.
- Do not commit or push.

## Done when

- `npm run format` changes nothing, and `npm run check` and every part of
  `npm run test` pass, but for the hashes of ruling 6.
- The handoff lists every changed drawing, each mutant with the assertion that caught it,
  and anything left undone.

The coordinator then refreshes the hashes, checks outside the sandbox, compares processor
time on the same analyses with the commit before, runs CI, and shows the owner every
changed drawing beside today's and its original before landing.
