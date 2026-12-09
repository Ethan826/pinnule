# P3-T01: complements

## Task

The first construct tranche of Phase 3
(`docs/plans/2026-12-06-phase-3-plan.md`; design
`docs/plans/2026-12-06-phase-3-design.md`, "Goals" and "The grammar AST";
notation reference 2.4, 2.5 and 2.18; decision 0002). It draws subjective
(attribute) complements and objective complements, simple, compound and
shared, with no pedestals: a phrase, verbal or clause as complement comes
in later tranches.

It takes corpus rows D01 to D07 (`docs/corpus/phase-3.md`).

### What the sources draw

The supervising session checked these on 2026-12-06 against the
archive.org scans (`higherlessonsine00alonrich`, page nN = printed page
+ 15; `keycontainingdia00reed`, nN = page + 9). The corpus file records
the check.

- **Subjective complement** (HL p. 51, 29.1): `Slang | is \ vulgar`.
  "The line standing for the attribute complement is, like the object
  line, a continuation of the predicate line; but notice that the line
  which separates the incomplete predicate from the complement slants
  toward the subject to show that the complement is an attribute of it."
  The divider stands on the baseline and leans back, up and to the left.
- **Its modifiers** (*Key* p. 51, 29.7): "life" behind the slanted
  divider, "the" and "of sentence" hanging from it as from any noun.
- **Compound complement** (*Key* p. 51, 29.2; p. 52, 30.2): a fork that
  opens after the slanted divider, a dotted joiner carrying "and"; a
  verb's own modifiers ("at midday") hang from the verb before the
  divider.
- **Shared complement** (*Key* p. 53, 30.11): the fork "tastes" /
  "smells" closes again before the slanted divider and "delicious", as a
  compound predicate closes before a shared object (HL 28.15).
- **Objective complement** (HL p. 54, 31.1; *Key* pp. 54 and 55): Reed
  and Kellogg write `made / queen | Victoria`. Decision 0002 makes the
  newer order the default: `made | Victoria \ queen`, the complement
  after the object behind a backslash leaning back toward the object.
  That backslash has the subjective divider's shape.
- **Compound objective complement** (*Key* p. 55, 31.10): R&K's fork
  "blunt" / "callous" closes before the object; in the default order the
  complement comes last, so its fork opens after the backslash.

### Before the session (done by the supervising session)

`test/fixtures/p2-t05-svg-baseline.json` now records the SHA-256 of
every SVG committed at this tranche's base, 135 files (the six P2-T05b
added are new to it). The file keeps its name, which
`scripts/svg-baseline.mjs` names; the supervisor commits it with this
task file.

### Owner rulings for this task (do not reopen; approved 2026-12-08)

1. **Spelling** (format 2, additions only). A predicate part (the
   predicate itself, or each conjunct of a compound predicate) may hold:
   - `"subjectiveComplement"`: an attribute, for a verb that links the
     subject to it ("is", "seems", "tastes", "grew");
   - `"objectiveComplement"`: an attribute, only beside a
     `"directObject"`, completing the verb and belonging to the object.

   An attribute is written as one of:
   - a noun phrase, `{ "head": … }`, as a direct object is written;
   - an adjective, `{ "adjective": "vulgar" }`, or the word object with
     adverb modifiers that P2-T02 defined (`{ "adjective": { "word":
     "insane", "modifiers": [{ "adverb": "really" }] } }`);
   - a compound, `{ "conjuncts": [ … ], "joiners": [ … ] }`, each
     conjunct a noun phrase or an adjective, mixed as the sentence has
     them, with the joiners of P2-T04 (`{ "conjunction": "and" }`,
     `{ "understood": "and" }`) and an optional `"correlative"`.

   A compound predicate may hold `"sharedComplement"`, a subjective
   complement every part shares (D05), beside or instead of `"shared"`
   modifiers. Every existing analysis decodes unchanged.
2. **Refusals**, each at its JSON path with the message given:
   - a prepositional phrase as an attribute, `{ "phrase": … }`: "a phrase
     as complement is not drawn yet" (owner ruling on corpus open item
     1, 2026-12-06);
   - `"objectiveComplement"` with no `"directObject"` beside it:
     "an objective complement needs a direct object";
   - `"subjectiveComplement"` beside a `"directObject"` or an
     `"objectiveComplement"`: "a subjective complement takes no object";
   - a part's own complement beside a `"sharedComplement"`, and a
     `"sharedComplement"` beside a `"sharedObject"`, as P2-T04 refuses a
     part's own object beside a shared one;
   - `"sharedComplement"` on a predicate that is not compound, as
     `"shared"` is refused there;
   - an `"objectiveComplement"` on a part of a predicate with a
     `"sharedObject"`: "an objective complement on a shared object is not
     drawn yet".
   An adjective attribute with a phrase modifier ("full of courage") or
   an introductory "as" stays refused as today (the word object takes
   adverbs only); both are in the corpus file's "Later" list.
