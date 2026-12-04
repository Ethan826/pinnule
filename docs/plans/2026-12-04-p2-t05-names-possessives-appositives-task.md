# P2-T05: names, possessives and appositives

## Task

The fifth construct tranche of Phase 2
(`docs/plans/2026-12-01-phase-2-plan.md`; design sections "Scope",
"Notation" and the grammar sketch in
`docs/plans/2026-12-01-phase-2-design.md`; notation reference 2.7, 2.17
and 2.21). On 2026-12-04 the owner split the plan's P2-T05 in two. This
tranche covers multiword names, possessives and simple appositives.
P2-T05b will cover compound appositives (a fork inside large
parentheses, which needs a new curve primitive) and the mixed-construct
golden case.

It takes corpus rows C10, C20, C21, C22, C24, C25 and C26. C23 (the
compound appositive) moves to P2-T05b.

A Codex review of the first draft (2026-12-04, verdict "rework") led to
this revision. The owner ruled on name punctuation and on appositive
placement the same day.

### What the sources draw

The supervising session checked these on 2026-12-04 against the
archive.org scans (`higherlessonsine00alonrich`, page nN = printed page
+ 15; `keycontainingdia00reed`, nN = page + 9).

- **Simple appositive** (*Key* p. 57, HL 33.14; p. 55, HL 33.3; HL
  p. 58, HL 33.1): `John ( disciple ) lay`. The appositive is written
  after its noun on the same line, between ordinary text-size
  parentheses, each set off by a space. The line runs on unbroken under
  both. The appositive's modifiers ("the", "beloved"; "the" under
  "apostle") hang from the line under the appositive's word, between
  the parentheses. The noun's own modifiers hang under the noun. Moutoux
  (*Grammatical Terms and Diagramming Symbols*, p. 1, "Appositive")
  draws the same: `word (appositive)`.
- **Possessive** (HL p. 58, "Elizabeth's"; *Key* p. 55, "King James's",
  "Tyndale's"): a slant under its noun, like an adjective. Moutoux
  (p. 5, "Possessive") draws the same.
- **Nested possessive** (*Key* p. 57, "his Master's breast"; p. 56,
  "A fool's bolt"): "Master's" on a slant from "breast", and "his" on a
  parallel slant joined to it by a short leg. This is P2-T02's
  modifier-of-a-modifier shape (notation reference 2.7).
- **Names** (notation reference 2.21; HL p. 58 "James I"; *Key* p. 55
  "St. Paul", "King James's"; p. 58 "Charter Oak"): one label, its
  words separated by spaces, on the line or slant where a one-word noun
  would stand. R&K print the abbreviation period ("St. Paul").

Wording checked against the scans: C26 on HL p. 28 (14.2), C10 on p. 33
(17.14), C20, C21, C24 and C25 on p. 58 (33.1 to 33.4), C22 on p. 59
(33.14). All match the corpus table.

### Before the session (done by the supervising session)

`test/fixtures/p2-t05-svg-baseline.json` records the SHA-256 of every
SVG committed at this tranche's base. That covers drawings, panels,
previews, plain fixtures and historical corpus fixtures: 117 files. The
supervisor commits it with this task file.

### Owner rulings for this task (do not reopen)

