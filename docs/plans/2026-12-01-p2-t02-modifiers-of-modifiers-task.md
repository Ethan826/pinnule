# P2-T02: modifiers of modifiers

## Task

The second tranche of Phase 2 (`docs/plans/2026-12-01-phase-2-plan.md`;
design `docs/plans/2026-12-01-phase-2-design.md`). P2-T01 gave the
format and AST v2 for Phase 1's constructs, with a modifier always one
word. This tranche lets an adverb modify an adjective or another adverb,
to any depth, end to end: format, AST, notation, layout, skill, primer,
gallery and the first corpus sentences.

### Owner rulings for this task (do not reopen)

1. **Format.** A `word` (P2-T01 ruling 1) may now be an object:
   `{ "word": string, "modifiers"?: [{ "adverb": word }] }`, under
   `adjective` and under `adverb` only. A string stays the short form
   for a word with no modifiers. `article` and an attributive `noun`
   take no modifiers in this tranche: a `word` object under them fails
   with its path and "not supported yet (Phase 2)". The P2-T01
   "not supported yet" failure for a `word` object goes away for
   `adjective` and `adverb`.
2. **AST.** `AdjectivePhrase { word ∷ String, modifiers ∷ Array
   AdverbPhrase }` and `AdverbPhrase { word ∷ String, modifiers ∷ Array
   AdverbPhrase }`, as in the design; `NounModifier`'s `Adjective` and
   `VerbModifier`'s `Adverb` carry them. Docstrings as P2-T01 ruling 6.
3. **The drawing** (notation reference 2.7, corrected 2026-12-01 from HL
   p. 28 and Key p. 68; see the reference): a modifier's own modifier
   hangs on a slant parallel to its principal's slant, on the
   principal's **lower-left** side, joined to it by a short horizontal
   **leg** that leaves the principal's slant partway down and runs
   **left**. The dependent's word reads along its own slant on that
   slant's upper-right side, between the two slants; the principal's
   word stays where it is. The same rule applies at every depth ("still"
   under "more" under "rapidly"), and to several modifiers of one
   principal, each with its own leg, lower down the principal in order.
   Line roles: the leg and the dependent slant take the principal's
   role.
