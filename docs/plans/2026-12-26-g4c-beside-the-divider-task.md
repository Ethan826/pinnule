# G4c: a subject's last modifier beside the divider

Draft, 2026-12-26, not yet approved by the owner. The owner chose on 2026-12-26
to do this before joined modifiers (G4b), which cannot land without it. It holds
the procedure and the task. Roles, by the owner's word of the same day: Claude
implements and makes the corrections; Codex reviews first and holds the gate.

T is a tall letter (`Style.tallLetterOf`) and a hair is 1/16 em. "Along" means
along a slant, from the lower edge of its line. A slant's distance from the
divider runs level, from where it meets the line to the divider's center.

## Task

Pinnule keeps the whole word of a subject's last modifier to the left of the
divider in every band they share. So the slant stands about 2.6 T before the
divider, and since the modifiers hang centered, the line grows on both sides.
The print tucks the slant close beside the divider and starts its word just past
the divider's lower end. Allow that where it shortens the line.

Separately, a group of modifiers that must move off center to clear a descender
always moves right. Let it move to the nearer side.

## The originals

`divider.py` (in `~/Desktop/pinnule-state/geometry-design/g4/`) measured the
slant before each of 347 subject dividers in the *Key*. The coordinator viewed
72 of the closest. The implementer needs no scan.

| Distance of the slant | Slants | Where its word starts, median (10th to 90th percentile) |
|---|---|---|
| 0.75 to 1.00 T | 9 | 1.39 T (1.27 to 1.50) |
| 1.00 to 1.25 | 18 | 1.44 (1.26 to 1.68) |
| 1.25 to 1.50 | 13 | 1.48 (1.40 to 1.73) |
| 1.50 to 1.75 | 11 | 1.52 (0.97 to 1.74) |
| 1.75 to 2.00 | 22 | 1.27 (0.91 to 1.67) |
| 2.50 to 2.75 | 21 | 1.00 (0.87 to 1.52) |

Starts of 2 T or more, which are mostly prepositions, are left out of the table.
Examples: *Key* p. 42 s. 5 "morning", s. 6 "timely", s. 11 "dangerous", s. 15
"equinoctial"; p. 44 s. 11 "standing".

## The procedure

1. **The ordinary line.** Solve the line as today, with step 6's centering.
2. **Where the close line applies.** The line's first part is a plain slot with
   at least one modifier, no appositive, and no relative clause anywhere in it,
   and a subject divider follows it. Every other line is the ordinary one.
3. **The lowered start.** Let d be the level distance from the last attachment to
   the divider's center, both on the line's center. Let e be half the line's own
   stroke, so e differs on a light line, and y = e + the settings' drop of the
   subject divider. With the modifier slope's run r, fall f and length l, the
   divider's lower end lies (r d + f y) / l - e l / f along the slant. The start is
   that value at d = 1.2 T, plus 0.2 T, computed in one fraction and rounded up. It
   is a floor for the word's advance origin, beside the ordinary start and the
   descender clearances, which all still hold. Dependents' legs drop as they do
   today. Measure the first slot again with this floor on its last branch alone.
   A group of joined modifiers ignores the floor until G4b, since its words
   already start lower.
4. **The close bound.** For the first slot and that divider alone, replace the
   occupied-band part of the bound (`fit`). Rays, shelves, the raised floor and
   word padding keep their parts, and so does every other pair. The new part is
   the least d of at least 0.95 T, rounded up, at which every shape of the slot
   keeps a hair from the divider's stroke (`Descenders.forbiddenShifts` and
   `leastClear`). Solve the line again. The other parts' measurements are reused.
5. **The check and the choice.** The solver may move the divider past the least
   clear distance and back into a forbidden interval. So take the close line only
   if all of these hold, and the ordinary line otherwise:
   - the slot's measurement and the solve succeeded;
   - the solved d lies in none of step 4's forbidden intervals;
   - d is at most 1.2 T, rounded down;
   - the line is strictly shorter than the ordinary one.
6. **The nearer side.** A group that cannot hang centered takes the nearest clear
   whole position on either side, the right one if both are as near. Nearness is
   measured in half units from the exact midpoint, before any rounding. This
   replaces `clearShift` in `ObjectCenter.relativeShift`, for a line's slots and
   for a phrase's object alike.

## Claims, and what backs them

| Claim | Backing |
|---|---|
| At any distance from 0.95 to 1.2 T the lowered word clears the divider | Geometry: a nearer divider's end lies higher along the slant than the one at 1.2 T, for which the start leaves 0.2 T. A generated test must confirm it |
| No limit or script in the fidelity check changes, and no measurement is lost | The trial's run: 816 measurements against 814. The two new ones are F14 on C08's "Suspension", and both pass (0.501 and 0.384). No finding but the one below |
| C22's "lay" no longer needs its approved exception (A11) | The same run |
| With G4b's trial on top, C12 has no departure left | A run of both trials together |
| The second solve cannot multiply through nested clauses | By construction: a slot that holds a clause is never measured a second time, so each slot is measured at most twice for its own line. A test must count it |

