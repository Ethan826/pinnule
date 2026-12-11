# P3-T02c: "whose", "where" and "when"

## Task

The last part of P3-T02 (`docs/plans/2026-12-06-phase-3-plan.md`; the
owner split it on 2026-12-09 and 2026-12-10). It adds the two relative
words P3-T02b left out, each with its own shape, on the relative-clause
machinery P3-T02b built (`Domain.Grammar.Tree`, `mkRelativeClause`, the
relative-word scopes in `Format.Analysis.Scope`, `ClauseLevel`,
`PortRun`, `PortFloor`, `placePending`):
- the relative possessive "whose", a noun modifier inside the clause;
- the relative adverbs "where" and "when", verb modifiers inside the
  clause.

It takes corpus rows D12 to D14 (`docs/corpus/phase-3.md`), and DS11
(owner, 2026-12-11) as a refusal fixture: "whose" is drawn on the
clause's subject only in this tranche (ruling 4).

Keep the tranche small. P3-T02b needed six correction rounds, most of
them for cases where `check` accepted an analysis that `render` refused;
this file asks for that property directly (ruling 6), and the owner
refused by name, for now, every position whose geometry is not yet
designed (ruling 3).

A Claude review of the draft (2026-12-11, while Codex was at its usage
limit) found F1 to F14, and the Codex task review (mxjh60p0-dxbev9)
found F1 to F13; both are settled in the text below.

### What the sources draw (scan check, 2026-12-09)

Recorded in the corpus file; HL pp. 104 to 106 (scans n119 to n121).
- **"whose"** (HL 59.16, p. 104, the pattern for D12): the connector
  runs from under the antecedent and ends at the foot of the "whose"
  slant by a short horizontal dotted leg, not at the slant's top: a
  connector parallel to the slant cannot end on it. (Owner ruling,
  2026-12-09.)
- **"where"** (D13, HL 60.12, p. 106): "The line representing where is
  made up of two parts": the solid part is a slant standing above the
  clause's line, its foot on the verb's line ("are deposited"), and the
  dotted connector continues it in a straight line up to "place". The
  port is the top of the solid part. D14 ("when") is the same construct.
  (Owner ruling, 2026-12-09.)

### Owner rulings for this task (do not reopen; approved 2026-12-11)

P3-T02b's session rulings that this work depends on, in full:
- **R9:** a relative word as the object of a phrase that is an item of
  coordinated modifiers is refused at the relative word's value: "a
  relative word in joined phrases is not drawn yet", in the decoder and
  the code-built check alike.
- **R11:** a relative word anywhere inside a conjunct of a compound
  nominal in a relative clause is refused at its value: "a relative word
  in a compound part is not drawn yet", decoder and code-built alike.
  R9's and the appositive's refusals win where they apply.
- An appositive's relative word: "a relative word here is not drawn
  yet"; a relative word outside any relative clause: "a relative word
  belongs in a relative clause", which wins over every other relative
  refusal.

1. **Grammar.** `Domain.Grammar` gains a noun modifier
   `RelativePossessive String` ("whose") and a verb modifier
   `RelativeAdverb String` ("where", "when"; any word the analyst
   writes, as `relative` takes any word). Each counts as the clause's
   one relative word under P3-T02b's invariant (`mkRelativeClause`).
   The skill teaches "whose", "where" and "when"; the format does not
   police the word.
