# P2-T06b: coordination in the UD bridge

## Task

The second half of the parser bridge (`docs/plans/2026-12-01-phase-2-plan.md`,
tranche table; design, "The parser bridge", "Shared dependents"). P2-T06
mapped a basic UD tree onto the grammar for sentences without
coordination, and refused every coordination by name. This tranche maps
coordination:
- conjuncts and joiners;
- compound subjects, objects, phrase objects, appositives and
  predicates;
- coordinated modifiers and phrases;
- the design's shared dependents, settled by enhanced edges or emitted as
  alternative readings.

It also adds the round-trip property and P2-T06's review-3 F13
follow-up. A Codex review of the first draft (2026-12-05, verdict
"rework") led to this revision.

The P2-T06 rulings (`docs/plans/2026-12-04-p2-t06-conllu-bridge-task.md`)
stand except where this file changes them.

### Before the session (done by the supervising session)

These are committed with this task file and approved by the owner with
it. They are the oracle: do not edit them. They were derived by the
supervising session's own converter. Every expected analysis passes
`pinnule check`, so it decodes and validates.
- **Coordination captures:** the 20 expected files under
  `test/fixtures/conllu/stanza/expected/` for captures with coordination,
  rewritten under the rulings below. The other 21 are unchanged from
  P2-T06. `EXPECTED.md` gives every outcome, with a reason wherever it
  differs from the corpus reference. 18 of the 26 corpus rows have their
  reference among the readings. N06 is refused as a compound sentence, S05
  for too many readings.
- **Enhanced edges:** E01 to E07 under `test/fixtures/conllu/enhanced/`,
  captures copied with DEPS written by hand, with `expected/` and
  `ENHANCED.md`:
  - E01 to E03 settle sharing. E03 is S05 with its four shared dependents
    marked; it maps to the S05 reference except that "the" stays with
    "port".
  - E04 is partial sharing, refused.
  - E05 is a complete graph that keeps "grammar" local.
  - E06 (malformed DEPS) and E07 (incomplete DEPS) are refused.

### Owner rulings for this task (do not reopen)