4. **Where the leg leaves the principal and how long it is.** Derived,
   not chosen by eye, from the clearances layout already keeps:
   - its length makes the perpendicular distance between the two
     parallel slants, 4/5 of the leg's length, at least the text gap
     plus the dependent word's ascent plus half the principal's stroke
     width plus em / 16, so the dependent's word clears the principal's
     stroke by the same hair as text clears a line (T04b ruling 1),
     rounded up so every point stays whole;
   - it leaves the principal at the least depth at which the leg, the
     dependent slant and the dependent's word all clear the line the
     principal hangs from by at least `hangGap` (T04b ruling 2);
   - a second leg on the same principal leaves it below the first
     dependent's whole extent, packed by Kennedy's fit;
   - no overhang past the dependent slant's start (the Key draws almost
     none).
   Any constant this needs is a fraction of the em. Show the owner
   previews of C01 and C03 before the values are final (design, "Left to
   the builder").
5. **Siblings with dependents pack by their extents.** A slot whose
   slants have no dependents keeps today's spacing path exactly: each
   slant `attachmentSpacing` after the previous one (extent packing with
   the slot gap would widen "The cold November rain" from 2,612 to
   3,712 units, so it is not applied there). Where a slant, or any slant
   before it in the slot, has dependents, the slant is placed at the
   larger of `attachmentSpacing` after the previous slant and Kennedy's
   fit of its whole extent (slant, word, legs and dependents) after the
   merged extent of the slants before it, with a gap of em / 16, the
   hair text keeps from strokes (T04b ruling 1). A dependent hangs on its
   principal's lower-left, toward the previous sibling, which is what
   this rule makes room for.
6. **Corpus.** C01 to C04 (`docs/corpus/phase-2.md`; scan-checked
   2026-12-01) as reference analyses in
   `docs/corpus/phase-2/<ID>.json`, format 2; the source and scan page
   stay in `docs/corpus/phase-2.md`, whose IDs the test checks against
   the files (every file listed there, every listed row of this tranche
   present). The test decodes, validates
   and renders each with EB Garamond, runs the clearance oracle on it,
   and writes the drawing to `.build/corpus/` for the owner.
7. **Skill, primer, gallery.** The skill's format guide and examples
   gain the construct, with two new required examples in every document
   set the gate checks: `adverb-of-adjective` (shows an adjective with
   an adverb modifier) and `adverb-of-adverb` (shows an adverb with an
   adverb modifier); the skill's decline list drops "modifiers of
   modifiers". The primer gains the term. The gallery gains both
   entries, drawn from C02 and C01.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| C01 to C04 decode to the analyses the tests build by hand, validate, render, and pass the clearance oracle in EB Garamond. | Rendering without the oracle. |
| C01's drawing: "very"'s slant is parallel to "quietly"'s, on its lower-left, joined by one horizontal leg to the left; worked coordinates in the test. | A dependent slant offset to the right (the reference's old reading). |
| C03, three levels: "still" hangs from "more", "more" from "rapidly", each by its own leg, every pair of words and strokes clear. | Only two levels tested. |
| The leg's length is the least that meets ruling 4's margin, tested directly against that margin: with the chosen length, the perpendicular distance from the dependent word's text box to the principal stroke's edge is at least em / 16, and with one unit less it is not (worked values in the test). The clearance oracle stays a separate collision check. | A length chosen by eye; minimality inferred from the crossing oracle, which cannot see the margin. |
| Sibling packing (ruling 5): a slant with a dependent after a plain slant, and a plain slant after a slant with a dependent: each clears the other's extent; a slot with no dependents is spaced exactly as before, and every Phase 1 gallery SVG and preview stays byte-identical. | Spacing by `attachmentSpacing` alone; extent packing applied to every slot. |
| Generated analyses with modifier chains up to depth four and up to three modifiers per principal, both metrics, pass bounds and clearance. | Depth one only. |
| Format failures with paths: a `word` object under `article`; a `noun` modifier inside an adverb's `modifiers`; an empty `word` object. | A generic message. |
| The examples gate requires the two new names in every set and checks each shows its construct; a set missing one fails naming it. | Names checked by count. |
| Every new test shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `purescript-gotchas`,
   `purescript-rows-and-newtypes`, `readable-functional-code`,
   `decision-core-architecture`, `test-first`, `compose-published-primitives`
   and `gate-integrity` before writing code. Do not edit `AGENTS.md`,
   `CLAUDE.md`, anything under `.claude/` or `.agents/`, `tools/`,
   `.githooks/`, `.github/`, `web/`, `assets/`, `docs/plans/`,
   `docs/research/`, `docs/corpus/phase-2.md`, or any gate in `scripts/` other than the examples
   gate's files (`examples.mjs`, `examples-markdown.mjs`,
   `examples.test.mjs`); you may add a corpus test.
2. Read the design (sections "The grammar AST", "Layout"), notation
   reference 2.6 and 2.7 (with its 2026-12-01 correction), P2-T01's task
   file, `Features.Layout`, `Features.Layout.Slot`,
   `Features.Layout.Slant`, `Domain.Extent` and the clearance oracle.
3. Work test-first.
4. No new packages.
5. Run `npm run check`, `npm run test` and `npm run denylist`. All three
   must pass, and `npm run test` must leave the corpus drawings in
   `.build/corpus/` and the previews in `.build/previews/`.

### Rules

- Pure and total in `Domain`, `Features` and `Format`.
- No sentence-specific coordinates or special cases in layout.
- Every spacing value is derived from existing settings or is a
  fraction of the em.
- No lint-disable comments, no warnings, no change to a gate other than
  the examples gate as ruling 7 says. If a gate blocks you, stop and
  report the line and the rule.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: each file changed, every command
  run with its result (repeated runs grouped with counts; each failing
  run's cause; each denied command's text), each mutant made and
  reverted, and anything you could not do. Each correction round's
  handoff restates that list, updated.
