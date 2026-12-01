# P2-T01: grammar AST v2 and JSON v2

## Task

The first tranche of Phase 2 (`docs/plans/2026-12-01-phase-2-plan.md`;
design `docs/plans/2026-12-01-phase-2-design.md`, approved 2026-12-01).
Phase 1's analysis format (T04 ruling 1) puts every category in a string
field, accepts any modifier category in any modifier list, writes the
verb as a bare array and requires every field. Phase 2 needs phrases that
carry their own modifiers. This tranche replaces the format and the
grammar AST with version 2 for the constructs Phase 1 already draws, and
retires version 1 everywhere. Nothing new is drawn: every drawing stays
byte for byte what it is today, which is this tranche's main regression
check.

### Owner rulings for this task (do not reopen)

1. **JSON v2 names a word's category by its key** (owner, 2026-12-01). A
   word is a one-key object whose key is its category; a word that will
   carry modifiers in later tranches is written as an object with
   `word` and `modifiers` under that key. The whole format, with the
   parts this tranche decodes marked:

   ```text
   analysis     { "format": 2, "sentence": string,
                  "alternatives": [clause, ...] }            (T01)
   clause       { "subject": nominal, "predicate": predicate } (T01)
   nominal      nounPhrase                                   (T01)
              | { "conjuncts": [...], "joiners": [...],
                  "correlative"?: string, "shared"?: [...] }  (P2-T04)
   nounPhrase   { "head": head, "modifiers"?: [nounModifier],
                  "appositive"?: nominal }                   (appositive: P2-T05)
   head         { "noun": string } | { "pronoun": string }   (T01)
              | { "name": [string, ...] }                    (P2-T05)
   nounModifier { "article": string } | { "adjective": word }
              | { "noun": string }                           (T01)
              | { "possessive": nounPhrase }                 (P2-T05)
              | { "phrase": phrase }                         (P2-T03)
              | { "coordinated": {...} }                     (P2-T04)
   predicate    { "verb": verb, "directObject"?: nominal }   (T01)
              | { "conjuncts": [...], "joiners": [...], ... } (P2-T04)
   verb         { "words": [string, ...], "modifiers"?: [verbModifier] } (T01)
   verbModifier { "adverb": word }                           (T01)
              | { "phrase": phrase } | { "coordinated": {...} } (later)
   word         string                                       (T01)
              | { "word": string, "modifiers"?: [...] }      (P2-T02)
   ```

   In `nounModifier`, `noun` is an attributive noun ("November" in
   "November rain"). The example the owner approved, with the adverb's
   own modifier that P2-T02 adds:

   ```json
   {
     "format": 2,
     "sentence": "The leaves fall quietly.",
     "alternatives": [{
       "subject": { "head": { "noun": "leaves" },
                    "modifiers": [{ "article": "The" }] },
       "predicate": { "verb": { "words": ["fall"],
                                "modifiers": [{ "adverb": "quietly" }] } }
     }]
   }
   ```

2. **Empty fields may be left out** (owner, 2026-12-01). A missing
   `modifiers` means none; a missing `directObject` means none. An
   explicit empty list or `null` is also accepted. Unknown fields are
   still refused, so a misspelled field fails with its path. This
   replaces T04 ruling 1's "every field is required".
3. **Categories by position.** A category is accepted only where the
   grammar allows it: a noun's modifiers are `article`, `adjective` or
   `noun`; a verb's modifiers are `adverb`. `{ "adverb": "quietly" }`
   under a noun fails with its path and the categories expected there.
   A category object must have exactly one key.
4. **Later constructs are named, not unknown.** In this tranche a key
   the table above marks for a later tranche (`conjuncts`, `appositive`,
   `name`, `possessive`, `phrase`, `coordinated`, a `word` object) fails
   with its path and "not supported yet (Phase 2)", distinct from an
   unknown field.
5. **Version 1 is retired.** A document without `"format": 2` fails with
   one message at the root: "format 1 is no longer read; write
   \"format\": 2 (see skills/pinnule-analysis/format.md)". No v1 decoder
   remains.
