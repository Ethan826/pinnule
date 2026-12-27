# G4b: joined modifiers as the print draws them

Draft of 2026-12-26, revised 2026-12-27 after its task review and G4c's landing.
Not yet approved by the owner. It holds the procedure and the task. Roles, by the
owner's word of 2026-12-26: Claude implements and
makes the corrections; Codex reviews first and holds the gate.

T is a tall letter (`Style.tallLetterOf`), an em is the font size, and a hair is
1/16 em. A conjunct is one of the joined modifiers. A gap is the space between
two neighboring conjuncts' slants.

## Task

Pinnule draws joined modifiers too low. The dashed line stands 2.51 T under the
main line, where the print has about 1.5. Every word starts below the dashed
line, the last one too, though the dashed line ends at the last slant and
nothing is in that word's way. An understood conjunction is "(and)" where the
print has "x". Draw them as the *Key* does.

Two parts of G4 stay out of this task:

- G4d: an earlier phrase passing under a later one, so that the main line need
  not grow (C14, C15, H10).
- A correlative on joined modifiers. The decoder says it "is not drawn yet", and
  its module header says that no printed diagram shows one. *Key* p. 104 prints
  "both great and small". Correct that header; the decoder's code stays.

G4c has landed (`5f587f1`). A subject's last modifier may stand close beside the
divider, but a joined group ignores that until this task.

## The originals

The design names four sentences and the research adds *Key* p. 44 s. 4. A search
of the 112 scanned pages of the *Key*
for level dashed lines, each hit viewed by eye, found 44 joined groups on
pp. 10, 17, 22 to 24, 26, 33, 37, 38, 44 to 47, 53, 57 to 60, 62, 66, 67, 71, 74,
83, 85 to 88, 94, 102, 104 and 112. A group whose dashes the scan breaks up could
have been missed. The implementer needs no scan. The coordinator holds the sheet
of six originals beside today's drawings and the trial's (`g4b-proposed.png` in
`~/Desktop/pinnule-state/geometry-design/g4/`), and shows it to the owner. The
measurements are in `joined-measured.json` there.