1. **Names.** A noun phrase's head may be a name:
   `{ "name": ["St.", "Paul"] }`, a non-empty array of words, each one
   non-empty and holding no whitespace (owner, 2026-12-04: an array, to
   line up with P2-T06's flat UD tokens).
   - It is drawn as one label, its words joined by single spaces,
     wherever a noun head is drawn, and measured as that one string.
   - A one-word name is accepted. The skill and primer advise writing a
     one-word proper noun as a noun ("Napoleon", "Nero"), but the
     decoder does not enforce that. The existing tests that expect
     `name` to be deferred change to match.
   - An empty array, an empty word, or a word holding whitespace is
     refused with its JSON path.
2. **Abbreviation periods** (owner, 2026-12-04). A word in an analysis
   may end in one period (".") when it is an abbreviation, such as
   "St." or "Mr.". The validator compares it with the sentence's words
   without that period, and the drawing keeps it ("St. Paul", as R&K
   print it). A word ending in any other listed punctuation is still
   refused as malformed, and so is a word ending in two periods. Every
   word that matched before still matches the same way.
   - Validation keeps two views of a word: the written token it is
     compared by, and the label it is drawn with. A name contributes
     each of its words to the comparison separately.
   - This is the contract P2-T06 maps UD's `Mr.` onto. The plan's
     "`Mr.` maps to `Mr`" now means the comparison token, not the label.
3. **Possessives.** A noun modifier may be a possessive:
   `{ "possessive": { "head": …, "modifiers": [ … ] } }`.
   - The head (noun, pronoun or name) is the possessive word as written
     ("Elizabeth's", "his", "King James's").
   - Its modifiers may be articles, adjectives (with their own adverbs,
     as on any adjective), attributive nouns and possessives, nested to
     the decoder's existing depth limit. Each possessive and each
     appositive level counts toward that limit.
   - Its own type in the grammar admits only those modifiers, so a
     hand-built analysis cannot hold anything else (a restricted payload
     that lowers to the existing slant dependents).
   - It is drawn on a slant under its noun, as an adjective is. Its
     modifiers are drawn as modifiers of a modifier (P2-T02's parallel
     slant and leg), recursively.
   - Refused with the JSON path and "is not drawn yet" (owner,
     2026-12-04: what R&K draw and nothing more): a prepositional phrase
     inside a possessive, a coordination inside a possessive, an
     appositive on a possessive, a compound possessor (a `conjuncts`
     key), and a possessive as a conjunct of a coordinated modifier.
4. **Simple appositives.** A noun phrase may carry
   `"appositive": <noun phrase>`.
   - **Text.** After the noun's words on the same slot of line, the
     appositive is one label: "(", a space, the appositive's words, a
     space, ")". The design puts the parentheses in its label, and the
     space is the font's own space advance. A word space separates the
     noun's last word from "(".
   - **Modifiers.** The appositive's modifiers hang under the
     appositive's words, starting under its first word and following
     the same attachment rules as any slot's branches. The noun's
     modifiers hang under the noun's words.
   - **When the two groups compete** (owner, 2026-12-04: push the
     appositive right). The gap between the noun's words and "(" is a
     word space unless the noun's branches need more. Then it grows
     until the appositive's first branch attaches under the appositive's
     first word, clear of the noun's branches by the existing fit
     (Kennedy's, with the existing margin). Neither group's modifiers
     ever hang under the other group's words.
   - **The line.** The stretch of line covers both groups, with the
     padding at each end, and is drawn as one stroke.
   - **Where allowed.** An appositive may stand on any noun phrase drawn
     on a level line: a subject, a direct object, an object of a
     preposition, or a conjunct of a fork.
   - **Refused** with the JSON path and "is not drawn yet": an appositive
     on an appositive, an appositive on a possessive (ruling 3), and a
     coordinated appositive (`"appositive": { "conjuncts": … }`), whose
     message adds "(P2-T05b)".
5. **Spacing and descenders.** Every new space is a fraction of the em
   or a metric of the font (owner's standing preference). The
   appositive's label, parentheses included, is measured by the
   text-metrics capability and gives descender boxes like any label.
   Slants hanging from the line clear them (P2-T04d), and the clearance
   oracle checks them.
6. **Nothing else changes.** A slot with no appositive keeps its
   measurement, its labels and its primitive order. Every SVG listed in
   `test/fixtures/p2-t05-svg-baseline.json` keeps its exact bytes: a
   test reads that file and compares each listed path's SHA-256 after
   `npm run gallery`. It must fail for one changed byte and for a
   missing listed path, shown on a scratch copy.
7. **Format and docs.**
   - JSON v2 gains the `name` head, the `possessive` modifier and the
     `appositive` field.
   - The skill's `format.md` and `examples.md`, the grammar primer and
     the skill's decline list change to match. Each change comes with an
     example that decodes, validates and renders, and says what the
     construct is in plain words, since developers may lack grammatical
     knowledge.
   - The examples gate (`scripts/examples-constructs.mjs`) gains
     required entries for names, possessives, nested possessives and
     appositives, with must-fail and near-miss cases, and keeps every
     existing check. This is the one gate change this task authorizes.
8. **Corpus and gallery.**
   - Rows C10, C20, C21, C22, C24, C25 and C26 become
     `docs/corpus/phase-2/<row>.json`, holding the reference analyses
     below. They join `Test.Corpus` with analyses built by hand. In the
     same change, the corpus inventory (`trancheDrawn` and the coverage
     table in `docs/corpus/phase-2.md`) includes P2-T05 and marks C23
     and the mixed golden case as P2-T05b.
   - `docs/corpus/phase-2.md` gets a scan-check paragraph for these
     rows, taken from "What the sources draw" above.
   - Gallery entries `name`, `possessive`, `nested-possessive` and
     `appositive`, with their panels, are written by `npm run gallery`
     and linked from `docs/gallery/README.md`, as the gallery test
     requires.

### Reference analyses (JSON v2)

C10, "The body of the great Napoleon was carried back from St. Helena to
France.":

```json
{ "subject": { "head": { "noun": "body" }, "modifiers": [
    { "article": "The" },
    { "phrase": { "preposition": "of", "object": {
        "head": { "noun": "Napoleon" },
        "modifiers": [{ "article": "the" }, { "adjective": "great" }] } } } ] },
  "predicate": { "verb": { "words": ["was", "carried"], "modifiers": [
    { "adverb": "back" },
    { "phrase": { "preposition": "from", "object": { "head": { "name": ["St.", "Helena"] } } } },
    { "phrase": { "preposition": "to", "object": { "head": { "noun": "France" } } } } ] } } }
```

C20, "Elizabeth's favorite, Raleigh, was beheaded by James I.":

```json
{ "subject": { "head": { "noun": "favorite" },
    "modifiers": [{ "possessive": { "head": { "noun": "Elizabeth's" } } }],
    "appositive": { "head": { "noun": "Raleigh" } } },
  "predicate": { "verb": { "words": ["was", "beheaded"], "modifiers": [
    { "phrase": { "preposition": "by", "object": { "head": { "name": ["James", "I"] } } } } ] } } }
```

C21, "St. Paul, the apostle, was beheaded in the reign of Nero.":

```json
{ "subject": { "head": { "name": ["St.", "Paul"] },
    "appositive": { "head": { "noun": "apostle" }, "modifiers": [{ "article": "the" }] } },
  "predicate": { "verb": { "words": ["was", "beheaded"], "modifiers": [
    { "phrase": { "preposition": "in", "object": {
        "head": { "noun": "reign" }, "modifiers": [
          { "article": "the" },
          { "phrase": { "preposition": "of", "object": { "head": { "noun": "Nero" } } } } ] } } } ] } } }
```

C22, "John, the beloved disciple, lay on his Master's breast.":

```json
{ "subject": { "head": { "noun": "John" },
    "appositive": { "head": { "noun": "disciple" },
      "modifiers": [{ "article": "the" }, { "adjective": "beloved" }] } },
  "predicate": { "verb": { "words": ["lay"], "modifiers": [
    { "phrase": { "preposition": "on", "object": {
        "head": { "noun": "breast" }, "modifiers": [
          { "possessive": { "head": { "noun": "Master's" },
              "modifiers": [{ "possessive": { "head": { "pronoun": "his" } } }] } } ] } } } ] } } }
```

C24, "A fool's bolt is soon shot.":

```json
{ "subject": { "head": { "noun": "bolt" }, "modifiers": [
    { "possessive": { "head": { "noun": "fool's" }, "modifiers": [{ "article": "A" }] } } ] },
  "predicate": { "verb": { "words": ["is", "shot"], "modifiers": [{ "adverb": "soon" }] } } }
```

C25, "The best features of King James's translation of the Bible are
derived from Tyndale's version.":

```json
{ "subject": { "head": { "noun": "features" }, "modifiers": [
    { "article": "The" }, { "adjective": "best" },
    { "phrase": { "preposition": "of", "object": {
        "head": { "noun": "translation" }, "modifiers": [
          { "possessive": { "head": { "name": ["King", "James's"] } } },
          { "phrase": { "preposition": "of", "object": {
              "head": { "noun": "Bible" }, "modifiers": [{ "article": "the" }] } } } ] } } } ] },
  "predicate": { "verb": { "words": ["are", "derived"], "modifiers": [
    { "phrase": { "preposition": "from", "object": {
        "head": { "noun": "version" },
        "modifiers": [{ "possessive": { "head": { "noun": "Tyndale's" } } }] } } } ] } } }
```

C26, "The old, historic Charter Oak was blown down.":

```json
{ "subject": { "head": { "name": ["Charter", "Oak"] }, "modifiers": [
    { "article": "The" }, { "adjective": "old" }, { "adjective": "historic" } ] },
  "predicate": { "verb": { "words": ["was", "blown"], "modifiers": [{ "adverb": "down" }] } } }
```

Each file wraps its analysis as the other rows do:
`{ "format": 2, "sentence": …, "alternatives": [ <analysis> ] }`. The
verb and modifier spellings above follow the existing rows (checked by
the draft's review). C10 and C21 validate only with ruling 2.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| Each of the seven rows decodes to its hand-built analysis, validates, renders in EB Garamond and passes the bounds and clearance oracle. | Rows checked only for decoding. |
| C10 and C21 validate with "St." in the analysis and draw "St. Helena", "St. Paul". | A validator that drops the period from the label, or refuses the row. |
| A word ending in "," or "..", an unmatched period, a missing name word and a repeated name word are each refused or reported as a mismatch, as before. | A validator that strips any punctuation from analysis words. |
| Every analysis in the corpus, gallery and tests that validated before still validates, with the same failures for those that did not. | A changed comparison for ordinary words. |
| A name is one label with single spaces, measured as one string. | Words drawn as separate labels; two spaces. |
| `{ "name": [] }`, `["St.", ""]` and `["St. Paul"]` are each refused with the path; `["Love"]` is accepted. | An empty or spaced word accepted; a one-word name refused. |
| A possessive draws on a slant under its noun. Its article or possessive draws on a parallel slant with a leg (C22's "his", C24's "A"), and so does a possessive's adjective with its adverb (a grandchild), checked against P2-T02's leg geometry. | A nested possessive drawn as a second slant from the noun. |
| Each refusal of ruling 3 names its exact path and "is not drawn yet": a phrase, a coordination and an appositive inside a possessive, a compound possessor, and a possessive as a conjunct of a coordinated modifier. | Any of them accepted, or refused without the path. |
| The depth limit counts possessive and appositive levels: an analysis one level under the limit decodes; one at the limit is refused with the existing message. | Possessives that escape the depth limit. |
| A noun with its own modifiers and an appositive with its own modifiers: the labels are noun words then one appositive label "( words )", on one baseline, on one stroke of line; each group's slants start under its own words; the gap before "(" is one word space. | The appositive's modifiers hung under the noun; separate parenthesis labels; two strokes. |
| A noun whose wide branch reaches past where "(" would stand pushes the appositive right until its first branch attaches under its first word, clear of the noun's branches; one unit less of gap fails the oracle or the attachment check. | A fixed gap with the appositive's branch hung past ")". |
| Appositives on a direct object, an object of a preposition and a fork's conjunct draw with the oracle clean. | Only subject appositives tested. |
| An appositive on an appositive, on a possessive, and a coordinated appositive are each refused with the path ("(P2-T05b)" for the last). | Any of them accepted. |
| Under a fixed metric with planted descender boxes, a slant under the appositive clears a descender in the appositive's word and one in each parenthesis, three separate cases. EB Garamond covers the complete path. | Descenders of the appositive label ignored. |
| Generated analyses with names, possessives (nested two deep) and appositives, under the fixed metric and EB Garamond, draw with no fault. The test asserts that the generator emitted each construct at least once (slow tier if slow). | A generator that emits only the old forms. |
| Every SVG in `test/fixtures/p2-t05-svg-baseline.json` keeps its bytes after `npm run gallery`; the check fails on a scratch copy with one changed byte and with one missing path. | Gallery regeneration that rewrites an old drawing unnoticed. |
| The examples gate requires the four new constructs and fails on a broken or missing example of each. | Docs with examples nobody decodes. |
| Every new test is shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes`,
   `readable-functional-code`, `compose-published-primitives` and
   `gate-integrity`. Do not edit `AGENTS.md`, `CLAUDE.md`, `.claude/`,
   `.agents/`, `tools/`, `.githooks/`, `.github/`, `web/`, `assets/` or
   `docs/plans/`.
2. Read `Domain.Grammar` and its submodules (`Head`, `Modifier`,
   `Adverb`), `Domain.Diagram`, `Format.Analysis` and its submodules,
   `Features.Validate`, `Features.Notation`, `Features.Layout.Slot`,
   `Attachments`, `Hanging`, `Leg`, `Branch`, `Line`, `PhraseObject`,
   `Descenders`, `LineDescenders`, `Test.Corpus`,
   `Test.Format.AnalysisLater`, `Test.DrawingChecks`, `Test.OwnLine`,
   `Test.Metrics`, `scripts/examples-constructs.mjs`,
   `scripts/gallery-write.mjs`, `scripts/gallery.test.mjs`,
   `skills/pinnule-analysis/` and `docs/grammar-primer.md`.
3. Work test-first. No new packages. Reuse P2-T02's leg for possessives'
   modifiers and the slot and fit machinery for the appositive. A layout
   rule with no published source says so in its module header.
4. Write the four gallery entries with `npm run gallery` and list them in
   the handoff, so the supervising session can send previews to the
   owner.
5. Run `npm run gallery` after drawings change and `npm run format`
   before handing off. Then run `npm run check`, `npm run test`,
   `npm run test:slow`, `node scripts/style.mjs` and `npm run denylist`.
   All must pass. In this sandbox `npm run check` has stopped at
   `negative.mjs` on a harness-made `.claude` directory. If it stops,
   say where and which gates did not run, and the supervising session
   runs the owner's check outside the sandbox after every step. Report
   any command you could not run as not run, never as passed.

### Rules

- No sentence-specific coordinates or special cases.
- American spelling everywhere (`scripts/spelling.mjs`, in `check`).
- No lint-disable comments and no warnings. Change no gate beyond ruling
  7's examples-gate entries and the baseline check of ruling 6. If a
  gate blocks you, stop and report.
- Probes and scratch files go under `.build/`, never under `src/` or
  `test/`. A step cannot delete files, and a stray module fails the
  tiers and style gates.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: files, commands with their results
  and causes, denied commands, mutants, and every drawing added. If any
  existing drawing changed, that is a failure to report.
