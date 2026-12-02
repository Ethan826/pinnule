# P2-T04: compounds (forks)

## Task

The fourth tranche of Phase 2 (`docs/plans/2026-12-01-phase-2-plan.md`;
design `docs/plans/2026-12-01-phase-2-design.md`, with
`docs/plans/2026-12-01-phase-2-adversarial-review.md`). P2-T03 draws
prepositional phrases. This tranche adds compound parts drawn as forks:
compound subjects, compound predicates with and without a shared object,
compound direct objects and compound objects of a preposition, with
written and understood joiners, the correlative ("both ... and") and
modifiers shared by a whole compound, end to end: format, AST, notation,
layout, skill, primer, gallery and corpus rows C11, C16 to C19 and S01
to S04. It also gives the primer and gallery drawings paper panels for
dark mode and puts the README's drawing under the drift check.

Coordinated modifiers side by side ("the mental, moral, and muscular
powers", coordinated phrases; C12 to C15) are P2-T04b, a tranche of
their own (owner, 2026-12-02); in this tranche `coordinated` under a
modifier list stays "not supported yet (Phase 2)".

### Owner rulings for this task (do not reopen)

1. **Format.** The `nominal` and `predicate` forms P2-T01 ruling 1
   reserved are read, with these keys:

   ```text
   nominal    nounPhrase
            | { "conjuncts": [nounPhrase, nounPhrase, ...],    two or more
                "joiners": [joiner, ...],                      one per gap
                "correlative"?: string,                        "Both"
                "shared"?: [nounModifier, ...] }               one or more
   predicate  { "verb": verb, "directObject"?: nominal }
            | { "conjuncts": [part, part, ...],                two or more
                "joiners": [joiner, ...],
                "correlative"?: string,
                "sharedObject"?: nominal,
                "shared"?: [verbModifier, ...] }
   part       { "verb": verb, "directObject"?: nominal }
   joiner     { "conjunction": string } | { "understood": string }
   phrase     { "preposition": word, "object": nominal, ... }   object may
                                                                now be compound
   ```

   Failures name their JSON path: fewer than two conjuncts; a joiner
   count other than conjuncts − 1 (at `joiners`); an empty `shared`; a
   `sharedObject` beside any part's own `directObject` (at that part's
   `directObject`); an unknown field. A conjunct is a noun phrase, never
   itself compound, as the design's AST says. Decoding a `conjuncts`
   form that also holds a stray `head` (or `verb`) reports both errors
   (P2-T01 follow-up F2). The prose table in the format reference
   replaces `...` with these keys (P2-T01 follow-up). `coordinated` under
   `modifiers` stays not supported yet (P2-T04b).
2. **AST** as the design: `Domain.Grammar.Coordination` with
   `Coordinated a = { first ∷ a, rest ∷ NonEmptyArray { joiner ∷ Joiner,
   item ∷ a }, correlative ∷ Maybe String }`, `Compound a = Single a |
   Coordinated (Coordinated a)`, `Joiner = Conjunction String |
   Understood String`; `Nominal { conjuncts ∷ Compound NounPhrase,
   shared ∷ Array NounModifier }`; `Predicate { parts ∷ Compound
   PredicatePart, sharedObject ∷ Maybe Nominal, shared ∷ Array
   VerbModifier }`. The subject, the direct object and a phrase's object
   become `Nominal`. Smart constructors refuse `shared` or `sharedObject`
   on a single conjunct and `sharedObject` beside a part's own object,
   each failure a value naming its path. Docstrings as P2-T01 ruling 6.
   An understood joiner's word is not a written word: `validate` does
   not count it; a correlative is written and counted.
3. **Understood joiners are drawn "(and)"**: the understood word in
   parentheses (owner decision 8, decision 0002).
