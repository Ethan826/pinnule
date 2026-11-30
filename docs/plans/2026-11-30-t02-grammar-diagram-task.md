# T02: the grammar AST, the diagram AST and the notation rules

## Task

The second tranche of Phase 1 (`docs/plans/2026-11-30-phase-1-plan.md`).
T01 gave exact geometry, primitives and SVG. This task adds the two
abstract languages above them and the pure rules between them: the
grammatical analysis a person or a language model writes, its
well-formedness check, the diagram language of Reed–Kellogg notation
(structure only, no coordinates), and the notation rules from one to the
other. Layout (diagram to primitives) is T03; decoding JSON is T04. Nothing
here measures text or places anything.

The slice covers what Phase 1 renders: a subject, a verb (one word or
several, as in "is falling"), an optional direct object, and modifiers
one level deep (articles, adjectives, attributive nouns, adverbs) hanging
from the subject, the verb or the object. Modifiers of modifiers ("very
quietly") are Phase 2. The three reference sentences are "Love
conquers.", "Clear thinking makes clear writing." and "The cold November
rain is falling." (notation reference, section 3, examples 1, 9 and 2).

### Owner rulings for this task (do not reopen)

1. **A nested tree.** The analysis is a tree: an analysis holds its
   sentences, a sentence its clause, a clause its subject and predicate,
   and so on down. No identifiers or cross-references; a later phase adds
   them where a reference is needed (a relative pronoun, for example).
2. **Function and category.** Fields are named for the grammatical
   function (`subject`, `predicate`, `verb`, `directObject`, `modifiers`).
   What fills a slot states its own category. In this slice: a noun
   phrase's head is a `Noun` or a `Pronoun`; a modifier is an `Article`,
   an `Adjective`, a `Noun` (attributive, as "November" in "November
   rain") or an `Adverb`. Categories are closed sum types.
3. **Every word, as written, once per occurrence.** An analysis carries
   the original sentence as a string. Each word in the tree is written
   exactly as it appears in the sentence. Well-formedness (ruling 6)
   checks that the tree's words and the sentence's words are the same
   multiset: each word is used as many times as the sentence contains
   it, no more and no fewer, so a repeated word ("the ... the") is used
   as many times as it occurs. Word positions are not recorded.
4. **Alternatives from the start.** An analysis is
   `{ sentence ∷ String, alternatives ∷ NonEmptyArray Sentence }`. Every
   example in this slice has one alternative; each alternative is checked
   and drawn on its own.
5. **Scope.** In: subject, verb (a non-empty sequence of words, in
   source order, drawn together on the predicate's line), optional direct
   object, single-level modifiers. Out: modifiers of modifiers,
   prepositional phrases, complements, compounds, clauses, verbals,
   understood words. A `Sentence` in this slice is one simple clause;
   make it a sum type with one constructor so later constructs extend
   it.
6. **Well-formedness** (`Features.Validate`), a pure function from an
   analysis to `Either (Variant (invalidAnalysis ∷ NonEmptyArray
   ValidationFailure | r)) ValidAnalysis`: one open-row label carrying
   every failure found. `ValidAnalysis` has a hidden constructor; only
   `validate` builds one. `ValidationFailure` is a closed sum type:
   - `EmptySentence`, for the whole analysis: the sentence has no words.
   - `MalformedWord`, with the alternative's index (from 0) and the word:
     a word in the tree that is empty or holds whitespace.
   - `WordsMismatch`, with the alternative's index and two lists: the
     words the sentence has that the tree lacks, and the words the tree
     has beyond the sentence's, each listed once per missing or surplus
     occurrence.

   The rules:
   - **Whitespace** is space, tab, line feed, carriage return and U+00A0,
     the same five characters for splitting the sentence and for judging
     a tree word malformed.
   - **The sentence's words**: split the sentence on whitespace and on the
     dashes `—` and `–`, which separate words even with no space around
     them, as in "Mount Blanc—a daring feat." (notation reference, section
     3, example 15). Then strip from each piece its leading and trailing
     punctuation, any of `. , ; : ! ? " “ ” ( ) [ ] …`. Apostrophes (`'`
     and `’`) and the hyphen `-` are never stripped or split on, so
     "Elizabeth's", "girls'" and "well-known" stay whole. A piece that is
     empty after stripping is not a word. Comparison is exact and
     case-sensitive ("The" is not "the").
   - **Every failure is reported.** Each malformed tree word is reported
     and left out of that alternative's comparison; any mismatch among the
     alternative's remaining words is still reported. When the sentence
     has no words, report `EmptySentence` and any malformed words, and skip
     the mismatch comparison.
   - **Order is the author's.** The check compares multisets, so it
     accepts a verb written `falling is` for the source's `is falling`, or
     modifiers in another order. The analysis's author supplies the order
     of the verb's words and of the modifiers; validation does not check
     it, and the notation rules preserve it.
7. **The diagram AST** (`Domain.Diagram`): structure only, no
   coordinates, following the notation reference.
   - A clause is a baseline: a first slot, then a sequence of
     (divider, slot) pairs. The type guarantees that dividers and slots
     alternate; it does not fix which dividers appear (that is the
     notation rules', ruling 8). Dividers are distinct constructors because their
     geometry differs (reference 2.2, 2.3): `SubjectPredicate` (crosses
     the baseline) and `DirectObject` (stands on it).
   - A slot holds the words written on its stretch of baseline (non-empty,
     in source order) and the branches hanging from it, in source order.
   - A branch in this slice is a modifier on a slanted line: its word and
     nothing below it. Make it a sum type so Phase 2 can hang branches
     from branches.
   - Every line carries a role, `Primary`, `Secondary` or `Connector`
     (reference 2, "Line weight"): the baseline of an independent clause
     and its dividers are `Primary`; a modifier's slant is `Secondary`.
     `Connector` is declared for later and unused here. Roles, not
     strokes: a later notation policy maps roles to strokes.
8. **The notation rules** (`Features.Notation`): `diagrams ∷
   ValidAnalysis → NonEmptyArray Diagram`, one per alternative, pure and
   total, in the order of the alternatives. Every diagram it returns has
   the Phase 1 divider sequence: `SubjectPredicate`, then a `DirectObject`
   divider exactly when the clause has a direct object. The subject's head
   and its modifiers go to the first slot; the
   verb's words and the predicate's modifiers to the slot after the
   `SubjectPredicate` divider; a direct object's head and modifiers to a
   slot after a `DirectObject` divider. Modifiers keep the order the
   analysis gives them.
9. **Layers.** `Domain.Grammar` and `Domain.Diagram` hold types and the
   smart constructors their invariants need; `Features.Validate` and
   `Features.Notation` hold the decisions. Features may import Domain and
   other Features modules (the imports gate allows both), so
   `Features.Notation` takes `ValidAnalysis` from `Features.Validate`.

### Follow-ups from T01 (accepted by the owner)

10. **A wider `mkDirection` property** (T01 finding F13).
    `test/Test/Domain/Primitive.purs` samples components from -5 to 5
    only. Generate over the `Int` range and add explicit boundary cases
    (`top`, `bottom`, and each axis), keeping the zero and axis cases.
11. **Named predicates** (T01 finding F14). In
    `test/Test/Domain/Geometry.purs`, name the two sections passed to
    `Array.any` in the generator range check.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| Each reference sentence's hand-written analysis validates and maps to an exact, hand-written expected `Diagram` (compared with `shouldEqual`), built from the notation reference sections 2.1 to 2.3 and 2.6, not from the implementation's output. | Comparing against what `diagrams` returns today; checking only the slot count. |
| "Clear thinking makes clear writing." uses "clear" twice and validates with both; an analysis using it once fails with `wordsMismatch` listing one missing "clear"; one using it three times lists one surplus "clear". | A check on distinct words, which all three pass. |
| Punctuation: "Love conquers." validates with words `Love` and `conquers`; a sentence with `“Stop!”` yields the word `Stop`; `Elizabeth's`, `girls'` and `well-known` stay whole; `Love—conquers.` and `Blanc–a` each split into two words. | Stripping every non-letter, which breaks the apostrophes; splitting on whitespace only, which keeps `Love—conquers` whole. |
| Case: an analysis writing `the` for the sentence's `The` fails with `wordsMismatch`. | Case-insensitive comparison. |
| A word holding a space, or empty, fails with `malformedWord`; an empty or all-punctuation sentence fails with `emptySentence`. | Only the happy path. |
| One exact-result test (the whole `Left` value compared with `shouldEqual`) of an analysis with two alternatives: alternative 0 holds a malformed word and a surplus word, alternative 1 lacks a word. The result lists the `MalformedWord` for 0 (not counted as surplus), the `WordsMismatch` for 0 with only the other surplus word, and the `WordsMismatch` for 1. | Stopping at the first failure; counting the malformed word as surplus too. |
| A sentence with no words but a malformed tree word reports `EmptySentence` and the `MalformedWord`, and no `WordsMismatch`. | Reporting a mismatch against an empty sentence. |
| Two valid, distinguishable alternatives (different objects, say) give two diagrams, in input order, each exact. | Only the failure path for two alternatives; one alternative. |
| Order is the author's: an analysis writing the verb as `falling is` validates, and its diagram has `falling is` on the predicate's line. | A test that only uses source order. |
| Property: for generated valid analyses of the slice, `validate` succeeds and the multiset of words in each diagram equals the multiset of the alternative's words, so the notation drops and duplicates nothing. | A generator of one fixed shape (always with an object, never with modifiers). |
| Property: removing any one word from a valid analysis's tree, or adding one, makes `validate` fail with `wordsMismatch`. | Only removing the head. |
| `diagrams` gives a clause with a direct object exactly `SubjectPredicate` then `DirectObject`, and one without only `SubjectPredicate`, including in the generated property above. | A list of mixed items that allows two dividers in a row. |
| Compile-fail cases (in `negative/`): the `ValidAnalysis` constructor is hidden; `diagrams` does not accept an unvalidated `Analysis`. Each also shown compiling with its guarantee removed, in place, then reverted. | A case that fails for another reason. |
| The F13 and F14 follow-ups: each new boundary case and the widened generator are shown failing on an in-place mutant of `mkDirection` that rejects large components; the named predicates change nothing else. | Widening the generator without a mutant. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `purescript-gotchas`,
   `purescript-rows-and-newtypes`, `readable-functional-code`,
   `decision-core-architecture` and `test-first` before writing code. Do
   not edit `AGENTS.md`, `CLAUDE.md`, anything under `.claude/` or
   `.agents/`, `scripts/`, `tools/`, `.githooks/`, `.github/`, `web/` or
   `package.json`.
2. Read `vision.md` ("Grammatical AST", "Diagram AST", "LLM
   integration"), the notation reference sections 2 (preamble), 2.1 to
   2.3, 2.6 and 3, `docs/decisions/0002-notation-defaults.md`, and T01's
   modules and tests.
3. Work test-first, and show each new test failing for the right reason
   before its code exists. Where a test is added after its code, show it
   failing on an in-place mutant, then revert the mutant.
4. Add packages to `spago.yaml` only from this list, which is in the
   worktree's cache: `arrays`, `either`, `foldable-traversable`,
   `integers`, `maybe`, `nonempty`, `ordered-collections`, `prelude`,
   `strings`, `tuples`, `variant`, and for tests `quickcheck` and
   `quickcheck-laws`. Record any newly declared package in
   `docs/dependency-intake.md`.
5. Run `npm run check`, `npm run test` and `npm run denylist`. All three
   must pass.

### Rules

- Pure and total: no `Effect`, `unsafePartial`, `unsafeCoerce`,
  `fromJust` or foreign file in `src/`.
- Newtypes with private constructors for every type with an invariant;
  no `Newtype` or `Generic` instance on them.
- No lint-disable comments, no warnings, no change to a gate or its
  configuration. If a gate blocks you, stop and report the line and the
  rule.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task, not only the last step: each file
  changed, each package added, every command run with its result, each
  mutant made and reverted, and anything you could not do. Each
  correction round's handoff restates that whole-task list, updated.