3. **The complement divider.** One divider shape serves both
   complements: a stroke standing on the line at the end of the slot
   before it, leaning back (up and to the left) along the slant
   direction (−3, −4), rising the object divider's rise (7/8 em) rounded
   down to the 4-unit lattice so its end is an integer point. It is a
   new constructor of `Domain.Diagram.Divider`, `Complement Role`,
   documented with both uses. The divider's polygon is part of the
   extent, so the oracle checks it and slants hung from the slot before
   it clear it. Show the owner previews of D01, D06 and D07 before the
   rise is fixed (send the PNG paths in the handoff).
4. **Order on the baseline.** Subject | verb \ subjective complement.
   Subject | verb | object \ objective complement (decision 0002). A
   compound complement opens as a fork after its divider, as a compound
   object opens after the object divider (P2-T04). A shared complement
   follows the fork's closing apex, as a shared object does, behind the
   complement divider.
5. **Notation.** `Features.Notation` maps each complement to a slot
   behind a `Complement` divider; an adjective attribute is drawn on the
   line as a head word, its adverbs hanging from it on slants as a
   verb's adverbs hang (P2-T02's leg for their own modifiers). No
   sentence-specific geometry.
6. **The bridge is unchanged.** `cop` and `xcomp` stay refused with their
   current messages until P3-T11. Its tests must not change.
7. **Docs.** The skill (`skills/pinnule-analysis/`) teaches both
   complements and removes them from its decline list. It uses examples
   of its own, none of D01 to D61, DS01 to DS10 or DH01 to DH15. The
   primer gains a section with an example of each. The gallery gains
   `subjective-complement`, `compound-complement`, `shared-complement`
   and `objective-complement`, and the examples gate requires each. The
   format's "Keys for later" section changes only where this ruling
   changes it.

### Reference analyses (JSON v2)

Each file wraps its analysis as the Phase 2 rows do:
`{ "format": 2, "sentence": …, "alternatives": [ <analysis> ] }`.

D01, "Slang is vulgar.":

```json
{ "subject": { "head": { "noun": "Slang" } },
  "predicate": { "verb": { "words": ["is"] },
    "subjectiveComplement": { "adjective": "vulgar" } } }
```

D02, "The verb is the life of the sentence.":

```json
{ "subject": { "head": { "noun": "verb" }, "modifiers": [{ "article": "The" }] },
  "predicate": { "verb": { "words": ["is"] },
    "subjectiveComplement": { "head": { "noun": "life" }, "modifiers": [
      { "article": "the" },
      { "phrase": { "preposition": "of", "object": {
          "head": { "noun": "sentence" }, "modifiers": [{ "article": "the" }] } } } ] } } }
```

D03, "The sea is fascinating and treacherous.":

```json
{ "subject": { "head": { "noun": "sea" }, "modifiers": [{ "article": "The" }] },
  "predicate": { "verb": { "words": ["is"] },
    "subjectiveComplement": {
      "conjuncts": [{ "adjective": "fascinating" }, { "adjective": "treacherous" }],
      "joiners": [{ "conjunction": "and" }] } } }
```

D04, "The sun shines bright and hot at midday.":

```json
{ "subject": { "head": { "noun": "sun" }, "modifiers": [{ "article": "The" }] },
  "predicate": { "verb": { "words": ["shines"], "modifiers": [
      { "phrase": { "preposition": "at", "object": { "head": { "noun": "midday" } } } } ] },
    "subjectiveComplement": {
      "conjuncts": [{ "adjective": "bright" }, { "adjective": "hot" }],
      "joiners": [{ "conjunction": "and" }] } } }
```

D05, "The apple tastes and smells delicious.":

```json
{ "subject": { "head": { "noun": "apple" }, "modifiers": [{ "article": "The" }] },
  "predicate": {
    "conjuncts": [{ "verb": { "words": ["tastes"] } }, { "verb": { "words": ["smells"] } }],
    "joiners": [{ "conjunction": "and" }],
    "sharedComplement": { "adjective": "delicious" } } }
```

D06, "They made Victoria queen.":

```json
{ "subject": { "head": { "pronoun": "They" } },
  "predicate": { "verb": { "words": ["made"] },
    "directObject": { "head": { "noun": "Victoria" } },
    "objectiveComplement": { "head": { "noun": "queen" } } } }
```

D07, "Custom renders the feelings blunt and callous.":

