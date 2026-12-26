# G4b: joined modifiers as the print draws them

Draft, 2026-12-26, not yet approved by the owner. It holds the procedure and
the task. Roles, by the owner's word of 2026-12-26: Claude implements and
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

G4 has three more parts, which this task leaves alone:

- G4c: a last modifier close beside the subject divider, its word under the
  divider's end (F14).
- G4d: an earlier phrase passing under a later one, so that the main line need
  not grow (C14, C15, H10).
- A correlative on joined modifiers. The decoder refuses it because "no printed
  diagram shows" one. *Key* p. 104 prints "both great and small".

## The originals

The design cites five diagrams. A search of the 112 scanned pages of the *Key*
for level dashed lines, each hit viewed by eye, found 44 joined groups on
pp. 10, 17, 22 to 24, 26, 33, 37, 38, 44 to 47, 53, 57 to 60, 62, 66, 67, 71, 74,
83, 85 to 88, 94, 102, 104 and 112. A group whose dashes the scan breaks up could
have been missed. The implementer needs no scan.

| Fact | Evidence |
|---|---|
| The dashed line runs from the first slant to the last and no further | all 44 |
| It stands about 1.5 T under the line's lower edge | 39 measured: median 1.53, 10th to 90th percentile 1.24 to 1.74 |
| Each conjunction stands on the dashed line, in its own gap | all but p. 66 ("to go", "to throw", "to drown"), which has none |
| An understood conjunction is "x" | pp. 33, 38, 44, 46, 60, 62, 71 |
| Gaps in a group are about equal, whatever the conjunction | four groups with two measured gaps: 3.25 and 3.13, 3.13 and 3.48, 2.87 and 3.19, 3.32 and 3.25 T |
| Slants stand about 3.25 T apart | 23 gaps: 2.87 to 4.26. A few groups of phrases are wider |
| Every word but the last starts below the dashed line | all 44 |
| The last word starts where it would if it were not joined | 43 of 44 by eye (p. 71's last slant holds an understood "x" far down it); ordinary words mostly 0.8 to 1.5 T along the slant, about 2.0 to 2.3 beside a divider, prepositions mostly 1.7 to 2.6 |

## The procedure

1. **Depth.** The dashed line's center lies 1.5 T below the lower edge of the
   line the group hangs from, rounded up. It lies lower only if a tall letter
   standing on it would come within a hair of the descenders of the words on the
   line above.
2. **Labels.** Each conjunction stands on the dashed line with the gap every
   level word keeps (3/32 em above the stroke's edge). It is measured by its
   ink, as a fork's label is (`ForkWritten.labelOf`): a tall letter up, its own
   descenders down. An understood conjunction is "x".
3. **Gaps.** A gap's room is the greatest of three widths:
   - what lets the label's ink keep a hair from both slants' strokes;
   - what lets the label's ink keep a hair from the descenders of the next
     conjunct's word, which reach back across that conjunct's slant;
   - `spacingBetween`, the least distance between two neighboring slants.

   Every gap of a group gets the largest room any of its gaps needs. Kennedy's
   fit may still widen one gap, as today, where the conjuncts' own content needs
   it.
4. **Conjuncts.** Each but the last hangs as today from the point where its
   slant meets the lattice at or below the dashed line. The last hangs from the
   line itself, exactly as it would unjoined. Its slant is one stroke.
5. **The rest is today's.** Conjuncts are placed from the last to the first, and
   a phrase hangs as high as it stands clear (`CoordinationDepth`). The dashed
   line is recorded as crossing its own conjuncts' slants alone.

## Claims, and what backs them

| Claim | Backing |
|---|---|
| The drawing matches the print's arrangement | A trial build of steps 1, 2 and 4 and most of 3, beside six originals (`~/Desktop/pinnule-state/geometry-design/g4/trial.png`) |
| All 14 ledger entries go: C12 (F14, F15, F17, F20, F21), C13 and C14 | `scripts/fidelity.mjs` on the trial |
| C12's F14 entry goes without being fixed | The last slant stands 2.6 T before the divider, so the check makes no F14 measurement. G4c owes the fix |
| The middle rule of step 3 is needed | In the trial, which lacks it, the "j" of "The young yet jaded jury slept" comes close to "yet" |
| Nothing overlaps | Unproved. The generated tests must show it |

## Restrictions

| Restriction | Why thought harmless |
|---|---|
| All gaps of a group are equal before the fit | The four groups measured differ by at most 0.35 T |
| A long conjunction widens every gap | No original has one |
| The room for descenders above is taken from the font, whatever the words are | It keeps the depth the same for every sentence, and in EB Garamond 1.5 T already covers it |

## What exists today

Checked against `a23c8e5`.

- `CoordinationSpacing` derives every depth from `labelTop`, the drop of an
  ordinary slant's word, and from the font's full ascent and descent.
- `Coordination.hungBelow` moves every conjunct's attachment down to the dashed
  line with `UnderDash`. `CoordinationDraw.withUpper` adds each conjunct's slant
  above that point as a second stroke.
- `Appositives.joinerLabel` writes "(and)". `Slants.coordinationBranch` uses it,
  and so does `Complements.attributesFork`: "The road was long, dry, and dusty"
  still prints "(and)", against the owner's ruling of 2026-12-16 that every fork
  uses "x". G3c missed that caller.
- `scripts/fidelity-attach.mjs` counts a slant as joined only if one of its
  strokes ends where the dashed line is. An unbroken last slant fails this.

## Rulings

1. (Coordinator) The procedure above is what to build.
2. (Owner, 2026-12-16) An understood conjunction is "x", on complements' forks
   too. One function writes it for every caller.
3. (Owner to approve: it changes a gate) In the fidelity check a slant is also
   joined if an end of the dashed line lies on it within `touchTolerance`. The
   recognition by a break stays. No target, bound or tolerance changes.
4. (Coordinator) No F14 target changes. The C12 F14 entry is removed because the
   check asks for it, and G4c's task will add a sentence where F14 is measured.
5. (Coordinator) Drawings without joined modifiers or a compound complement with
   an understood conjunction stay byte for byte.

## Tests

| Fact | A counterexample the test must catch |
|---|---|
| The dashed line's center is 1.5 T under the line's lower edge, on a heavy and on a light line | today's depth; 1.5 T from the line's center |
| It moves down when the font's descenders need it, and by no more | a font record with deep descenders and the depth fixed at 1.5 T |
| The last conjunct's word, slant and object stand where they would unjoined | the last conjunct hung under the dash |
| Each other word clears the dashed line's stroke | a word started as an ordinary one |
| All gaps are equal for "x" and "and" with short words | each gap by its own label |
| A label keeps a hair from the next word's descenders ("yet", "jaded") | the second width of step 3 left out |
| Labels, slants, words and the dashed line stay clear in generated groups of 2 to 4 conjuncts, with phrases, nested groups and descending conjunctions | step 3 with any one of its widths left out |
| An understood conjunction is "x" on joined modifiers and on a compound complement | "(and)" |
| The check reads an unbroken last slant as joined | the reading of today |
| The check does not read a slant as joined when the dashed line stops short of it by more than the tolerance | a reading by nearness alone |

Existing tests that must change, because they pin today's drawing:
`LayoutCoordinatedSpacing`; the oracles in `CoordinatedNested`,
`CoordinatedContext`, `LayoutCoordinatedDepth` and `LayoutCoordinatedOracles`
that hang every conjunct under the dash; `NotationCoordinated`; and the kept
drawings, hashes and gallery files of C12 to C15, H06, H10 and the three
coordinated gallery examples. List any other in the handoff with its reason.
Never loosen a bound or delete a case.

## Steps

1. Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes` and
   `readable-functional-code`. Load `gate-integrity` before ruling 3.
2. Do ruling 3 first, with its two cases and its mutant.
3. Do ruling 2.
4. Build the spacing, then the hanging, then the drawing.
5. Remove the 14 ledger entries. `departures-start.json` stays as it is.
6. Correct the notation reference and the module headers this makes stale. Run
   `npm run gallery` and `npm run format`.

## Rules

- Do not touch `CoordinationDepth`'s scan, `LineStretch`, the decoder or any
  target.
- Run long commands in the foreground with a timeout, or start them in the
  background and wait for the completion notice. Never poll an output file.
- Do not commit or push.

## Done when

- `npm run format` leaves nothing to change, `npm run check` and `npm run test`
  pass, and `npm run test:slow` passes, run once before the handoff.
- `fidelity` reports no finding for C12, C13 or C14.
- The handoff lists every changed drawing, each mutant with the assertion that
  caught it, and anything left undone. A step that stops early says so.

The coordinator then checks outside the sandbox, runs CI, and shows the owner
every changed drawing beside today's and beside its original before landing.
