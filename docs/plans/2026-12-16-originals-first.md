# Originals first: a correction to how Pinnule decides what to draw

Approved by the owner, 2026-12-16 ("Yes."), starting with steps 1 and 2,
which measure and compare and change no code. Each later step that changes
drawings, rules or gates comes back to the owner first.

## Progress

- 2026-12-16: steps 1 and 2 done
  (`docs/research/2026-12-16-print-proportions.md`).
- 2026-12-16: step 3 decided by the owner: the *Key* is the model where
  the books differ, and all nine arrangement differences (A1 to A9) are
  to be fixed. The owner's earlier choices stand.
- 2026-12-16: step 6 done early, at the owner's request: the rules are in
  `AGENTS.md`, and `compose-published-primitives` v2.3.0 treats
  established forms as prior art. The vendored skills were refreshed
  together to that release, since the manifest pins one commit.
- Next: a design for the corrected geometry, with the originals beside
  each proposed drawing, for the owner's approval.

## What went wrong

Reed and Kellogg's printed diagrams are the prior art for how a diagram
looks. Pinnule used them for which parts a diagram has and how the parts
relate. It did not use them for shape: slopes, heights, clearances and
where lines join were chosen here.

Found on 2026-12-16 by the owner's eye, then measured on the scans:

| What | Printed | Pinnule | Where Pinnule's came from |
|---|---|---|---|
| Slope of slants and connectors | *Key*: 58.5 to 60.5 degrees; *Higher Lessons* p. 103: about 64 | 53.13 degrees | T03 ruling 1, for exact arithmetic |
| Object tick, against a tall letter | about 0.8 of its height | about 1.3 | T04 setting, 7/8 em; no scan cited |
| Where the connector meets an object relative | before the word (*Key* pp. 38, 75, 77, 79, 105) | at the line's end, after it | Phase 3 port rule, from one page (HL p. 103) that shows another case |
| Gap between connector and object tick, at the tick's top | 10 to 21 px, where a tall letter is about 31 px | not yet measured | no rule taken from print |
| A connector with something in its way | bends (*Key* pp. 94, 97) | the antecedent's line is lengthened | P3-T02c, invented |

## Why the process allowed it

1. **The prior-art rule covered algorithms only.**
   `compose-published-primitives` asks for the source of each algorithm
   and says a system's surface "may be original". In Pinnule the surface
   is the published thing.
2. **Labeling an invention was enough.** `AGENTS.md` says to name a
   layout rule's source "or say it has none". Fifteen of the 74 modules
   in `src/Features/Layout` say they have none. The skill's other half
   (offer the standard alternative, show the need, get approval) was not
   applied to them as drawings.
3. **Approvals were asked for without the original in view.** The owner
   saw Pinnule's options beside each other, not beside the print.
4. **The tests compare Pinnule with Pinnule.** Pinned drawings, generated
   sets and oracles show that a drawing is consistent and free of
   crossings. None can show that it looks like the original.
5. **"No example found" was accepted from a text search** of scans whose
   diagrams a text search reads badly.

## Proposed rules

1. **The print decides.** Every visible choice (slope, length, weight,
   gap, joining point, arrangement) cites a page and sentence, or a
   measurement in the specification below. Spacing may be tighter than
   the print; arrangement may not differ.
2. **No source means stop.** A rule with no original is not built. The
   owner is shown the nearest originals and chooses: refuse the input, or
   approve a named extension. Saying "no published source" no longer
   suffices.
3. **Originals beside proposals.** Every task that changes a drawing
   opens with crops of the originals next to the proposed drawing. Every
   preview sent to the owner includes them.
4. **Looking, not searching.** A claim that no original exists names the
   pages viewed.
5. **Exact arithmetic serves the look.** Where the two conflict, find
   another exact representation; do not change the drawing.

## Proposed work, in order

1. **Measure the print.** A specification of proportions from both books,
   each with its pages, sample count and spread: slope, ticks, weights,
   dashes, word gaps, fork shape, pedestals, joining points, clearances.
   Where the books differ, the owner picks the model.
2. **Audit.** Every published drawing and each of the 15 modules set
   beside its original: matches, differs, or no original.
3. **Owner decides** each difference. Deliberate ones (words on the line,
   configured fonts) are recorded as such.
4. **A fidelity check.** Reproduce a set of printed diagrams and compare
   slopes, proportions, joining points and arrangement with numbers taken
   from the scans, not from Pinnule. It comes with cases it must fail.
5. **Fix the foundation** (slope, ticks, clearances), then relative
   clauses. A slope of 60 degrees needs a new exact representation: 67
   files mention the current one. That design gets its own review.
6. **Rules into `AGENTS.md`**, and a proposal for the source copy of
   `compose-published-primitives`: where a system reproduces an
   established form, the form is prior art too.

P3-T02d stays unlanded, and P3-T02e and later drawing tasks wait, until
step 5. P3-T02c's lengthened line is already published and is corrected
there.