```json
{ "subject": { "head": { "noun": "Custom" } },
  "predicate": { "verb": { "words": ["renders"] },
    "directObject": { "head": { "noun": "feelings" }, "modifiers": [{ "article": "the" }] },
    "objectiveComplement": {
      "conjuncts": [{ "adjective": "blunt" }, { "adjective": "callous" }],
      "joiners": [{ "conjunction": "and" }] } } }
```

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| Each of D01 to D07 decodes to its hand-built analysis, validates, renders in EB Garamond and passes the bounds and clearance oracle. | Rows checked only for decoding. |
| D01 draws `Slang | is \ vulgar`: one slot after the verb behind a `Complement` divider standing on the line and leaning up and to the left, its top an integer point on the (3, 4) lattice. | A vertical divider; a divider leaning forward; a divider crossing the line. |
| D06 draws the object before the complement: `made | Victoria \ queen`. | R&K's order, `made / queen | Victoria`, in the default notation. |
| D03 and D07 open a fork after the complement divider; D05's predicate fork closes before the divider and "delicious" follows it. | A shared complement drawn on each conjunct; a compound complement drawn as two slots. |
| An adjective complement with an adverb ("thought Hamlet really insane") hangs "really" on a slant from "insane", and a modifier of that adverb on P2-T02's leg. | The adverb drawn on the line, or under the verb. |
| A noun complement's modifiers and phrases hang from it as from an object (D02). | Its modifiers hung from the verb. |
| A slant hung from the verb never crosses the complement divider: a verb with a long adverb before a complement draws with the oracle clean, and one unit less of room fails the oracle. | A divider outside the extent. |
| Each refusal of ruling 2 names its exact path and its message: a phrase attribute, an objective complement without an object, a subjective complement beside an object, a part's complement beside a shared one, a shared complement beside a shared object, a shared complement on a single part, an objective complement with a shared object. | Any of them accepted, or refused without the path. |
| An adjective attribute with a phrase modifier and with an "as" word stays refused with today's message. | Either accepted. |
| Every analysis in the corpus, gallery, skill, primer, README and tests that decoded and validated before still does, to the same tree. | A Phase 2 analysis read differently. |
| The depth limit counts levels inside an attribute: one under the limit decodes, one at it is refused with the existing message. | Complements that escape the depth limit. |
| Generated analyses with subjective, objective, compound and shared complements, under the fixed metric and EB Garamond, draw with no fault; the test asserts each form was generated at least once (slow tier if slow). | A generator that never emits a complement. |
| Every SVG in `test/fixtures/p2-t05-svg-baseline.json` keeps its bytes after `npm run gallery`. | A gallery regeneration that rewrites an old drawing. |
| The bridge's tests are unchanged and pass; `cop` is still refused with its message. | A bridge that starts reading `cop`. |
| The examples gate requires the four new constructs and fails on a broken or missing example of each. | Docs with examples nobody decodes. |
| Every new test is shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes` and
   `readable-functional-code`. Load `gate-integrity` only if you write or
   change a gate (`scripts/`, `scripts/gates.test.mjs`, `negative/`),
   add an exemption, or judge whether a green run counts as evidence. Do
   not edit `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.agents/`, `tools/`,
   `.githooks/`, `.github/`, `web/`, `assets/` or `docs/plans/`.
2. Read `Domain.Grammar` and its submodules, `Domain.Diagram` and
   `Domain.Diagram.Divider`, `Format.Analysis` and its submodules
   (`Coordination`, `Nominal`, `Modifier`, `Later`), `Features.Validate`,
   `Features.Notation`, `Features.Layout.Line`, `Parts`, `Slot`, `Fork`
   and its neighbors, `Settings`, `Test.Corpus`, `Test.DrawingChecks`,
   `Test.OwnLine`, `scripts/examples-constructs.mjs`,
   `scripts/gallery-write.mjs`, `skills/pinnule-analysis/` and
   `docs/grammar-primer.md`.
3. Work test-first. No new packages. Reuse the fork, its rejoin and the
   object slot for complements; the new divider is the only new shape. A
   layout rule with no published source says so in its module header.
4. Write the four gallery entries with `npm run gallery`, render D01, D06
   and D07 to PNG previews under `.build/`, and list their paths in the
   handoff for the owner.
5. Run `npm run gallery` after drawings change and `npm run format`
   before handing off. Then run `npm run check`, `npm run test`,
   `npm run test:slow`, `node scripts/style.mjs`, `node
   scripts/svg-baseline.mjs` and `npm run denylist`. All must pass. If
   `npm run check` stops on the harness-made `.claude` directory, say
   where and which gates did not run; the supervising session runs the
   owner's check outside the sandbox. Report any command you could not
   run as not run, never as passed.

### Rules

- No sentence-specific coordinates or special cases.
- American spelling everywhere (`scripts/spelling.mjs`, in `check`).
- No lint-disable comments and no warnings. Change no gate beyond the
  examples gate's four new entries (ruling 7). If a gate blocks you, stop
  and report.
- The slow tier's timing tests measure wall-clock time and have failed
  under load (Phase 3 plan, "Follow-ups"). If one fails, rerun the slow
  tier once with nothing else running and report both results; never
  change a budget.
- Probes and scratch files go under `.build/`, never under `src/` or
  `test/`.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: files, commands with their results
  and causes, denied commands, mutants, the drawings added and the
  preview paths. If any existing drawing changed, that is a failure to
  report.