4. **The fork** (notation reference 2.13 and 2.14; scan-checked
   2026-12-02, `docs/corpus/phase-2.md`):
   - Conjunct lines stack top to bottom in source order. Each conjunct is
     the slot fragment a baseline uses, so its words sit on its line and
     its own modifiers and phrases hang below it.
   - **Stacking** is the design's: Kennedy's fit on the transposed axis
     against the accumulated extent of the conjuncts above, no higher
     than the one before (the ordering floor), with every conjunct's line
     reserved as a strip to the fork's common edge (W on a closing side,
     V on an opening side) before stacking. The first and last lines'
     heights relative to the apex are on the 4-unit lattice, since their
     arms run at 3:4; inner lines, which have no arm, are not held to
     it. The design's claim and its scope (no minimality beyond the
     stated constraints) stand.
   - **Arms** (owner, 2026-12-02, following the scans over the design).
     Only the first and the last conjunct have arms, along (3, 4) and
     (3, −4), meeting at the apex; each inner conjunct's line ends at the
     joiner (HL 20.1, *Key* 28.12). The apex is level with
     the middle of the stack: halfway between the first and last lines,
     rounded down onto the lattice. The clause's line runs on from the
     apex.
   - **The joiner** is one dotted vertical line just inside the apex-side
     edge, from the first conjunct's line to the last's. Each gap's
     conjunction (or "(and)") is written in that gap, between the joiner
     and the apex, rotated to read downward along (0, 1), as printed
     (owner, 2026-12-02); its text box is the exact rotated rectangle.
   - **The correlative** ("Both") is written rotated the same way,
     parallel to the joiner on the apex side of the first gap's
     conjunction, joined to it by a short dotted line perpendicular to
     the joiner (HL p. 39; *Key* p. 92).
   - **Sides.** A compound subject closes rightward (apex on the right,
     then the divider). A compound predicate opens rightward a short
     merged segment after the divider. A predicate with a `sharedObject`
     also closes, and the shared object stands after the closing apex
     behind its object divider (C17); a fork with both sides has one
     joiner, on its opening side. A compound direct object opens after
     its object divider; a compound object of a preposition opens from
     the phrase's horizontal a short merged segment after the junction
     (*Key* p. 50).
   - **Shared modifiers** hang from the merged segment that stands for
     the whole compound: the subject's between its apex and the divider;
     a predicate's between the divider and its opening apex; an object's
     between its divider and its apex (C19); a phrase object's between
     the junction and its apex. The merged segment is long enough for
     them, as any line is for what hangs from it.
   - Every arm and joiner is part of the fork's extent; the clearance
     oracle checks them like any stroke and every label like any label.
5. **Spacing is derived, not chosen by eye**, from the clearances layout
   already keeps, as in P2-T02 and P2-T03: the gap between stacked
   conjuncts, the joiner's distance from the edge, room for the rotated
   labels and the correlative, the merged segments' least lengths. Any
   new constant is a fraction of the em. Show the owner previews of C11,
   C17, C19 and S02 before the values are final.
6. **Packing.** A fork is one fragment with its whole extent, placed by
   the clause's existing horizontal fit like any slot. Drawings with no
   compound keep their exact positions: every Phase 1, P2-T02 and
   P2-T03 drawing (gallery, previews, C01 to C09) stays byte-identical.
   `Domain.Extent` gains `fitBelow`, the transposed fit against the
   accumulated extent (plan, "Interfaces between tranches"), which
   P2-T05 reuses for compound appositives.
7. **Corpus.** C11 and C16 to C19, S01 to S04 (`docs/corpus/phase-2.md`,
   scan-checked 2026-12-02) as reference analyses in
   `docs/corpus/phase-2/`, under the inventory test, decoded, validated,
   rendered with EB Garamond, checked by the clearance oracle, written to
   `.build/corpus/`. Readings the scans settle:
   - C17: subject `James`, `John`; predicate parts `study`, `recite`,
     no own objects; `sharedObject` `grammar`, `arithmetic`.
   - C18: parts `revolves`; `keeps` with object `side` (`the`, `same`)
     and the phrase `toward us` on `keeps`.
   - C19: subject `stalk`, `bud`, `flower`, `seed` with joiners
     understood, understood, `and`, shared `Every`; object `figure`,
     `proportion`, `harmony`, each with its own `a`, joiners understood,
     understood, shared phrase `beyond the reach of art` (*Key* p. 50).
     One alternative.
   - S01: shared `Anxious`; joiners understood, `and`; the phrase `for
     the news` on `wait`.
   - S03: shared phrase `On Sundays` on the predicate `rested`, `prayed`.
   - C16: each conjunct with its own modifiers and phrase; no shared.
8. **Skill, primer, gallery.** The skill and primer gain the construct,
   with new required examples in the skill and primer sets (not the
   README set): `compound-subject`, `compound-predicate`,
   `shared-object` (rejoin), `compound-object`, `compound-phrase-object`,
   `shared-modifier`, `understood-joiner`, `correlative`, each checked to
   show its construct in its decoded JSON. The skill's decline list
   drops compound subjects, predicates and objects and keeps
   coordinated modifiers (P2-T04b). The gallery gains entries for the
   eight, drawn from the corpus where a row fits.