2. **Spelling** (format 2, additions only): the same key as the
   relative pronoun, its role given by where it stands: `{ "relative":
   "whose" }` among a noun phrase's `modifiers`, `{ "relative": "where"
   }` among a verb's `modifiers`. `relative` is a *listed* key in both
   modifier choices, so the format's "one key" messages name it; the
   pinned key lists in the tests change accordingly (Steps, item 4).
3. **Refusals.** Every behavior P3-T02b shipped stays as it is: its
   refusals, their precedence and their paths, for relative pronouns and
   understood relatives alike (a pronoun in a compound predicate part's
   object, for example, still draws). The new words follow the same
   precedence ("belongs in a relative clause" first, then R9, then the
   appositive's, then R11), and then these, each at the new word's own
   path (`…modifiers[i].relative`, or `…shared[i].relative` among shared
   modifiers), decoder and code-built check alike:
   - **"whose" anywhere but among the modifiers of the relative
     clause's own subject** (owner, 2026-12-11; ruling 4): `a "whose"
     here is not drawn yet`. This covers a direct object, a complement,
     a phrase's object (DS11), a nested noun phrase, and a compound
     nominal's `shared` modifiers (where R11's message takes it instead
     when R11 applies).
   - **"where" or "when" anywhere but among the modifiers of the
     relative clause's own (single) verb**: on a compound predicate (its
     `shared` modifiers or any part's verb), "a relative adverb on a
     compound predicate is not drawn yet" (owner, 2026-12-11);
     elsewhere, "a relative adverb here is not drawn yet".
   - **"whose" on a compound predicate's part** (an object or complement
     of a part): `a "whose" here is not drawn yet` (the first bullet).
   - **"where", "when" or "whose" directly as an item of coordinated
     modifiers** (`{ "coordinated": { "conjuncts": [{ "relative":
     "where" }, …] } }`, noun or verb side): R9's message, at the item's
     `relative`.
   - **Decoder-only positions** (the types cannot hold them): `relative`
     among an adjective's, an adverb's, a preposition's or a
     possessive's own `modifiers` is refused as an unlisted key with "a
     relative word here is not drawn yet".
   - **"whose" written as a possessive's head** (`{ "possessive": {
     "head": { "relative": "whose" } } }`), which P3-T02b refuses as "a
     relative word here is not drawn yet": inside a relative clause its
     message becomes `write "whose" as { "relative": "whose" } among the
     noun's modifiers`, at the same path; outside one, "belongs in a
     relative clause" still wins.
   - Two relative words in one clause (a pronoun and "whose", "whose"
     and "where", and so on) are refused as today: "a relative clause
     has one relative word", at the second in tree order.

   **Diagnostics.** As in P3-T02b, a clause whose only relative word is
   refused also reports "a relative clause needs one relative word" at
   the clause; a clause with an admitted word and a misplaced one
   reports only the misplaced one. Each refusal is reported once, with
   its found value; a malformed sibling field is reported beside it. An
   invalid code-built clause is tested through `mkRelativeClause`
   itself. Any written spelling is accepted where the word is admitted
   ("Whose", "WHERE").
4. **Notation: "whose"** (on the clause's subject only). The word hangs
   on a slant under the subject as a possessive does, and it is the
   subject's leftmost slant (drawn before the subject's other
   modifiers). The connector runs along (3, 4) from the anchor to the
   port, then a horizontal dotted leg runs right from the port to the
   slant's foot, touching it there (the leg's one intended contact).
   - **The port** is on the foot's level, at the u of the clause's
     leftmost stroke or label at or above that level, less the
     connector's clearance (its reach and the gap, as P3-T02a's port rule
     uses), or farther left if the owner's minimum leg length needs it.
     Since "whose" is the leftmost slant and nothing of the clause
     reaches left of the line's start below it, the leg crosses nothing
     by construction; a test asserts it. This adapts P3-T02a's port rule
     (`ConnectorPort`) to search leftward along a horizontal; the module
     header says so.
   - **Lattice.** The port and the foot are integer points; the drop
     stays a multiple of 4 units, as `placePending` requires; the leg's
     length is a whole number of units.
   - `Test.ConnectorChecks` already excepts a level line through a
     connector's end, so the leg needs no oracle change.