6. **The grammar AST v2** (`Domain.Grammar` and its submodules), for
   this tranche's constructs, with the design's names where they exist:
   `NounPhrase { head, modifiers ∷ Array NounModifier }`,
   `Head = Noun | Pronoun`, `NounModifier = Article | Adjective |
   AttributiveNoun`, `Predicate { verb ∷ Verb, directObject ∷ Maybe
   NounPhrase }`, `Verb { words ∷ NonEmptyArray String, modifiers ∷
   Array VerbModifier }`, `VerbModifier = Adverb`. Words stay plain
   strings in this tranche. `Coordinated`, `Nominal` and the phrase
   types arrive with the tranches that draw them (P2-T02 to P2-T05);
   this is a change to the plan's interface note for P2-T01, which named
   them here. Docstrings as T05 ruling 5 (plain name, example, notation
   reference section), attached where the compiler records them.
7. **Everything else follows.** `Features.Validate`, `Features.Notation`,
   `Program` and the tests move to the v2 AST with unchanged behaviour.
   Every committed drawing (`docs/gallery/`, `docs/previews/`) and every
   expected SVG in the tests stays byte-identical.
8. **Migration to v2**: the skill (`SKILL.md`, `format.md` rewritten for
   v2 including rulings 2 to 4, `examples.md`), `docs/grammar-primer.md`,
   every `docs/gallery/*.json`, every JSON in the tests, and the root
   `README.md`'s usage example. The examples gate
   (`scripts/examples.mjs`) gains a third document set, `README.md`:
   every `json` block in it must be a named, passing example, with no
   required names; its "must show" predicates for the ten required
   examples are rewritten for v2.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| Each gallery analysis, rewritten in v2, decodes to the analysis the tests build by hand, and renders to its committed SVG byte for byte. | Comparing only that rendering succeeds. |
| Leaving out `modifiers` and `directObject` decodes the same as writing `[]` and `null`; both spellings are tested for each field. | Accepting only one spelling. |
| Exact failures, each with its path: a v1 document (the one root message); `"format": 3`; an adverb under a noun; an article under a verb; a category object with two keys; an unknown field; a later-tranche key (`phrase`, `conjuncts`, `name`, `possessive`, `appositive`, a `word` object) reported as "not supported yet (Phase 2)"; and one input with three failures reports all three. | Stopping at the first failure; an unknown-field message for a later-tranche key. |
| The CLI through `Program`: `check` and `render` on a v2 file behave as before; on a v1 file, exit 1 with the root message. | Testing only `render`. |
| The examples gate passes the skill, the primer and `README.md`; an unnamed `json` block in `README.md` and a failing one are each reported (must-fail cases in `scripts/examples.test.mjs`). | A README outside the scan. |
| No v1 remains: a test fails if any `.json` file or `json` block in `docs/`, `skills/` or `README.md` lacks `"format": 2`. | Migrating only the files a test happens to read. |
| Every new test shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `purescript-gotchas`,
   `purescript-rows-and-newtypes`, `readable-functional-code`,
   `decision-core-architecture`, `test-first` and `gate-integrity` before
   writing code. Do not edit `AGENTS.md`, `CLAUDE.md`, anything under
   `.claude/` or `.agents/`, `tools/`, `.githooks/`, `.github/`, `web/`,
   `assets/`, or any gate in `scripts/` other than `examples.mjs`,
   `examples-markdown.mjs` and `examples.test.mjs`; in `docs/`, edit only
   `docs/grammar-primer.md` and `docs/gallery/*.json`.
2. Read the design (sections "The grammar AST", "JSON v2"), T04's and
   T05's task files, `Format.Analysis`, `Format.Json`, `Domain.Grammar`
   and its submodules, `Features.Validate`, `Features.Notation`, and the
   skill.
3. Work test-first.
4. No new packages.
5. Run `npm run check`, `npm run test` and `npm run denylist`. All three
   must pass.

### Rules

- Pure and total in `Domain`, `Features` and `Format`.
- Newtypes with private constructors for every type with an invariant.
- No lint-disable comments, no warnings, no change to a gate other than
  the examples gate as ruling 8 says. If a gate blocks you, stop and
  report the line and the rule.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: each file changed, every command
  run with its result (repeated runs grouped with counts; each failing
  run's cause; each denied command's text), each mutant made and
  reverted, and anything you could not do. Each correction round's
  handoff restates that list, updated.
