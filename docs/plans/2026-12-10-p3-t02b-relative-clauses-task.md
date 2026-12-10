# P3-T02b: relative clauses

## Task

The second half of P3-T02 (`docs/plans/2026-12-06-phase-3-plan.md`;
design `docs/plans/2026-12-06-phase-3-design.md`, "The grammar AST",
"Ports and anchors" and "Rays, the shelf, and where pending clauses
stop"; notation reference 2.19). It draws relative clauses end to end on
the connector layout P3-T02a built (`Domain.Shear`, the fragment's
`ports`, `rays`, `shelf` and `pending`, `Features.Layout.Connector`,
`placePending`, `lengthenToClearRay`): the grammar, the format, the
refusals, the notation, the layout callers, the skill, the primer and
the gallery.

It takes corpus rows D08 to D11, D15 and D16 and supplemental fixtures
DS03 to DS07 (`docs/corpus/phase-3.md`), and the refusal fixture "I know
the man that I met who lives here."

**Scope** (owner, 2026-12-10). The plan gave P3-T02b D08 to D16 and
DS03 to DS10. The owner narrowed it:
- DS08 ("To find the man who did it is hard") and DS09 ("To speak
  kindly is wise") need pedestals, and DS10 ("The man who called left,
  and his wife stayed") needs compound sentences. The plan's Review
  Focus already pins them to P3-T03 (F-B, R2-7) and P3-T10 (R2-2). They
  move there.
- D12 ("whose"), D13 ("where") and D14 ("when") each need a new shape
  (the dotted leg to the slant's foot; the solid slant standing above
  the clause line, continued by the connector) with its own previews.
  They move to a P3-T02c, which opens after this tranche lands, with the
  2026-12-09 notation rulings for "whose", "where" and "when" carried
  there unchanged.

The plan's tranche table and the corpus file record the move; both are
committed with this task file, before the session opens.

### Before the session (done by the supervising session)

- `test/fixtures/p2-t05-svg-baseline.json` now pins every SVG committed
  at this tranche's base, 147 files (P3-T01's twelve complement
  drawings were missing from it), and `scripts/svg-baseline.test.mjs`
  pins the count at 147 (owner approval with this file).
- The Codex task review of this file (task-review mxhnhlf2-e4udca,
  F1 to F15) is settled in the text below.

P3-T02a took four correction rounds on layout alone; this tranche adds
grammar, format, notation and docs on top, so it is kept to the relative
pronouns (written and understood) and the understood antecedent.

### What the sources draw (scan check, 2026-12-09)

Recorded in the corpus file; HL pp. 102 to 106 (scans n117 to n121).
- **D08** (HL 59.1, p. 102): the dependent clause on its own baseline
  below; the dotted connector runs from under "They" to the right end of
  the stretch of line holding "that", just before the clause's subject
  divider. The port rule (R2-1) holds for a subject relative (G3
  settled).
- **D11** (59.8, p. 103): the connector runs from under "place",
  parallel to the slants, to the right end of the horizontal holding
  "which", clear of "you | referred". D10 (59.11) is drawn "similar to
  (8)" (p. 104).
- **D15** (60.3, p. 105): no printed diagram; "The connecting pronoun
  that is omitted" (60.1). The understood relative is "(that)" (owner
  ruling, 2026-12-09).
- **D16** (60.5, p. 105): R&K write "x" on the object slot. The default
  notation (decision 0002) writes the understood word, "(thing)" (owner
  ruling, 2026-12-09).

### Owner rulings for this task (do not reopen; approved 2026-12-10)

