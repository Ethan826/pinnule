# P2-T03: prepositional phrases

## Task

The third tranche of Phase 2 (`docs/plans/2026-12-01-phase-2-plan.md`;
design `docs/plans/2026-12-01-phase-2-design.md`). P2-T02 lets a modifier
carry its own modifiers, drawn on a parallel slant joined by a leg. This
tranche adds prepositional phrases on nouns and on verbs, nested to any
supported depth, with an adverb modifying the whole phrase ("only in the
atmosphere") or the preposition alone ("just below the Falls"), end to
end: format, AST, notation, layout, skill, primer, gallery and corpus
rows C05 to C09.

### Owner rulings for this task (do not reopen)

1. **Format.** `nounModifier` and `verbModifier` gain
   `{ "phrase": phrase }` with

   ```text
   phrase { "preposition": word,        a word may carry adverb modifiers
            "object": nounPhrase,       the object's own modifiers and
                                        phrases nest as usual
            "modifiers"?: [{ "adverb": word }] }   modifiers of the phrase
   ```

   A `word` object under `preposition` takes `adverb` modifiers only
   ("just"). The object is a `nounPhrase` in this tranche (`conjuncts`
   under `object` stays "not supported yet (Phase 2)" until P2-T04).
   Nesting counts toward the depth limit of 32 (P2-T02 ruling R5): each
   phrase inside a phrase's object counts one level.
2. **AST.** `PrepPhrase { preposition ∷ { word ∷ String, modifiers ∷
   Array AdverbPhrase }, object ∷ NounPhrase, phraseModifiers ∷ Array
   AdverbPhrase }`, as the design names them; `NounModifier` and
   `VerbModifier` gain `Prepositional PrepPhrase`. Docstrings as P2-T01
   ruling 6.
3. **The drawing** (notation reference 2.8 and 2.7; scan-checked
   2026-12-01, HL pp. 32 and 33):
   - the phrase hangs from the word it modifies on a slant carrying the
     preposition, like any modifier's slant, in the order given among
     that word's modifiers;
   - the object stands on a horizontal leaving the slant at the
     **junction**, to the right; the horizontal is the same slot fragment
     a baseline uses, so the object's words sit on it and its modifiers
     and phrases hang under it. The junction is not the slant's present
     endpoint (with EB Garamond that would put the "upon" and "rapidity"
     text boxes over each other in C05). It is the first legal slant step
     (a whole step along (3, 4), so 4 units vertically on the lattice)
     at which the preposition's word box, the slant and the object slot's
     whole measured extent above its line (its words and anything
     standing on it) clear one another by their margins: text from
     strokes by em / 16 as in T04b and P2-T02, the object's words from
     the preposition's word box by em / 16;
   - the preposition's slant runs on past the junction, below the
     horizontal (the printed overshoot), by a fraction of the em;
   - an adverb modifying the preposition alone hangs from the
     preposition's slant exactly as P2-T02 hangs a modifier of a modifier
     (parallel slant, leg to the left);
   - an adverb modifying the whole phrase hangs below the junction of the
     slant and the horizontal, on a slant parallel to the preposition's,
     joined to the horizontal by a short leg (HL p. 33, "only");
   - every line of the phrase takes the role of the preposition's slant.
4. **Spacing is derived, not chosen by eye**, from the clearances layout
   already keeps (text gap, hang gap, em / 16 between text and strokes,
   slot gap between slots), as in P2-T02. The overshoot and any new
   constant are fractions of the em. Show the owner previews of C05, C07
   and C08 before the values are final.
5. **Packing.** A slant whose phrase or dependents reach below and to
   the side packs by its whole extent, as P2-T02 ruling 5 does for
   dependents: slots and slants with no such structure keep their exact
   Phase 1 and P2-T02 positions. A phrase's extent is built for where it
   is drawn:
   - unlike a baseline slot, whose stretch the clause draws and leaves
     out of the slot's extent, a phrase's horizontal is its own stroke
     and is part of the phrase's extent;
   - the object slot is lowered to the junction, and its shapes are
     assigned to the bands they occupy at that height: either the slot
     is measured in place at its final y, or a vertical shift
     recomputes its band extents from its polygons (`shift` today moves
     only along x and must not be used to lower an extent).
6. **Corpus.** C05 to C09 (`docs/corpus/phase-2.md`, scan-checked
   2026-12-01) as reference analyses in `docs/corpus/phase-2/`, under the
   inventory test, decoded, validated, rendered with EB Garamond, checked
   by the clearance oracle, and written to `.build/corpus/`. C08 treats
   "Suspension" and "Niagara" as attributive nouns (see the corpus scan
   note).
7. **Skill, primer, gallery.** The skill and primer gain the construct,
   with five new required examples in the skill and primer sets (not the
   README set): `phrase-on-noun`, `phrase-on-verb`, `nested-phrase`,
   `adverb-of-phrase` ("only"), `adverb-of-preposition` ("just"), each
   checked to show its construct in its decoded JSON. The skill's decline
   list drops prepositional phrases. The gallery gains entries for the
   five, drawn from the corpus where a row fits.
8. **Restore the README-set check** (P2-T02 follow-up R9): in
   `scripts/examples.test.mjs`, a set with no required names (as the
   README's) still runs each named example and reports a failing one;
   keep the deep-input case beside it.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| C05 to C09 decode to the analyses the tests build by hand, validate, render, and pass the clearance oracle in EB Garamond. | Rendering without the oracle. |
| C05's drawing, worked in the test: "of" under "pitch" and "upon" under "depends", each object on a horizontal leaving its slant's foot to the right with the overshoot below it; "of vibration" nested under "rapidity". | A phrase drawn as a single slanted label. |
| C07: "only" on a slant parallel to "in", below the junction, joined to the horizontal by a leg; C08: "just" on a leg to the left from "below"'s slant. Coordinates worked in the tests. | "only" hung from the preposition's slant, or "just" from the horizontal. |
| Each derived spacing is the least meeting its stated margin, tested directly against the margin (as P2-T02's leg test), with one unit less failing. | Minimality inferred from the crossing oracle. |
| The junction (ruling 3) is the first legal slant step meeting every margin, worked in the test for C05's "upon" and "of": at the previous legal step (4 units higher) a margin fails, tested directly against the margin. | The junction at the slant's present endpoint; minimality judged by one unit instead of one legal step. |
| Packing (ruling 5): a phrase beside plain slants, before and after them, clears them; a case built so that the phrase's horizontal and a neighbouring slant are the first things that would collide, asserting their separation directly (the clearance oracle checks stroke–text and text–text, not stroke–stroke); the lowered slot's extent sits in the bands of its final y; every Phase 1 and P2-T02 drawing (gallery, previews, C01 to C04) stays byte-identical. | Extent packing applied to every slot; a horizontal left out of the extent; a slot lowered by an x-only shift. |
| Generated analyses with phrases nested to depth four, phrases with both kinds of adverb, and phrases among other modifiers, both metrics, pass bounds and clearance. | Diagrams generated directly, skipping format and notation. |
| Format failures with paths: a `phrase` without `object`; an `article` under a phrase's `modifiers`; `conjuncts` under `object` ("not supported yet"); a 33-deep chain of phrases; and a mixed chain (phrases whose objects carry adjectives carrying adverbs, alternating) accepted at depth 32 and refused at 33, so the depth budget is shared and never reset inside a phrase's object. | A generic message; a phrase-only depth test that cannot see a budget reset. |
| The examples gate requires the five new names in the skill and primer, checks each construct, and reports a set missing one; ruling 8's README-set case fails on a gate that runs only required examples. | Names checked by count. |
| Every new test shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `purescript-gotchas`,
   `purescript-rows-and-newtypes`, `readable-functional-code`,
   `decision-core-architecture`, `test-first`, `compose-published-primitives`
   and `gate-integrity` before writing code. Do not edit `AGENTS.md`,
   `CLAUDE.md`, anything under `.claude/` or `.agents/`, `tools/`,
   `.githooks/`, `.github/`, `web/`, `assets/`, `docs/plans/`,
   `docs/research/`, `docs/corpus/phase-2.md`, or any gate in `scripts/`
   other than the examples gate's files.
2. Read the design (sections "The grammar AST", "Layout"), notation
   reference 2.7 and 2.8, the corpus file's scan notes for C05 to C09,
   P2-T02's task file and its landed code (`Features.Layout.Leg`,
   `Branch`, `Slant`, `Slot`), `Domain.Extent` and the clearance oracle.
3. Work test-first.
4. No new packages.
5. Run `npm run check`, `npm run test` and `npm run denylist`. All three
   must pass, and `npm run test` must leave the corpus drawings in
   `.build/corpus/`.

### Rules

- Pure and total in `Domain`, `Features` and `Format`.
- No sentence-specific coordinates or special cases in layout.
- Every spacing value is derived from existing settings or is a
  fraction of the em.
- No lint-disable comments, no warnings, no change to a gate other than
  the examples gate as rulings 7 and 8 say. If a gate blocks you, stop
  and report the line and the rule.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: each file changed, every command
  run with its result (repeated runs grouped with counts; each failing
  run's cause; each denied command's text), each mutant made and
  reverted, and anything you could not do. Each correction round's
  handoff restates that list, updated.