The trial lacks step 5's check on forbidden intervals and the exclusion of subjects
with a clause. It rendered the 104 analyses that draw in `docs/corpus/phase-2`,
`phase-3` and `held-out` and `docs/gallery`, and 19 drawings changed. The close line changes C04, C05, C08, C23,
D14, H01, H03, H09, and in the gallery adverb-of-preposition, attributive-noun,
compound-appositive and nested-phrase. The nearer side changes C10, C15, C22 and S03,
part of C04, C05 and H09, and in the gallery appositive, nested-possessive and
shared-modifier. `g4c.png`, in the same folder as `divider.py`, sets nine of them
beside today's, six with their originals. Any other changed drawing needs a reason in
the handoff.

## Task review

Codex reviewed `d57c763` (2026-12-26, `F1` to `F11`, one blocker) and asked for
changes. All are taken up in this revision. The coordinator holds the sheet of
originals (F1) and sends it to the owner; the implementer does not need it.

## Restrictions

| Restriction | Why |
|---|---|
| A slant between 1.2 T and about 2.6 T from the divider never occurs | The print has them. Allowing them needs a word start that depends on the solved line, or a fit by ink; F14's limits also stop at about 1.2 T |
| Compound subjects, and subjects with an appositive or a relative clause, keep the ordinary line | No sentence here needs them; the print has a few (*Key* p. 47). The clause is left out to bound the work |
| Only the subject divider counts | F14 states no other |

## Rulings

1. (Owner to approve) The close line: 0.95 to 1.2 T, the fixed start, and the
   subjects left out.
2. (Owner to approve) A group moves to the nearer side. This supersedes G2c ruling
   4 and G2d ruling 5, by which it always moved right.
3. (Coordinator) C22's ledger entry for "lay" goes. No entry is added, and no
   target or script changes.
4. (Coordinator) C08 is F14's witness. The handoff compares the check's measurement
   keys before and after; a key that disappears is a finding.
5. (Coordinator) `Support` gains the lowered start as a case of its own, so that
   no caller passes a bare length.
6. (Coordinator) C12's F14 departure stays until G4b.

## Tests

| Fact | A counterexample the test must catch |
|---|---|
| A crowded subject takes the close line at the exact distance and start | today's line; either value one unit off |
| Equal widths keep the ordinary line, on a fixture valid in every other way | `<` changed to `<=` |
| The greatest whole d within 1.2 T is taken and the next is refused, on lines otherwise valid and shorter | the limit left out or moved by one unit |
| A solved d inside a forbidden interval gives the ordinary line | step 5's check left out |
| A close slot that fails to measure gives the ordinary line | the failure passed on |
| The word's polygon keeps a hair from the divider at both ends of the window and between, by an independent polygon test, with two metrics and two line weights | a start or a clearance one unit short |
| A last phrase's object clears the next slot | that pair's bound left out |
| Rays, shelves and the raised floor still hold for the changed pair | each part left out in turn |
| A subject inside a relative clause uses its light line's edge | the heavy line's edge |
| A forked subject, an appositive, a subject with a clause and another divider keep the ordinary line | each exclusion left out in turn |
| Only the last branch is lowered | every branch lowered |
| The group moves to the nearer side for a slot and a phrase's object; it stays when centered and clear; ties go right; a half-unit midpoint picks the truly nearer side | always right; always left; one unit too far; ties left; the midpoint rounded first |
| C08 has both F14 measurements and both pass | the close line switched off |
| Slot measurements for a subject nested three deep stay within a fixed count | the exclusion of clauses left out |

Existing tests known to pin what changes: `LayoutDescenders` ("xg", width 5699;
check its other displacement cases), `Test.Corpus` (C04, C05, C08),
`Test.CorpusPlain` (S03), `Test.KeptDrawings` (D14; work its fixed-metric result
out independently), and the hashes in `test/fixtures/p2-t05-svg-baseline.json`,
which the gallery writer does not refresh. Check `LayoutComposition`'s
subject-slant and `LayoutCenteredExtensions`' deep-phrase widths. Update only the
affected values. Keep every clearance assertion, path and count.

List in the handoff each existing test that changes because it pins a drawing
this alters, with its reason. Never loosen a bound or delete a case.

## Steps

1. Load `test-first`, `purescript-gotchas`, `purescript-rows-and-newtypes` and
   `readable-functional-code`. Load `gate-integrity` only if you touch a gate.
2. Build step 6 of the procedure and its tests, then steps 1 to 5.
3. Remove C22's entry. `departures-start.json` stays as it is.
4. Correct the notation reference and the module headers this makes stale. Run
   `npm run gallery` and `npm run format`.

## Rules

- `Line.purs` and `LineStretch.purs` must stay under 250 lines: put the close
  line in a module of its own.
- Do not touch the integer program, any target or any script.
- Run long commands in the foreground with a timeout, or start them in the
  background and wait for the completion notice. Never poll an output file.
- Do not commit or push.

## Done when

- `npm run format` leaves nothing to change, `npm run check` and `npm run test`
  pass, and `npm run test:slow` passes, run once before the handoff.
- The fidelity check reports no finding.
- The handoff lists every changed drawing, each mutant with the assertion that
  caught it, and anything left undone.

The coordinator then checks outside the sandbox, runs CI, and shows the owner
every changed drawing beside today's and beside its original before landing.