1. **Grammar.** `Domain.Grammar` gains:
   - a noun modifier `RelativeClause Clause`. A clause now refers to a
     nominal and a nominal to a clause; PureScript refuses module
     cycles, so the types that refer to each other share one module (or
     the builder's equivalent), said in its header;
   - a head `Relative String`, the relative pronoun, any word the
     analyst writes (owner, 2026-12-10), as `noun` and `pronoun` take
     any word; the check compares it with the sentence as for any word;
   - an understood head, `Understood Head`, drawn as its word in
     parentheses and never counted as written (`validate` keeps its
     multiset check over written words). This tranche admits it only as
     an understood relative ("(that)", D15) and an understood antecedent
     noun ("(thing)", D16); P3-T07 opens it to every slot.

   **The one-relative-word invariant**: a relative clause holds exactly
   one relative word, written or understood, outside any relative clause
   nested in it; a relative word appears nowhere else, including the
   sentence's own clause. A smart constructor checks it, so an analysis
   built in code is held to it as a decoded one is; the constructor is
   hidden, and a compile-failure case in `negative/` shows it.

   **Where they may stand** (owner, 2026-12-10):
   - a relative clause is a modifier of any noun phrase's own
     modifiers: a subject, an object, a complement, a phrase's object,
     including a phrase's object inside coordinated modifiers ("by X
     and with Y"), and a noun phrase inside another relative clause;
   - a relative word is the head of a noun phrase that is the clause's
     subject, object, complement or a phrase's object;
   - refused: a relative clause that is itself an item of coordinated
     modifiers (G1); a relative clause on an appositive's head; a
     relative word inside an appositive or a possessive (the possessive
     relative, "whose", is P3-T02c's).
2. **Spelling** (format 2, additions only; every existing analysis
   decodes unchanged):
   - a relative clause, as a noun modifier: `{ "relativeClause": {
     "subject": …, "predicate": … } }`, its clause written as an
     alternative is;
   - a relative pronoun, as a head: `{ "relative": "who" }`;
   - an understood head, wrapping the head it stands for: `{
     "understood": { "relative": "that" } }`, `{ "understood": { "noun":
     "thing" } }`. This matches the understood joiner's key (`{
     "understood": "and" }`), and P3-T07's "(you)" is then `{
     "understood": { "pronoun": "you" } }` with no new key.
3. **Refusals**, each at its JSON path with the message given:
   - two relative clauses on one antecedent (R2-9, G1): "two relative
     clauses on one antecedent are not drawn yet";
   - a relative clause that is itself an item of coordinated modifiers
     (G1, D60): "joined relative clauses are not drawn yet";
   - a relative clause on an appositive's head: "a relative clause on an
     appositive is not drawn yet"; a relative word inside an appositive
     or a possessive: "a relative word here is not drawn yet";
   - a relative clause among a compound nominal's `shared` modifiers
     ("the frogs and worms that would injure the dikes", D51, until
     P3-T08 takes it): "a relative clause on a compound antecedent is
     not drawn yet";
   - a relative clause with no relative word: "a relative clause needs
     one relative word"; with two or more: "a relative clause has one
     relative word", at the second;
   - a relative word outside a relative clause: "a relative word belongs
     in a relative clause";
   - an understood head anywhere but a relative pronoun or an
     antecedent noun with a relative clause: "an understood word here is
     not drawn yet" (P3-T07).

   Each refusal is at the path of the offending value: for two relative
   clauses on one antecedent, the second `relativeClause`; for two
   relative words, the second. The refusal fixture is "I know the man
   that I met who lives here." with both clauses as sibling modifiers of
   "man". A malformed field beside a refused one is reported too, as the
   decoders already collect sibling failures; each refusal is reported
   once. At the CLI a refused analysis draws nothing and exits with the
   failure.
4. **Notation.** `Features.Notation` maps a relative clause to a pending
   clause of its antecedent's slot:
   - the clause is drawn on its own baseline as a sentence's clause is,
     below its antecedent's level, by `placePending`: its connector runs
     down and to the right along (3, 4) to its port, and its body may
     reach left of the anchor;
   - its drop is the least multiple of 4 units at which it clears
     everything placed so far at its level (`placePending`);
   - the anchor is the leftmost point on the antecedent's line under its
     word whose downward ray clears the slot's own strokes, the subject
     divider's drop included (R2-21); if none does, the antecedent's line
     is lengthened until one does;
   - the port is the right end of the line holding the relative word
     (its subject, object or complement stretch, or a phrase's
     horizontal), lengthened by `lengthenToClearRay` until its upward ray
     clears the clause (R2-1, D08, D11);
   - the connector is the dotted stroke `placePending` draws, in the
     style's existing connector stroke (`Layout.Settings`); no new dash;
   - the dependent clause's baseline is drawn in the style's existing
     modifier-line stroke, lighter than the principal baseline, as the
     scan draws it (D08, p. 102). No new constant is expected; the owner
     sees the previews before the review gate, and a change the owner
     asks for applies to relative clauses only, keeping every pinned SVG's
     bytes.
5. **Stopping levels.** A pending clause is placed at the nearest
   enclosing clause (the sentence's or a relative clause) or fork
   conjunct (DS05, F-C). At a fork conjunct the clause is hung inside the
   conjunct's fragment, and the fork then stacks its conjuncts as it
   does today, vertically, so the next conjunct clears the conjunct with
   its clause. An antecedent on a fork's merged segment is outside every
   conjunct (refused by ruling 3 in this tranche).
   Pedestals (P3-T03) and independent elements (P3-T07) become stopping
   levels later, through the same `placePending`.
6. **The bridge is unchanged.** `acl:relcl` stays refused with its
   current message until P3-T11. Its tests must not change.
7. **Docs.** The skill (`skills/pinnule-analysis/`) teaches relative
   clauses (written and understood relative, understood antecedent) and
   narrows its decline list to match: clauses other than relative ones
   stay declined, as do "whose", "where" and "when" until P3-T02c. It
   uses examples of its own, none of D01 to D61, DS01 to DS10 or DH01 to
   DH15. The primer gains a section. Four named, runnable examples are
   added to both the skill and the primer, with a gallery JSON each, and
   the examples gate requires them:
   - `relative-clause`: a relative pronoun as the clause's subject;
   - `relative-object`: a relative pronoun as the clause's object;
   - `relative-phrase-object`: a relative pronoun as a phrase's object;
   - `understood-relative`: an understood relative, `{ "understood": {
     "relative": … } }`.

   The gate's own tests change with it: the pinned count of required
   names (37 today) and of wrong-shape findings rise by four, each new
   name gets a missing probe and a wrong-shape probe, and a valid
   example under the right name with the relative in the wrong role (an
   ordinary object beside a subject relative; a relative found only in a
   clause nested deeper) is a finding.
8. **Carried work.**
   - P3-T01b's Codex gate findings (plan, "Follow-ups"): F1, the
     subjective-complement refusal hidden by a malformed
     `objectiveComplement` beside a `sharedObject`, reported exactly
     once; F2, rename `Test.Features.LayoutPhraseTiming`'s child-process
     describe so the timing report no longer sums it with
     `LayoutCoordinatedCount`'s; F3, record in `LayoutPhraseTiming`'s
     header which mutant makes each of `onlyChain`, `widenedChain` and
     `applesNested` fail and which guard catches it.
   - P3-T02a's performance follow-up: a fast path in `fit`, `fitBelow`
     and `merge` (`Domain.Reserve`, `Domain.ReserveBelow`) when neither
     side has rays, giving exactly what the general path gives; the
     slow tier remeasured and reported against P3-T02a's numbers by
     describe (generated coordinated modifiers 127 to 182 s; forks 10.6
     to 15.7 s; fast tier 41 to 50 s).
   - P3-T02a's nested-port refusal (Codex re-gate F3): a nested clause's
     anchor just left of the outer clause's port is refused
     (`ConnectorCrossesRay`). If any row here, or any admissible input of
     the generated property, meets it, the port rule also clears the
     clause's own anchors' rays; otherwise it stays a follow-up. The
     low-level test that refuses a connector actually crossing a ray
     stays.
   - The bridge: a new probe pins today's refusal of `acl:relcl` (its
     kind, the word it names and its wording), beside the unchanged
     bridge tests.

### Reference analyses (JSON v2, spelling of ruling 2)

Each file wraps its analysis as the earlier rows do: `{ "format": 2,
"sentence": …, "alternatives": [ <analysis> ] }`.

D08, "They that touch pitch will be defiled.":

```json
{ "subject": { "head": { "pronoun": "They" }, "modifiers": [
    { "relativeClause": {
        "subject": { "head": { "relative": "that" } },
        "predicate": { "verb": { "words": ["touch"] },
          "directObject": { "head": { "noun": "pitch" } } } } } ] },
  "predicate": { "verb": { "words": ["will", "be", "defiled"] } } }
```

D09, "The thirteen colonies were welded together by the measures which
Samuel Adams framed.":

```json
{ "subject": { "head": { "noun": "colonies" },
    "modifiers": [{ "article": "The" }, { "adjective": "thirteen" }] },
  "predicate": { "verb": { "words": ["were", "welded"], "modifiers": [
      { "adverb": "together" },
      { "phrase": { "preposition": "by", "object": {
          "head": { "noun": "measures" }, "modifiers": [
            { "article": "the" },
            { "relativeClause": {
                "subject": { "head": { "name": ["Samuel", "Adams"] } },
                "predicate": { "verb": { "words": ["framed"] },
                  "directObject": { "head": { "relative": "which" } } } } } ] } } } ] } } }
```

D10, "She that I spoke to was blind.":

```json
{ "subject": { "head": { "pronoun": "She" }, "modifiers": [
    { "relativeClause": {
        "subject": { "head": { "pronoun": "I" } },
        "predicate": { "verb": { "words": ["spoke"], "modifiers": [
            { "phrase": { "preposition": "to",
                "object": { "head": { "relative": "that" } } } } ] } } } } ] },
  "predicate": { "verb": { "words": ["was"] },
    "subjectiveComplement": { "adjective": "blind" } } }
```

D11, "I found the place to which you referred.":

```json
{ "subject": { "head": { "pronoun": "I" } },
  "predicate": { "verb": { "words": ["found"] },
    "directObject": { "head": { "noun": "place" }, "modifiers": [
      { "article": "the" },
      { "relativeClause": {
          "subject": { "head": { "pronoun": "you" } },
          "predicate": { "verb": { "words": ["referred"], "modifiers": [
              { "phrase": { "preposition": "to",
                  "object": { "head": { "relative": "which" } } } } ] } } } } ] } } }
```

D15, "Socrates was one of the greatest sages the world ever saw.":

```json
{ "subject": { "head": { "name": ["Socrates"] } },
  "predicate": { "verb": { "words": ["was"] },
    "subjectiveComplement": { "head": { "pronoun": "one" }, "modifiers": [
      { "phrase": { "preposition": "of", "object": {
          "head": { "noun": "sages" }, "modifiers": [
            { "article": "the" }, { "adjective": "greatest" },
            { "relativeClause": {
                "subject": { "head": { "noun": "world" },
                  "modifiers": [{ "article": "the" }] },
                "predicate": { "verb": { "words": ["saw"],
                    "modifiers": [{ "adverb": "ever" }] },
                  "directObject": {
                    "head": { "understood": { "relative": "that" } } } } } } ] } } } ] } } }
```

D16, "He did what was right.":

```json
{ "subject": { "head": { "pronoun": "He" } },
  "predicate": { "verb": { "words": ["did"] },
    "directObject": { "head": { "understood": { "noun": "thing" } }, "modifiers": [
      { "relativeClause": {
          "subject": { "head": { "relative": "what" } },
          "predicate": { "verb": { "words": ["was"] },
            "subjectiveComplement": { "adjective": "right" } } } } ] } } }
```

All eleven reference files are written: the six above, and DS03 to
DS07 by the builder in the same spelling, checked by the supervising
session against the design's distinguishing examples. The Phase 3 corpus
reader learns the DS IDs, and the corpus spec requires D08 to D11, D15,
D16 and DS03 to DS07, with DS08 to DS10 and D12 to D14 left to their
tranches: DS03 "The man whom I saw left." (object relative, the port
beside the object divider, R2-1); DS04 "He who hesitates is lost." (the
anchor beside the subject divider, R2-21); DS05 "The man who knows and
the woman agreed." (a clause stopping at a fork conjunct, F-C); DS06 "Men
who wrote long letters sat on chairs that broke." (anchors at different
depths, R2-3); DS07 "The dog that bit the man that owns the farm ran
away." (a relative clause inside a relative clause).

### Tests (each fact with a counterexample it must not pass)

Red first means the new test fails at its intended assertion, not on a
compile error or an unrelated refusal.

| Fact | Counterexample |
|---|---|
| Each of the eleven rows decodes to its hand-built analysis, validates, renders in EB Garamond, passes the bounds and clearance oracle, and passes the independent connector check (`Test.ConnectorChecks`) at every level, with the expected number of connectors. | Rows checked only for decoding; a connector crossing a divider, another connector or another clause body that the text-and-stroke oracle misses. |
| The dependent baseline is a solid stroke of modifier-line weight; each connector is dotted in the connector stroke, runs along (3, 4) and ends exactly on its anchor and its port; each drop is the least legal one (one lattice step less crosses). | A clause on a principal-weight line; a connector a fraction off its port; a drop deeper than needed. |
| D08: the port is the right end of the stretch holding "that", left of the clause's subject divider, and the stretch is the shortest whose port ray clears (one unit shorter crosses the label or the divider). | A port under the word's label; a port right of the divider; a needlessly long stretch. |
| D10, D11 and DS03: the port is the right end of the line holding the relative (a phrase's horizontal; DS03's object stretch, beside the object divider), clear of the phrase's own slant, the divider and the clause's baseline. | A connector ending at the relative's label; a port whose ray crosses the phrase slant or the divider. |
| DS04: the anchor under "He" is the leftmost point whose ray clears the subject divider's drop; the point one unit left crosses it; with no clear point the antecedent's line is lengthened (a built case). | An anchor whose ray crosses the divider; a clear anchor farther right than needed. |
| DS05: the clause on "man" is hung at the fork conjunct; the fork's lower conjunct and the completed fork clear it. Placing the clause at the sentence's level instead (mutant) fails the conjunct-level assertion. | The clause placed at the sentence's level across the fork. |
| Two clauses side by side with the left one wide, on real fragments through the real callers: no crossing; with the shelf off (mutant) the same case crosses. | A shelf-less placement passing. |
| DS06: both clauses placed with the shelf in sheared u, no crossing; the real-x shelf (mutant) is seen failing on this geometry, through `Test.ConnectorShelfOnly`'s harness if the rays would otherwise mask it. | A real-x shelf passing because the ray fit hides it. |
| DS07: the inner clause hangs at the outer relative clause's level; each connector appears once, attached to the expected baselines, and the inner connector clears the placed outer clause. | The inner clause placed at the sentence's level; a connector drawn twice. |
| D15 and D16 draw "(that)" and "(thing)" in parentheses and validate. A sentence with a written "that" and an understood "(that)" validates with the written one counted once; an analysis that matches the sentence only if the understood word counts is refused. | An understood word counted as written, or drawn bare. |
| A long relative clause on a one-word subject (Review Focus 1), generated: within bounds and nothing crosses. The two-attachment case above, not this one, shows what the shelf does. | A wide clause overlapping the predicate. |
| Each refusal of ruling 3 names its exact path, the found value and its message; it is reported once; a malformed sibling field is reported beside it; at the CLI nothing is drawn. Nearby accepted cases decode: relative clauses on two different antecedents, and a valid nested clause. | Any refusal accepted, drawn, reported twice, or refused without the path. |
| The invariant, for decoded and code-built analyses: no relative word, two relative words (written and understood mixed), and a relative word in the sentence's own clause are refused at their path; an outer clause with no relative of its own but a valid inner one is refused for the outer; a relative inside a nested clause counts for that clause only (DS07). | A nested relative counted for the outer clause. |
| The depth limit carries across a relative clause: entering a relative clause is one level; depth 32 decodes and 33 is refused with the existing message, on mixed chains through the clause's subject, verb modifiers, objects and complements. | A clause that restarts the count. |
| Every analysis in the corpus, gallery, skill, primer, README and tests that decoded and validated before still does, to the same tree (the hand-built references in `Test.Corpus` and the format tests compare trees), and every SVG in the 147-file baseline keeps its bytes. | A Phase 2 or P3-T01 drawing changed. |
| Generated analyses with relative clauses (subject, object and phrase-object relatives, understood relatives, nested clauses, clauses on fork conjuncts), under the fixed metric and EB Garamond: every generated input is accounted for (drawn and checked, or discarded and counted under a stated ceiling), each form is counted among the inputs that complete checking, and each drawn case passes the connector check with the expected connector count (slow tier if slow). | A generator that emits nested cases and discards them before checking. |
| The fast path equals the general path exactly on inputs with no rays, with rays on the left only, on the right only, and with shelves but no rays; it is taken only when neither side has rays (a mutant taking it with rays on one side fails). | A fast path taken when one side has rays. |
| P3-T01b F1: a part's own `directObject` and a malformed `objectiveComplement` beside a `sharedObject` report the subjective-complement refusal exactly once; a valid-objective neighbor reports nothing new. F2: the timing report shows the two describes as two rows. F3: the header records the mutant and the guard for each of the three cases. | The refusal reported twice or not at all; one summed row. |
| The bridge's tests are unchanged and pass; the new probe pins `acl:relcl`'s refusal. | A bridge that starts reading relative clauses. |
| The examples gate requires the four new names in the skill and the primer, and fails on a missing, broken or wrong-role example of each. | Docs with examples nobody decodes. |
| Every new test is red first at its intended assertion, or, added after the code, fails on a mutant (made in an isolated copy under `.build/` as `test-first` describes, or in place and then reverted, the handoff saying which). | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes`,
   `readable-functional-code` and `decision-core-architecture`. Load
   `gate-integrity` when you change the examples gate or its tests, add
   the `negative/` case, or judge whether a green run counts as
   evidence. Do not edit `AGENTS.md`, `CLAUDE.md`, `.claude/`,
   `.agents/`, `tools/`, `.githooks/`, `.github/`, `web/`, `assets/` or
   `docs/plans/`.
2. Read the design sections named above, `Domain.Grammar` and its
   submodules, `Format.Analysis` and its submodules, `Format.Json.Object`,
   `Features.Validate`, `Features.Compare.Spelling`, `Features.Notation`,
   `Features.Layout.Connector` and the modules P3-T02a added
   (`Domain.Shear`, `Domain.Reserve`, `Domain.ReserveBelow`,
   `Domain.Shelf`, `Domain.Contact`, `Features.Layout.ConnectorStroke`,
   `Features.Layout.ConnectorPort`), `Test.Corpus`, `Test.CorpusTable`,
   `Test.CorpusPhaseThree`, `Test.DrawingChecks`, `Test.ConnectorChecks`,
   `Test.AnalysisEncoding`, `scripts/examples.mjs`,
   `scripts/examples-constructs.mjs` and their tests,
   `skills/pinnule-analysis/` and `docs/grammar-primer.md`.
3. Work test-first. No new packages. The layout callers use
   `placePending` and `lengthenToClearRay`; add no second mechanism for
   placing a clause. A layout rule with no published source says so in
   its module header.
4. Expected changes beyond the new code, each keeping refusal paths,
   found values and sibling failures: the comparison spelling
   (`Features.Compare.Spelling`) and the test encoder
   (`Test.AnalysisEncoding`) learn the new constructors; the valid-key
   lists asserted in `Test.Format.AnalysisFailures`,
   `Test.Format.AnalysisCompoundStructure` and `Test.Program.Command`
   gain the new keys.
5. Write the eleven reference files, the four gallery JSONs and the
   examples, and run `npm run gallery`. Write the SVGs of D08, D11, D16,
   DS05 and DS06 under `.build/previews/` and list their paths in the
   handoff; the supervising session renders them to PNG (headless
   Chrome, EB Garamond loaded) and sends them to the owner before the
   review gate.
6. Run `npm run gallery` after drawings change and `npm run format`
   before handing off. Then run `npm run check`, `npm run test` (which
   includes the SVG baseline's gate test) and `npm run test:slow`, and
   `node scripts/style.mjs`. All must pass. The supervising session runs
   outside the sandbox what the sandbox cannot (P3-T02a's session ruling
   R1): `npm run denylist` (it reads the owner's private list), `node
   scripts/svg-baseline.mjs`, the owner's check and the bounded oracles
   in its state directory. The in-tree oracle is `Test.ConnectorChecks`.
   Report any command you could not run as not run, never as passed.

### Rules

- No sentence-specific coordinates or special cases.
- Domain and Features stay pure and total; a failure is a value in an
  open row.
- American spelling everywhere (`scripts/spelling.mjs`, in `check`).
- No lint-disable comments and no warnings. Gate changes are limited to
  the examples gate and its tests (ruling 7) and the `negative/` case
  (ruling 1). If any other gate blocks you, stop and report.
- The timing tests are counts and ratios (P3-T01b). If one fails, that
  is a real slowdown: report it with the numbers; never change a
  ceiling or a factor.
- Probes and scratch files go under `.build/`, never under `src/` or
  `test/`.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: files, commands with their results
  and causes, denied commands, mutants and where they were made, the
  drawings added, the preview paths and the slow tier's times by
  describe. If any existing drawing changed, that is a failure to
  report.
