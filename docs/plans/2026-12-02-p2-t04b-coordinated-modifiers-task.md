# P2-T04b: coordinated modifiers

## Task

The tranche the owner split from P2-T04 on 2026-12-02
(`docs/plans/2026-12-01-phase-2-plan.md`; design
`docs/plans/2026-12-01-phase-2-design.md`, "Coordinated modifiers").
P2-T04 draws compound parts as forks. This tranche draws modifiers joined
by a conjunction: adjectives ("the mental, moral, and muscular powers"),
adverbs ("deliberately and presumptuously") and prepositional phrases
("from a strange land and of a strange parentage"), side by side under
the word they modify, end to end: format, AST, notation, layout, skill,
primer, gallery and corpus rows C12 to C15.

### Owner rulings for this task (do not reopen)

1. **Format.** `nounModifier` and `verbModifier` gain

   ```text
   { "coordinated": { "conjuncts": [modifier, modifier, ...],  two or more
                      "joiners": [joiner, ...] } }              one per gap
   ```

   with `joiner` as P2-T04 reads it. A noun modifier's conjuncts are
   adjectives, attributive nouns or phrases, mixed freely; a verb
   modifier's are adverbs or phrases. An article, a `coordinated` inside
   a conjunct, and a `correlative` key are refused with paths (an
   article "cannot be coordinated"; a nested coordination "cannot hold a
   coordination"; a correlative on modifiers "is not drawn yet", since no
   printed diagram shows one). Structural errors are reported together
   with item errors, as P2-T04 review 1 F3 required. The design's
   `Coordinate (Coordinated NounModifier)` and `Coordinate (Coordinated
   VerbModifier)` carry them; the correlative field stays `Nothing`.
2. **The drawing** (notation reference 2.13; scan-checked 2026-12-02: HL
   p. 39 for C12 and C14, *Key* p. 45 for C13 and C15):
   - each conjunct hangs on its own slant from the word it modifies,
     exactly as it would alone (its own modifiers, a phrase's junction
     and object, nesting), in the order given, the conjuncts' slants
     next to one another with nothing between them;
   - one dotted horizontal line crosses from the first conjunct's slant
     to the last's, a little below the word's line, crossing any slant
     between;
   - each gap's conjunction, or "(and)" for an understood one, is
     written upright above the dotted line, between that gap's two
     slants;
   - other modifiers of the same word hang outside it, as "The" does in
     C12.
3. **Spacing is derived, not chosen by eye**, from the clearances layout
   already keeps (em / 16 between text and strokes, the hang gap): the
   dotted line stands at the least depth at which every gap's label fits
   above it, clear of the word's line and of both slants; neighbouring
   conjuncts' slants stand at least far enough apart for their gap's
   label at that depth. Any new constant is a fraction of the em. Show
   the owner previews of C12, C14 and C15 before the values are final.
4. **Packing.** A coordination is one fragment (its slants, the dotted
   line and the labels) placed by the existing horizontal fit like any
   modifier, so a phrase's object hangs below the next conjunct's slant
   where it must (C14: "land" below "of"'s foot, as printed). Every
   drawing with no coordinated modifier stays byte-identical (gallery,
   previews, C01 to C11, C16 to C19, S01 to S04).
5. **Corpus.** C12 to C15 (`docs/corpus/phase-2.md`) as reference
   analyses in `docs/corpus/phase-2/`, under the inventory test, decoded,
   validated, rendered with EB Garamond, checked by the clearance oracle
   and written to `.build/corpus/`. Readings the scans settle:
   - C12: "The" an ordinary modifier of "powers"; "mental", "moral",
     "muscular" coordinated, joiners understood and `and`.
   - C13: "Some" on "men"; "deliberately and presumptuously" on "sin".
   - C14: "of the Book of Job" on "hero", "of Job" nested; the
     coordinated phrases on "came".
   - C15: "of gunpowder" on "sort"; "at an early period" and the
     coordinated "in China" and "in other parts of Asia" on "was used",
     "of Asia" nested under "parts".
6. **Skill, primer, gallery.** The skill and primer gain the construct,
   with three new required examples in the skill and primer sets:
   `coordinated-adjectives`, `coordinated-adverbs`,
   `coordinated-phrases`, each checked to show its construct in its
   decoded JSON. The skill's decline list drops coordinated modifiers.
   The gallery gains the three, from C12, C13 and C14, rendered with
   `--embed-font` and with panel copies, as every gallery drawing is.
7. **Carried follow-up** (P2-T04 review 4): `skills/pinnule-analysis/
   format.md` no longer says a subject or object is always one noun
   phrase; it names the compound forms there.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| C12 to C15 decode to analyses built by hand, validate, render and pass the clearance oracle in EB Garamond. | Rendering without the oracle. |
| C12 worked in the test: three slants side by side, one dotted line from "mental"'s slant to "muscular"'s, "(and)" and "and" above it in their gaps, "The" outside it; coordinates worked from the fixed metrics. | Labels counted, not placed; a dotted line per gap. |
| C14: "from" and "of" side by side with the dotted line between them; "land"'s horizontal clears "of"'s slant, asserted directly (the oracle does not compare strokes with strokes). | The objects at one depth, crossing. |
| The dotted line's depth and each gap's width are the least meeting their margins, tested against the margins, one unit less failing. | Minimality judged by eye. |
| The dotted line crossing an intermediate slant is allowed; it crosses nothing else (no other slant, label or line), asserted directly. | A test that only runs the oracle. |
| Format failures with paths: one conjunct; a joiner count off by one; an article; a nested `coordinated`; a `correlative`; an adverb under a noun's coordination; all reported together. | The first error only; a generic message. |
| `validate`: an understood joiner's word is not counted. | Understood words counted. |
| Generated analyses with two to five coordinated conjuncts of every allowed kind, nested phrases inside them, beside other modifiers, both metrics, pass bounds and clearance. | Diagrams generated directly, skipping format and notation. |
| Byte-identity of every drawing with no coordinated modifier. | A regenerated expected file. |
| The examples gate requires the three names, checks each construct, and reports a set missing one. | Names checked by count. |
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
2. Read the design ("Layout", coordinated modifiers), notation reference
   2.13, the corpus file's scan notes for C12 to C15, P2-T04's task file
   and its landed code (`Domain.Grammar.Coordination`,
   `Format.Analysis.Coordination`, `Features.Layout.ForkLabels`),
   P2-T03's phrase layout, `Domain.Extent` and the clearance oracle.
3. Work test-first.
4. No new packages.
5. Gallery drawings are regenerated by `scripts/gallery.mjs`; if the
   sandbox refuses to write them, list the exact commands in the handoff
   and the supervising session runs them.
6. Run `npm run check`, `npm run test` and `npm run denylist`. All three
   must pass.

### Rules

- Pure and total in `Domain`, `Features` and `Format`.
- No sentence-specific coordinates or special cases in layout.
- Every spacing value is derived from existing settings or is a
  fraction of the em.
- No lint-disable comments, no warnings, no change to a gate other than
  the examples gate as ruling 6 says. If a gate blocks you, stop and
  report the line and the rule.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: each file changed, every command
  run with its result (repeated runs grouped with counts; each failing
  run's cause; each denied command's text), each mutant made and
  reverted, and anything you could not do. Each correction round's
  handoff restates the whole tranche's record, not only its own round.