5. **Notation: "where" and "when"** (on the clause's own verb only). On
   the clause's line the order is: the subject, the subject–predicate
   divider, the foot of a solid slant standing above the line, then the
   verb's words, which start after the slant and its word by the text
   gap; dividers after the verb move right with them, and the line
   lengthens as needed (owner, 2026-12-11). The slant leans up and to the
   left along (−3, −4), is the modifier-slant stroke, and carries its
   word on its upper-right side as a slant does. Its length is max(the
   owner's minimum, what its word needs).
   - **The foot** is the leftmost integer point on the line, right of
     the divider, at which all three clear every stroke and label of the
     clause: the slant, its word, and the port's upward ray (the
     connector's continuation, vertical in u, with the connector's
     clearance). A compound subject's upper tine can block the
     continuation where the slant and its word would fit; a test shows
     that case moving the foot right.
   - **The port** is the slant's top, an integer point; the connector
     continues the slant in a straight line to the anchor.
   - `Test.ConnectorChecks` already passes the collinear joint where the
     slant meets the connector (butt-capped strokes share an edge, not
     an interior: the Codex task review checked it) and fails an angled
     joint and an overlap past the port. No oracle change: add those
     three as regression tests of the oracle.
6. **Check and render agree, over the generator.** Every analysis the
   relative-clause generator produces that `check` accepts draws in both
   metrics with no fault, a nonempty drawing and its expected connector
   count, with zero discards as today; generated analyses also round-trip
   through JSON and pass the JSON `check` surface. The generator gains
   these forms, each required by the census among completed cases, and
   each shown to exercise its geometry in at least one completed case
   in both metrics:
   - "whose" on the clause's subject, with an adverb or a phrase hung
     from the subject or the verb deeper than the foot; "whose" in a
     nested clause; "whose" on a clause hung at a fork conjunct;
   - "where"/"when" with a simple subject, a compound subject whose
     upper tine binds the foot, a direct object, a subjective
     complement, and adverbs and phrases on the same verb; "where" whose
     clause's subject holds a nested relative clause.

   The handoff lists every layout refusal path the new words can reach
   and shows each unreachable from an admitted input or refused by name.
7. **Previews.** Render D12, D13 and D14 to SVG under `.build/corpus/`;
   the supervising session sends them to the owner as PNGs before the
   review gate. The leg's and the "where" slant's minimum lengths are em
   ratios the owner fixes from the previews; until then use the style's
   `slantExtension` for both.
8. **Docs.** The skill teaches "whose" (on the clause's subject),
   "where" and "when", and narrows its decline list: "whose" elsewhere,
   "whose", "where" and "when" on a compound predicate, conjunctive
   "when"/"where" (adverb clauses, P3-T08), free relatives and indirect
   questions ("I know where he lives", P3-T09) and an understood
   relative adverb ("the day we met") stay declined, each with an
   example of its own. The skill's format invariant and the primer's
   decline list, which describe relative clauses as pronoun-only, are
   updated. The primer's relative-clause section gains the two
   constructs. The gallery gains `relative-possessive` and
   `relative-adverb`, required by the examples gate in the skill and
   the primer. The gate checks the role (a `relative` at the right
   position), not the word. Its tests gain, for each name, a missing
   probe and a broken probe in both documents, and a valid, runnable
   wrong-role example (including the role present only in a nested
   clause). Examples avoid corpus sentences.

### Reference analyses (JSON v2, spelling of ruling 2)

D12, "Unhappy is the man whose mother does not make all mothers
interesting.":

```json
{ "subject": { "head": { "noun": "man" }, "modifiers": [
    { "article": "the" },
    { "relativeClause": {
        "subject": { "head": { "noun": "mother" },
          "modifiers": [{ "relative": "whose" }] },
        "predicate": { "verb": { "words": ["does", "make"],
            "modifiers": [{ "adverb": "not" }] },
          "directObject": { "head": { "noun": "mothers" },
            "modifiers": [{ "adjective": "all" }] },
          "objectiveComplement": { "adjective": "interesting" } } } } ] },
  "predicate": { "verb": { "words": ["is"] },
    "subjectiveComplement": { "adjective": "Unhappy" } } }
```

D13, "A depot is a place where stores are deposited.":

```json
{ "subject": { "head": { "noun": "depot" }, "modifiers": [{ "article": "A" }] },
  "predicate": { "verb": { "words": ["is"] },
    "subjectiveComplement": { "head": { "noun": "place" }, "modifiers": [
      { "article": "a" },
      { "relativeClause": {
          "subject": { "head": { "noun": "stores" } },
          "predicate": { "verb": { "words": ["are", "deposited"],
              "modifiers": [{ "relative": "where" }] } } } } ] } } }
```

D14, "Youth is the time when the seeds of character are sown.":

```json
{ "subject": { "head": { "noun": "Youth" } },
  "predicate": { "verb": { "words": ["is"] },
    "subjectiveComplement": { "head": { "noun": "time" }, "modifiers": [
      { "article": "the" },
      { "relativeClause": {
          "subject": { "head": { "noun": "seeds" }, "modifiers": [
            { "article": "the" },
            { "phrase": { "preposition": "of",
                "object": { "head": { "noun": "character" } } } } ] },
          "predicate": { "verb": { "words": ["are", "sown"],
              "modifiers": [{ "relative": "when" }] } } } } ] } } }
```

**DS11** (invented, owner 2026-12-11), "The man in whose house we
stayed left.": a refusal fixture in this tranche ("whose" on a phrase's
object): its reference file holds the analysis, and the corpus spec
expects the refusal of ruling 3 at its path.

### Before the session (done by the supervising session)

The SVG baseline now pins every SVG committed at this tranche's base,
159 files (P3-T02b's twelve gallery drawings were missing from it), and
its gate test pins the count at 159 (owner approval with this file).

### Tests (each fact with a counterexample it must not pass)

Red first means the new test fails at its intended assertion, not on a
compile error or an unrelated refusal. A test written after the code is
proven on a mutant, made in an isolated copy under `.build/` or in place
and reverted, the handoff saying which.

| Fact | Counterexample |
|---|---|
| D12 to D14 decode to their hand-built analyses, validate, render in EB Garamond and the fixed metric, pass the bounds and clearance oracle and `Test.ConnectorChecks` with one connector each; a mutant that skips one row or one metric fails. DS11 is refused with its full, ordered diagnostic list pinned. | Rows checked only for decoding. |
| "whose": the connector ends at the port; the leg is horizontal, dotted, on the foot's level, touches the foot and crosses nothing else; the port is the clause's leftmost u less the clearance, or farther left when the minimum binds (one input where each binds); a mutant leaving the leg one unit short of the clearance crosses; port and foot are integer points. | A connector ending at the slant's top; a leg that stops short of the foot; a port whose ray clears but whose leg crosses ink. |
| "where"/"when": the slant stands on the verb's line between the divider and the verb's words, leans along (−3, −4), solid at modifier weight, as long as its rule says (a too-long slant fails); the verb's words start after the slant's word by the text gap; a divider after the verb moved right with them (a stale divider fails); the foot is the leftmost integer point where slant, word and continuation clear (one unit left crosses), shown with a simple subject and with a compound subject whose upper tine blocks the continuation; the connector starts exactly at the slant's top, collinear with it. | A slant hung below the line; the verb's label under the slant's word; a connector at an angle to the slant. |
| The connector oracle passes the collinear joint and fails an angled joint and an overlap past the port (regression tests). | An oracle that misses a crossing at a port. |
| The least drop holds for each clause on every row: the drop reader finds each clause from its port (a raised port and a multiword verb label included), asserts it found it, and the drop one lattice step less fails the legal-drop rule itself. | A drop deeper than needed; a row the reader silently skips. |
| Each refusal of ruling 3 names its exact path, found value and message, with the full ordered diagnostic list, decoded and code-built (`mkRelativeClause`; decoder-only positions decoded), with a malformed sibling where the decoder reads one; at the CLI `check` and `render` both refuse and draw nothing. Counting: "who" with "whose" or "where" only in a nested clause is accepted; a clause whose only relative word is "where" in a nested clause is refused "needs one relative word" at the outer clause; "whose" and "where" in one clause are refused at the second in tree order; an admitted word with a misplaced one reports only the misplaced one; "Whose" and "WHERE" are accepted. | Any accepted, drawn, refused twice, or refused without the path. |
| Ruling 6 over the generator: every listed form in the census among completed cases, each shown to exercise its geometry, nonempty drawings, zero discards, JSON round trips through `check`, under both metrics and three fixed seeds besides a random one. | A census tag whose geometry never occurs; a checked analysis that fails to draw. |
| Every existing analysis decodes to the same tree (the hand-built references in `Test.Corpus`, `Test.CorpusPhaseThree` and the format tests; a decoder mutant that changes an old tree fails them); every SVG of the 159-file baseline keeps its bytes; the P3-T02b corpus rows (D08 to D11, D15, D16, DS03 to DS07) render byte-identical to the base in both metrics, by the same command and options before and after (hashes in the handoff). | A P3-T02b drawing changed. |
| The examples gate requires the two new names and fails on a missing, broken or wrong-role example of each, in both documents. | Docs with examples nobody decodes. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes`,
   `readable-functional-code` and `decision-core-architecture`. Load
   `gate-integrity` when you change the examples gate, the connector
   check or their tests, or judge whether a green run counts as
   evidence. Do not edit `AGENTS.md`, `CLAUDE.md`, `.claude/`,
   `.agents/`, `tools/`, `.githooks/`, `.github/`, `web/`, `assets/` or
   `docs/plans/`.
2. Before changing code, render the P3-T02b corpus rows in both
   metrics to `.build/corpus/` and record their SVG hashes and the exact
   command (the compatibility test row). Read the design's "Ports and
   anchors", P3-T02b's task file
   (`docs/plans/2026-12-10-p3-t02b-relative-clauses-task.md`), and
   `Domain.Grammar.Tree`, `RelativeWords`, `RelativePlace`,
   `RelativeWording`, `Format.Analysis.Relative`, `Scope`,
   `NounModifier`, `Nominal`, `Clause`, `Format.Json.Object`
   (`keyedOf`), `Features.Layout.Slant`, `ClauseLevel`, `PortRun`,
   `PortFloor`, `ConnectorPort`, `Test.ConnectorChecks`,
   `Test.RelativeConnectors`, `Test.RelativeAnalysisGenerators`,
   `Test.Features.LayoutRelativesGenerated`, `Test.CorpusPhaseThree`,
   `scripts/examples-relatives.mjs` and their tests.
3. Work test-first, one ruling at a time, in this order: grammar and
   format with the refusals; "whose"; "where"/"when" with the oracle's
   regression tests; ruling 6's forms; docs. Keep the handoff's
   checklist current as you go, so a handoff forced early says exactly
   what is done.
4. Expected changes beyond the new code, each keeping refusal paths,
   found values and sibling failures:
   - the pinned modifier key lists in `Test.Format.AnalysisFailures`,
     `Test.Format.AnalysisRelatives` and
     `Test.Format.AnalysisCompoundStructure` (ruling 2);
     `Test.Program.Command`'s expectation is about head keys and stays;
   - the possessive-"whose" message asserted in
     `Test.Format.AnalysisRelatives` (`Test.RelativeJson` only supplies
     its input) (ruling 3);
   - the comparison spelling (`Features.Compare.Spelling`) and the test
     encoder (`Test.AnalysisEncoding`); every total match on noun or verb
     modifiers (the bridge, the word collectors, notation);
   - `Test.RelativeRuns` and `Test.RelativeDrops`, to find a clause from
     a raised port and a multiword verb label;
   - `Test.CorpusPhaseThree`'s tranche and supplemental lists (D12 to
     D14 drawn; DS11 a refusal) and its connector counts;
   - the examples gate's pinned name counts and lists in
     `scripts/examples.test.mjs` and `scripts/examples-relatives.test.mjs`.
5. Write the four reference files, the two gallery JSONs and the
   examples; run `npm run gallery`; list the preview SVG paths in the
   handoff.
6. Run `npm run format`, then `npm run check`, `npm run test` and
   `npm run test:slow`; all must pass. Report the fast and slow tiers'
   totals and slowest describes. The supervising session runs outside
   the sandbox `npm run denylist`, `node scripts/svg-baseline.mjs` and
   the owner's check; report them as not run.

### Rules

- No sentence-specific coordinates or special cases. No layout change
  to anything P3-T02b draws.
- Domain and Features stay pure and total; a failure is a value in an
  open row.
- American spelling everywhere (`scripts/spelling.mjs`, in `check`).
- No lint-disable comments and no warnings. Gate changes are limited to
  the examples gate and its tests (ruling 8); the connector oracle gains
  tests only (ruling 5). If any other gate blocks you, stop and report.
- The timing tests are counts and ratios. If one fails, report it with
  the numbers; never change a ceiling or a factor.
- The sandbox is as for P3-T02b: the pinned toolchain and the offline
  package cache in the worktree, write access to the worktree (`output/`,
  `.build/`) and its temporary directory.
- Probes and scratch files go under `.build/`.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: files, commands with their results,
  denied commands, mutants and where they were made, the drawings added,
  the preview paths, the P3-T02b hashes before and after, and the tiers'
  times. If any existing drawing changed, that is a failure to report.
