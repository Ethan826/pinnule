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
the 72 closest. The implementer needs no scan.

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

1. **Today's line.** Solve the line as today.
2. **Where the close line applies.** The line's first part is a plain slot with
   no appositive and at least one modifier, and a subject divider follows it.
   Every other line keeps today's.
3. **The close line.** Measure the first slot again with its last branch's word
   starting no higher than a fixed point: 0.2 T past the divider's lower end,
   taken for a slant 1.2 T away, which is about 1.4 T along. The ordinary start,
   and every clearance that lowers it, still applies. If the last branch joins
   several modifiers, this holds for its last conjunct.
4. **The close bound.** Between the first slot and that divider, replace the fit
   by bands with one exact bound. It is the least distance at which the last slant
   stands at least 0.95 T before the divider, and every shape of the slot keeps
   a hair from the divider's stroke (`Descenders.forbiddenShifts` and
   `leastClear`). Every other bound stays. Solve the line again.
5. **The choice.** Take the close line only if its last slant ends no more than
   1.2 T from the divider and its line is shorter than today's.
6. **The nearer side.** A group that cannot hang exactly centered takes the
   nearest clear position on either side of center, the right one if both are
   as near. This replaces `clearShift` in `ObjectCenter.relativeShift`.

## Claims, and what backs them

| Claim | Backing |
|---|---|
| At any distance from 0.95 to 1.2 T the lowered word clears the divider | Geometry: a nearer divider's end lies higher along the slant than the one at 1.2 T, for which the start leaves 0.2 T. A generated test must confirm it |
| No limit in the fidelity check changes | The trial's run: no finding but the one below |
| C22's "lay" no longer needs its approved exception (A11) | The same run |
| With G4b's trial on top, C12 has no departure left | A run of both trials together |
| Solving twice ends and costs at most twice the time | By construction: there is no loop. Nested clauses double at each level, so the slow tier's time limits must still pass |

In the trial, 19 of 104 drawings change. The close line changes C04, C05, C08, C23,
D14, H01, H03, H09, and in the gallery adverb-of-preposition, attributive-noun,
compound-appositive and nested-phrase. The nearer side changes C10, C15, C22 and S03,
part of C04, C05 and H09, and in the gallery appositive, nested-possessive and
shared-modifier. `g4c.png`, in the same folder as `divider.py`, sets nine of them
beside today's, six with their originals. Any other changed drawing needs a reason in
the handoff.

## Restrictions

| Restriction | Why |
|---|---|
| A slant between 1.2 T and about 2.6 T from the divider never occurs | The print has them. Allowing them needs a word start that depends on the solved line, or a fit by ink; F14's limits also stop at about 1.2 T |
| Compound subjects and subjects with an appositive keep today's line | Not needed by any sentence here; the print has a few (*Key* p. 47) |
| Only the subject divider counts | F14 states no other |

## Rulings

1. (Coordinator) The procedure above is what to build.
2. (Coordinator) C22's ledger entry for "lay" goes. No entry is added and no
   target changes.
3. (Coordinator) `Support` gains the lowered start as a case of its own, so that
   no caller passes a bare length.

## Tests

| Fact | A counterexample the test must catch |
|---|---|
| A crowded subject takes the close line, at the exact distance and start | today's line |
| An uncrowded one keeps today's line byte for byte | the close line taken always |
| A close line whose slant ends past 1.2 T is refused | the limit left out |
| The word's box keeps a hair from the divider at 0.95 T, 1.2 T and between, in generated lines | the lowered start left out |
| A phrase as the last modifier keeps its object clear of the divider and of the next slot | the exact bound put in place of the other bounds too |
| A subject inside a relative clause is treated the same, on its light line | the main line's edge used for every line |
| The group moves left when left is nearer, right when right is nearer, and right when both are as near | today's shift; the tie reversed |
| Nothing overlaps in generated lines, by the existing oracles unchanged | any one bound of step 4 left out |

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