1. **Coordinations.** A word with `conj` children is the first conjunct
   of a coordination. Its conjuncts are that word and its `conj`
   children, in sentence order.
   - **Joiners.** A conjunct's `cc` child gives the joiner before it,
     `{ "conjunction": … }`. A gap with no `cc` gets an understood joiner
     (owner, 2026-12-05). Its word is the first conjunction the list
     writes elsewhere, or "and" when the list writes none.
   - **Correlatives.** The correlative is a `cc:preconj` child of the
     first conjunct. Failing that, it is a `det` child of the first
     conjunct, standing before it, reading "both", "either" or "neither"
     in any case, when every written joiner is the matching "and", "or"
     or "nor" (owner, 2026-12-05: Stanza tags C11's "Both" `det`). Any
     other `det` stays a determiner, a `det` on a later conjunct included.
   - **Roles:**

     | Coordination of | Grammar |
     |---|---|
     | `nsubj`, `nsubj:pass`, `obj`, a phrase's object | a nominal compound: `conjuncts`, `joiners`, optional `shared` and `correlative` |
     | the head of an `appos` | a compound appositive (P2-T05b), with optional `shared`, on a single nominal host only |
     | the root verb | a compound predicate: parts with their own auxiliaries, object and modifiers, optional `sharedObject` and `shared`, optional `correlative` |
     | `amod`, `nummod`, `det:predet` | coordinated adjectives |
     | `advmod`, `compound:prt` | coordinated adverbs |
     | `compound` | coordinated attributive nouns |
     | `obl`, `obl:agent`, `nmod` whose later conjuncts each have their own `case` | coordinated phrases (C14), as one modifier |
     | `obl`, `obl:agent`, `nmod` whose later conjuncts have no `case` | the first conjunct's `case` lifts to one phrase over a compound object (N05, S02); phrase adverbs before that `case` stay on the phrase |

   - **Refused**, at the word named:
     - a conjunct verb with its own `nsubj` or `nsubj:pass`
       (`compound-sentence` at that verb; Phase 3);
     - a conjunct with `conj` children of its own, a nested coordination
       (`unsupported-relation` at that conjunct's first `conj` child);
     - a later conjunct of an `obl`, `obl:agent` or `nmod` list with no
       `case` when another later conjunct has one, and any later conjunct
       that cannot take the first conjunct's role
       (`unsupported-relation` at it);
     - a coordination inside a possessive, a compound appositive on a fork
       conjunct, and a correlative on a modifier or phrase coordination
       (`unsupported-relation` at the `conj` child, the `appos` word or the
       correlative word);
     - a second `cc` on one conjunct (`unsupported-relation` at it).
2. **Shared dependents** (owner, 2026-12-05: by position).
   - **Candidates.** A candidate is a dependent of a conjunct with
     relation `amod`, `nummod`, `nmod`, `nmod:poss`, `advmod`, `obj`, `obl`,
     `obl:agent` or `compound`, whose whole subtree lies outside the
     coordination: before the first conjunct (on the first conjunct), or
     after the last conjunct (on any conjunct). These are never
     candidates:
     - a dependent between the conjuncts;
     - any dependent in a coordination of whole phrases, which has no
       slot for one;
     - an `advmod` before its conjunct's `case`, which belongs to the
       phrase;
     - an `obj` when another part of the same predicate has its own
       `obj`, since sharing it could never be drawn;
     - `appos`, `det`, `det:poss`, `case`, `cc` and `cc:preconj`. A
       determiner stays with the conjunct it precedes.
   - **Enhanced edges,** for the whole sentence:
     - **Completeness:** if any word row's DEPS is not `_`, every word
       row's must be not `_` (`incomplete-enhanced` at the first `_` row
       otherwise).
     - **Syntax:** each entry is `head:relation`, with a numeric head and
       a non-empty relation (`malformed-deps` at the row otherwise).
     - **Trust:** they are trusted when some word has enhanced edges to
       two or more conjuncts of one coordination, or some later conjunct
       has an edge to its first conjunct's basic head.
     - **When trusted,** heads are compared by ID and the relation is
       ignored. A candidate with edges to every conjunct is shared. One
       whose edges among the conjuncts are exactly its basic head is that
       conjunct's own. Any other set is `partial-sharing` at the
       candidate. If the settled reading cannot be drawn, the result is
       `no-reading` at 0.
   - **Without trusted enhanced edges,** each candidate is read both
     ways.
     - **Cap:** with more than two candidates in the sentence,
       `too-many-readings` at the third, in sentence order.
     - **Order:** otherwise the readings are binary numbers over the
       candidates in sentence order: the first is the most significant
       bit, 0 the conjunct's own and 1 shared.
     - **Filtering:** readings that cannot be drawn are dropped, and
       duplicates removed. If none remains, `no-reading` at 0.
   - **Where shared dependents go:** a nominal compound's or compound
     appositive's `shared`, a predicate's `shared`, or `sharedObject` for
     an `obj`.
3. **The complete refusal order.** When several faults apply, the first
   kind in this list is reported, at its earliest word in sentence order:
   1. `empty-node`
   2. `fused-clitic`
   3. `several-roots`
   4. `clearnlp-labels`
   5. `compound-sentence`
   6. `unsupported-relation`
   7. `malformed-deps`
   8. `incomplete-enhanced`
   9. `partial-sharing`
   10. `too-many-readings`
   11. `no-reading`
   12. `too-deep`
   13. `text-mismatch`
   14. `punctuation`
   15. `split-word`
   16. `unplaced-word`

   F13 (P2-T06 review 3): the survey reads below a relation the mapping
   never reads, so the earliest structural fault is found even there.
4. **The round trip** (plan, Review Focus). It covers single-reading
   analyses the bridge can represent. A printer written in the test code,
   independent of the mapper, prints such an analysis as CoNLL-U:
   - shared premodifiers before the first conjunct, shared objects and
     postmodifiers after the last, each conjunct's own modifiers beside
     it, in the analysis's own order;
   - the basic tree as UD v2 writes it, with shared dependents on the
     first conjunct;
   - a complete enhanced graph: every row's basic edge, plus each shared
     dependent's edges to every conjunct and each later conjunct's edge
     to the first conjunct's head.

   Each maps back to exactly the analysis it came from. The generator
   leaves out what the bridge cannot represent: a shared article, an
   understood joiner whose word is not the list's written one ("and" when
   there is none), an adverb on a preposition, a compound appositive on a
   fork conjunct, and anything P2-T06 refuses. It asserts that it
   emitted every role in ruling 1's table, shared and own modifiers on
   both sides, correlatives and understood joiners. Fixed cases sit beside
   it: E05's shape (local only, complete graph), a shared and an own
   dependent in one group, and a coordination inside a phrase inside a
   conjunct.