9. **Dark mode** (owner, 2026-12-01). Each gallery drawing gets a
   paper-panel copy, `<name>-panel.svg` (or `<name>/<n>-panel.svg`): the
   drawing with the README's paper rectangle added and nothing else,
   generated with the gallery and checked byte for byte by the gallery
   test. The gallery page and the primer show the panel copies in both
   modes. Pinnule's own output stays transparent.
10. **The README's drawing under the drift check** (owner, 2026-12-02).
    The analysis of "The road to hell is paved with good intentions." is
    committed as `docs/previews/road-to-hell.json`; a test renders it
    with EB Garamond and requires `road-to-hell.svg` byte for byte, with
    the panel check that exists today.
11. **Carried follow-ups.** The C05 worked test checks where "of" and
    "upon" attach along the baseline (x under "pitch" and "depends"), not
    only their height (P2-T03 review 5, F2).

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| C11, C16 to C19 and S01 to S04 decode to analyses the tests build by hand, validate, render, and pass the clearance oracle in EB Garamond. | Rendering without the oracle. |
| C17 worked in the test: the subject fork closes into the divider; the predicate fork opens after it and closes before the object divider; the object fork opens after that; one joiner on each fork's opening side, the subject's on its closing side; coordinates worked. | A predicate with a shared object drawn without the closing apex; joiners on both sides of the predicate fork. |
| C19 and S01: inner conjuncts' lines end at the joiner, only the outer two have arms; "Every", "Anxious" and the phrase hang from the merged segments ruling 4 names. | An arm for every conjunct; a shared modifier hung under the first conjunct. |
| C11: "Both" rotated, on the apex side of "and", joined to it by a dotted segment perpendicular to the joiner. | The correlative on the joiner line or beside the apex. |
| Stacking: the short-middle-conjunct stack (accumulated vs previous-only fit) and the short-above-long stack (extension crossing without strips), each built so the failure would show, pass; an outer line's height off the 4-unit lattice is refused by the oracle's 3:4 check, and an inner line's is accepted; removing one unit of offset from any conjunct makes a stated margin fail, checked against the margin directly. | Fit against the conjunct above only; strips added after stacking; minimality inferred from the crossing oracle. |
| `fitBelow` agrees with a brute-force search over offsets on generated column extents (the adversarial review's oracle, committed as a test with its grammar stated first). | Agreement checked on hand-picked cases only. |
| Generated analyses with five or more conjuncts, words of 30 code points, forks nested through objects and phrase objects, and conjuncts with branches below, both metrics, pass bounds and clearance (Review Focus 2). | Diagrams generated directly, skipping format and notation. |
| Each derived spacing is the least meeting its stated margin, tested against the margin, with one unit (or one lattice step where the lattice applies) less failing. | Minimality judged by eye. |
| Format failures with paths for every case in ruling 1, the stray `head` reporting both errors, and `coordinated` under `modifiers` still "not supported yet". | A generic message; the first error only. |
| `validate`: an understood joiner's word is not counted; a correlative is; a sentence missing the correlative fails. | Understood words counted as written. |
| Byte-identity: every drawing with no compound (gallery, previews, C01 to C09) unchanged. | A regenerated expected file. |
| The gallery test requires each panel copy to be its drawing plus the panel rectangle, byte for byte, and fails on a missing, stale or extra panel; the README drawing's test fails when `road-to-hell.svg` differs from a fresh render. | Panels checked for existence only. |
| The examples gate requires the eight new names in the skill and primer, checks each construct, and reports a set missing one. | Names checked by count. |
| Every new test shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `purescript-gotchas`,
   `purescript-rows-and-newtypes`, `readable-functional-code`,
   `decision-core-architecture`, `test-first`, `compose-published-primitives`
   and `gate-integrity` before writing code. Do not edit `AGENTS.md`,
   `CLAUDE.md`, anything under `.claude/` or `.agents/`, `tools/`,
   `.githooks/`, `.github/`, `web/`, `assets/`, `docs/plans/`,
   `docs/research/`, `docs/corpus/phase-2.md`, or any gate in `scripts/`
   other than the examples and gallery gates' files and the preview
   panel test.
2. Read the design (sections "The grammar AST", "Layout"), the
   adversarial review, notation reference 2.13 and 2.14, the corpus
   file's scan notes for C11 to C19, P2-T03's task file and its landed
   code (`Features.Layout.Phrase*`, `Slot`, `Junction`), `Domain.Extent`
   and the clearance oracle.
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
  as rulings 8 to 10 say. If a gate blocks you, stop and report the line
  and the rule.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: each file changed, every command
  run with its result (repeated runs grouped with counts; each failing
  run's cause; each denied command's text), each mutant made and
  reverted, and anything you could not do. Each correction round's
  handoff restates that list, updated.