| Fact | Evidence |
|---|---|
| The dashed line runs from the first slant to the last and no further | all 44 |
| It stands about 1.5 T under the line's lower edge | 39 measured: median 1.53, 10th to 90th percentile 1.24 to 1.74 |
| Each conjunction stands on the dashed line, in its own gap | all but p. 66 ("to go", "to throw", "to drown"), which has none |
| An understood conjunction is "x" | pp. 33, 38, 44, 46, 60, 62, 71 |
| Gaps in a group are about equal, whatever the conjunction | the five groups with two measured gaps: 3.25 and 3.13 T (p. 33), 3.13 and 3.48 (p. 38), 2.87 and 3.19 (p. 44), 3.32 and 3.25 (p. 45), 3.15 and 3.00 (p. 87) |
| Slants stand about 3.25 T apart. This describes the print and is not a target | 2.87 to 4.26 T, but for one group of phrases at 5.73 (p. 45) |
| Every word but the last starts below the dashed line | all 44 |
| The last word starts where it would if it were not joined | 43 of 44 by eye (p. 71's last slant holds an understood "x" far down it); ordinary words mostly 0.8 to 1.5 T along the slant, about 2.0 to 2.3 beside a divider, prepositions mostly 1.7 to 2.6 |

## The procedure

e is half the stroke of the line the group hangs from, taken from that line's
own role, so it differs between a heavy and a light line. A leg has the branch's
role, as `SlantSpacing.strokeEdge` has it today. g is the text gap of the dashed
line's role (`textGapFor`), from the line's center to the letters' base.

1. **Depth.** The dashed line's center lies below the center of the line the
   group hangs from by the greater of two depths:
   - e + 1.5 T, the product rounded up;
   - D + a hair + T + g, where D is how far the font's descent reaches below that
     line's center: the descent less the line's text gap, and at least e. Under a
     leg, which has no words, D is e.

   D comes from the font and not from the words present, so the depth is the
   same for every sentence. In EB Garamond the first depth is the greater.
2. **Labels.** Each conjunction's base lies g above the dashed line's center. Its
   box is as wide as its advance, a tall letter high, and as deep as the deepest
   descender of its own text (`ForkWritten.labelOf` with ink). A descender
   crosses the dashed line, as words cross the line they stand on. An understood
   conjunction is "x".
3. **The last conjunct is hung first**, from the line itself, exactly as it would
   be if it were not joined, with the support it is given. So a lowered start
   (`BesideDivider`) reaches a group that is a subject's last modifier. Its slant
   is one stroke through the dashed line. A phrase keeps its ordinary junction
   and tail. If the slant would not reach the dashed line's lower edge, it is
   lengthened before anything is fitted to it: a plain slant to the first lattice
   step at or below that edge, and a phrase to the first step of its junction
   there (the lowering `Lowering` already gives). In EB Garamond no phrase needs
   this. Its junction lies more than 3 T along the slant, and the dashed line
   crosses at 1.74 T. Only a font with very deep descenders could.
4. **Gaps.** A label needs a clearance on each side, the greater of two:
   - a: what keeps the label's box a hair from the stroke of the slant on that side;
   - b: the least distance past every forbidden interval at which the label's box
     keeps a hair from every shape and descender box of the conjunct on that side
     (`Descenders.forbiddenShifts`). Each conjunct is taken as it hangs with no
     lowering, since lowering moves only what lies further down. A label with no
     descender needs b for the last conjunct alone, so hang the others a second
     time only for a label that has one.

   A gap's room is the greater of the two clearances and the label's advance
   together, and c: `spacingBetween`, the least distance between two neighboring
   slants. Every gap of the group gets the largest room any of its gaps needs.
   Kennedy's fit may still widen one gap, as today, where the conjuncts' own
   content needs it. The label starts at its left clearance plus half of any room
   left over, rounded down.
5. **The other conjuncts** hang as today, from the point where the slant meets
   the lattice at or below the dashed line, with that line's lower edge as their
   support.
6. **The rest is today's.** Conjuncts are placed from the last to the first, and
   a phrase hangs as high as it stands clear (`CoordinationDepth`). The dashed
   line runs from the first slant to the last. It is recorded as crossing its own
   conjuncts' slants alone, the last one as a single stroke.

## Claims, and what backs them

| Claim | Backing |
|---|---|
| The drawing matches the print's arrangement | The sheet of six originals. It shows a trial on the landed G4c that has the whole procedure but for the lengthened slant, which no sentence here needs |
| The 14 ledger entries for C12, C13 and C14 go, and two stay | `scripts/fidelity.mjs` on that trial with a trial reading of unbroken slants |
| Exactly five measurements disappear, 816 to 811 | The same run: F18 "light line" at "slant 2" of C12's "muscular", C13's "presumptuously" and C14's second "of", since that stroke no longer exists; and both F14 measurements of C12's "muscular" (ruling 4) |
| Nine analyses change: C12 to C15, H06, H10 and the three coordinated gallery examples | All 104 rendered before and after. No analysis has an understood conjunction on a compound complement, so ruling 2 adds none |
| A joined group takes G4c's close line | In the trial, C12 with "nerves" or "men" for "powers" has its divider 0.95 T from the last slant |
| Width b is needed on both sides | In a trial without it, the "p" of "presumptuously" nearly met "and" (C13), and the "y" of "yet" ran into the slant before it |
| A last slant seldom needs lengthening | The dashed line crosses at about 1.74 T along the slant, and an ordinary word starts at about 1 T. Even "a" beside a divider passes it by 6 px |
| A second hanging costs little | At most one more for each conjunct, and only for a label with a descender. `LayoutCoordinatedCount` must confirm it |
| Nothing overlaps | Unproved. The generated tests must show it |

## Restrictions

| Restriction | Why thought harmless |
|---|---|
| All gaps of a group are equal before the fit | The five groups measured differ by at most 0.35 T |
| A long conjunction, or one with a descender, widens every gap | No original has one. "young yet jaded" gets a gap of about 4 T |
| The room for descenders above is taken from the font, whatever the words are | It keeps the depth the same for every sentence, and in EB Garamond 1.5 T already covers it |

## What exists today

Checked against `5f587f1`.

- `CoordinationSpacing` derives every depth from `labelTop`, the drop of an
  ordinary slant's word, and from the font's full ascent and descent.
- `Coordination.hungBelow` moves every conjunct's attachment down to the dashed
  line with `UnderDash`. `CoordinationDraw.withUpper` adds each conjunct's slant
  above that point as a second stroke.
- `Appositives.joinerLabel` writes "(and)". `Slants.coordinationBranch` uses it,
  and so does `Complements.attributesFork`: "The road was long, dry, and dusty"
  still prints "(and)", against the owner's ruling of 2026-12-16 that every fork
  uses "x". G3c missed that caller.
- The fidelity check reads a joined slant from its joint, where its two strokes
  meet. Three places use it: `sceneOf` finds a dashed line by two joints on it
  (`fidelity-scene.mjs`), `attached` marks a slant as joined
  (`fidelity-attach.mjs`), and `matchJoined` finds a group's members and counts
  its gaps (`fidelity-match.mjs`). An unbroken last slant has no joint, so a group
  of two is lost entirely.
- `CoordinationChecks.dashedFaults` compares the dashed line with each label's
  full font box. A label standing on the line at the usual gap would fail.

## Rulings

1. (Coordinator) The procedure above is what to build. Three of its choices have no
   measurement behind them, and the owner approves them with the task: equal gaps
   when a conjunction is long or descends, a depth that allows for the font's
   descent, and a slant lengthened to reach the dashed line.
2. (Owner, 2026-12-16) An understood conjunction is "x", on complements' forks
   too. One function writes it for every caller. The appositives' own "(" stays.
3. (Owner to approve: it changes a gate) The fidelity check reads a slant as joined
   to a level stroke if the slant has a joint on it, as today, or if an end of
   the stroke lies on the slant within `touchTolerance`, below the slant's top. One
   function returns the slants joined to a stroke, each once. All three places
   named above use it. A stroke that meets two or
   more slants this way is a dashed line only if at least one of them has a joint
   on it, so a leg between two slants is not taken for one. A join line drawn
   solid is still found, so that F15 reports it. No target, bound or tolerance
   changes.
4. (Owner to approve: a measurement is lost) C12's F14 is no longer measured. The
   "p" of "powers" moves its group 0.36 T to the left. The first slant then stands
   at its least distance from the line's end, 0.70 T, and the last one 1.41 T from
   the divider. That is past the 1.2 T that G4c allows, so the ordinary line
   stands, and there the divider no longer passes the word's first letter, which
   is what F14 needs. In an earlier trial a move to the right put the group 0.45 T
   off center, over A11's limit of 0.4. Both F14 measurements of C08 must stay and
   pass.
5. (Owner to approve: it changes a test's oracle) `Crossing` gains the conjunctions
   layout stands on its line, as it has the slants of its line today. For the
   dashed line and in the bounds and general clearance oracles, a recorded
   conjunction is compared by its ink (`Test.Metrics.inkMetrics`), and with its own
   dashed line by its letters above the base alone. Each record exempts one label,
   matched by text, start and direction, so a second label planted in the same
   place is reported. A test compares the records with the analysis: each group's
   conjunctions, in order, and no other word. Every other label keeps its full
   box, and every other stroke is compared as today.
6. (Coordinator) Drawings without joined modifiers or a compound complement with
   an understood conjunction stay byte for byte. The gallery's compound
   complement has a written "and" and is the control for ruling 2.
7. (Coordinator) `test/fixtures/p2-t05-svg-baseline.json` holds SHA-256 hashes that
   the sandbox may not be able to compute. If so, list the stale entries in the
   handoff. The one assertion on that file in `npm run test` may then stay red, named
   in the handoff as pending. The coordinator refreshes the hashes and reruns it,
   and the step still counts as complete.

## Task review

Codex reviewed `8204861` (2026-12-26, `my4r723u-eehehg`, F1 to F8) and asked for
changes. All are taken up: F1 in ruling 3, F2 in step 3, F3 in ruling 5, F4 in
ruling 4, F5 in steps 1, 2 and 4, F6 in the tests, F7 under the originals, and F8
in the lists of tests and documents.

Codex reviewed the revision, `12f3c0d` (2026-12-27, `my621tpm-og8kkq`, F1 to F9),
and asked for changes. All are taken up: F1 in step 4, F2 in step 3, F3 in the
claims and ruling 4, F4 in ruling 5, F5 and F6 in the tests, F7 in ruling 7, F8
under the task and in the steps, and F9 in the list of tests.

## Tests

Use an odd T somewhere, so that rounding shows. "Exactly" means one unit either way
fails.

| Fact | A counterexample the test must catch |
|---|---|
| The dashed line's center lies exactly e + 1.5 T down, on a heavy line, a light one and under a leg, with a slant of another weight and strokes of odd width | today's depth; e taken from the slant's or the heaviest stroke; the product rounded down |
| With deep descenders it lies exactly at the second depth, for words with and without descenders, and where the line's edge gives D | the first depth kept; one unit more; a depth that depends on the words |
| A label's base lies exactly g above the dashed line's center, and its box is its ink | one unit off; another stroke's gap; the font's full ascent or descent; no descent for "yet" |
| The last conjunct's word, slant and object stand where they would unjoined, for a word and for a phrase, measured from its attachment | the last conjunct hung under the dashed line; its slant split there |
| A last slant too short to reach the dashed line ends at the first step at or below its lower edge; a longer one is unchanged | no lengthening; one step more; every last slant lengthened; the fit or the recorded crossing left with the shorter slant |
| A short last preposition under the second depth reaches the dashed line too, and its object hangs from the lower junction | the phrase left as it was |
| A group that is a subject's last modifier takes the close line, its last word at the lowered start and its other words where they were | the start not passed on; every conjunct lowered |
| Each earlier word starts exactly where today's rule puts it under the new dashed line | one lattice step lower |
| All gaps equal the largest room, exactly, with "x" and "and" | each gap by its own label; any extra width |
| Each of a, b and c decides the gap in a fixed case of its own | each left out in turn; for b, stopping between two separated forbidden intervals |
| "yet" keeps a hair from the "j" of "jaded", measured between their placed boxes | width b left out, shown to leave less than a hair |
| A dependent of the last conjunct keeps a hair from the label, in a case where it decides the gap | b measured against the word alone |
| "yet" keeps a hair from the conjunct before it and from the one after it, when neither is the last | b on one side only; b for the last conjunct only |
| Conjuncts are hung a second time only for a descending label | a count one higher for "and" |
| A label in a gap the fit widens by an odd amount is centered in the extra room, and clear | the label left at its least distance; the half rounded up |
| Labels, slants, words and the dashed line stay clear in generated groups of 2 to 4 conjuncts, with phrases, groups inside a phrase's object, and descending words and conjunctions, each forced and counted; the case of five conjuncts stays. Give the fixed metrics descender boxes for this | a planted overlap of each kind |
| An understood conjunction is "x" on joined modifiers and, separately, on a compound complement ("The road was long, dry, and dusty"); a written one keeps its text | "(and)" from either caller; "x" for every conjunction |
| The check measures a group of two and one of three with an unbroken last slant, and one with every slant split: the members by name, the gap count and every measurement key | the reading of today, with the error it gives; a slant with a joint and an end counted twice; two joints on one slant counted twice |
| A dashed line whose end lies just inside the tolerance of the last slant is read, and just outside is not; nor is one that meets only the slant's extension or only its top | nearness to the endless line; a changed tolerance; the top allowed |
| A leg between two slants is not a dashed line, and a solid join line with an unbroken last slant is still reported by F15 | ruling 3 without its condition on joints; only dashed strokes looked at |
| Finding the line, marking the slants and counting the gaps agree | each of the three put back to joints alone, in turn |
| The oracle passes a recorded conjunction, and reports a second label planted in its exact place, one a unit too low, another group's conjunction and a planted stroke | every label exempt; exemption by place alone |

Existing tests that must change, because they pin today's drawing:
`LayoutCoordinated`, `LayoutCoordinatedSpacing`, `LayoutCoordinatedCrossings` (six
split strokes become five), `LayoutPrintObjects` (C12's distances),
`CoordinatedDrawings` (it finds the first conjunct by its upper stroke's size); the
oracles in `CoordinatedNested`, `CoordinatedContext`, `LayoutCoordinatedDepth` and
`LayoutCoordinatedOracles` that hang every conjunct under the dashed line;
`NotationCoordinated` and `Domain.DiagramLabels` ("(and)"); and the kept drawings,
hashes and gallery files of the nine analyses above. The generator's alphabet
(`LayoutGenerators`) has no descenders and must gain some.

Check these as well, since they pin how joined content settles and what it costs:
`LayoutClosingHeights`, `LayoutCoordinatedCount`, `LayoutRemeasured` and
`LayoutScanBudget`. If a fixture no longer exercises its guarantee, rebuild the
fixture and keep the guarantee. List any other in the
handoff with its reason. Never loosen a bound or delete a case.

## Steps

1. Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes` and
   `readable-functional-code`. Load `gate-integrity` before ruling 3.
2. Do ruling 3 first, with its cases and mutants, then ruling 5.
3. Do ruling 2.
4. Build the spacing, then the hanging, then the drawing, then the lengthened
   slant.
5. Remove the 14 ledger entries. `departures-start.json` stays as it is.
6. Correct the notation reference, the grammar primer (its text and the alt text of
   the coordinated adjectives), the gallery README, the corpus index
   (`docs/corpus/phase-2.md`, C12) and the module headers this makes stale.
   Run `npm run gallery` and `npm run format`.

## Rules

- Do not touch `CoordinationDepth`'s scan, `LineStretch`, the decoder's code or any
  target.
- Run long commands in the foreground with a timeout, or start them in the
  background and wait for the completion notice. Never poll an output file.
- Do not commit or push.

## Done when

- `npm run format` leaves nothing to change, `npm run check` and `npm run test`
  pass, and `npm run test:slow` passes, run once before the handoff.
- `fidelity` reports no finding, and the handoff compares its measurement keys
  before and after. Only the five named above may disappear.
- The handoff lists every changed drawing, each mutant with the assertion that
  caught it, and anything left undone. A step that stops early says so.

The coordinator then checks outside the sandbox, runs CI, and shows the owner
every changed drawing beside today's and beside its original before landing.