5. **CLI and docs.**
   - The CLI tests that expect C11 to be refused change: C11 now draws,
     and N06 is the refused case (`compound-sentence`, exit 1).
   - N08 through the real CLI writes two numbered SVGs, in the expected
     order.
   - The README's and the skill's bridge sections drop "coordination is
     read in P2-T06b". They say that without enhanced edges a shared word
     gives alternative readings, at most four, and that enhanced edges
     settle it.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| Each of the 41 captures and the 7 enhanced fixtures gives exactly its expected outcome: equal decoded analyses with alternatives in order, or the same refusal code and culprit. The files match one to one. | Readings in another order; a missing expected file passing. |
| N08 gives two readings, and N09 and S04 one (the plan's pins); E05 gives one. | A first-conjunct-only rule; enhanced edges trusted only when a candidate is shared. |
| "She studies grammar and recites poems aloud today" gives four readings, not a refusal, because `poems` is no candidate; a sentence with three true candidates is refused at the third. | A cap counted before filtering. |
| C11's "Both" is the correlative; "Cats and both dogs" keeps "both" a determiner; "both" with "or" written stays a determiner. | Any "both" a correlative. |
| C12's understood joiner copies "and"; a list writing "or" once copies "or". | Always "and". |
| C14 gives coordinated phrases; N05 one phrase over a compound object; "Only in the park and garden" keeps "only" on the phrase. | One rule for both; "only" read as a sharing candidate. |
| Each refusal of ruling 1 fires on a written fixture at its word, and a fixture with two faults reports the one ruling 3 puts first. | A generic failure; order by traversal. |
| The F13 pair: a determiner on an adverb under `xcomp` reports `unsupported-relation` at 1; the same graph with word 1 a valid `advmod` reports it at the `xcomp` word. | Always the earliest word, or always the `xcomp`. |
| The round trip holds (slow tier if slow); the census and the fixed cases pass. | A printer that only writes single words; shared material only in easy places. |
| C11 draws through the CLI, N06 exits 1 with `compound-sentence`, N08 writes two SVGs in order. | Only the first reading written. |
| Every existing drawing keeps its bytes (`test/fixtures/p2-t05-svg-baseline.json`). | A change to an existing drawing. |
| Every new test is shown failing first on its intended assertion, or on an in-place edit restored by overwriting. | A test red only because a module is missing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes`,
   `readable-functional-code`, `compose-published-primitives`,
   `decision-core-architecture` and `gate-integrity`. Do not edit
   `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.agents/`, `tools/`,
   `.githooks/`, `.github/`, `web/`, `assets/`, `docs/plans/`, or anything
   under `test/fixtures/conllu/stanza/` or `test/fixtures/conllu/enhanced/`.
2. Read this file and the P2-T06 task file, `Features.FromDependencies`
   and its sub-modules, `Format.Conllu`, `Domain.Grammar` and its
   coordination types, `Features.Validate`, the expected files with
   `EXPECTED.md` and `ENHANCED.md`, and the P2-T06 tests.
3. Work test-first. No new packages. A rule with no published source says
   so in its module header.
4. Run `npm run format` before handing off, then `npm run check`, `npm
   run test`, `npm run test:slow`, `node scripts/style.mjs` and `npm run
   denylist`.
   - Earlier steps in this sandbox ran all of these. `check` stopped at
     `negative.mjs` on a `.claude` path.
   - Report each command that did not run or stopped, with where and
     why, and each timing failure as it came, without changing a budget.
   - The supervising session runs the owner's check outside the sandbox
     after every step. It is the authority for `check`, timing, the
     denylist and the drawings.

### Rules

- No sentence-specific mappings. Every rule keys on relations, parts of
  speech, IDs and positions.
- American spelling everywhere (`scripts/spelling.mjs`, in `check`).
- No lint-disable comments and no warnings. Change no gate. If a gate
  blocks you, stop and report.
- Probes and scratch files go under `.build/`, never under `src/` or
  `test/`. A step cannot delete files.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: files, commands with their results
  and causes, denied commands, mutants, and each capture's outcome.
