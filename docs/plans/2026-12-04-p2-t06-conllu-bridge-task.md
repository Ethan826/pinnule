# P2-T06: CoNLL-U and the UD bridge (sentences without coordination)

## Task

The parser bridge of Phase 2 (`docs/plans/2026-12-01-phase-2-design.md`,
"The parser bridge"; plan, tranche table and Review Focus). On
2026-12-04 the owner split it in two, after a Codex review of the first
draft (verdict "rework"):
- **P2-T06**, this tranche: the CoNLL-U decoder, aligning written words
  with UD's syntactic words, and the mapping of a basic UD tree onto the
  grammar for sentences without coordination. Every coordination is
  refused by name. It also adds the CLI with standard input.
- **P2-T06b**: coordination (conjuncts and joiners, shared dependents
  with and without enhanced edges, the cap of four readings) and the
  round-trip property, with its own fixed outcomes.

### Before the session (done by the supervising session)

All of the following is committed with this task file, which the owner
approved with it. The files under `test/fixtures/conllu/stanza/` are
fixed inputs and the oracle: do not edit them.
- **Captured parses.** `test/fixtures/conllu/stanza/` holds 41 CoNLL-U
  files captured with Stanza 1.15.1 (owner, 2026-12-04; review record in
  `docs/dependency-intake.md`; provenance in `SOURCE.md`). One covers
  each corpus row (C01 to C26, S01 to S05), and ten cover named cases
  from the design (N01 to N10).
- **Expected outcomes.** `test/fixtures/conllu/stanza/expected/<id>.json`
  holds each file's expected outcome, fixed before implementation:
  - a JSON v2 analysis document with one alternative, or
  - `{ "refusal": { "code": …, "culprit": …, "says": … } }`.

  `EXPECTED.md` lists them, with a reason wherever an outcome differs
  from the corpus reference. The supervising session derived them from
  the rules below with a converter of its own, outside the repository:
  - 14 of the 16 corpus rows without coordination came out as their
    reference analyses exactly;
  - C03 and C08 are parse-faithful alternates, and `EXPECTED.md` says
    why;
  - the 20 captures with coordination, and N10, are refusals.

  Changing an expected outcome is a ruling change.

### Owner rulings for this task (do not reopen)

1. **The decoder** (`Format.Conllu.decodeConllu`, pure), following the
   UD "CoNLL-U Format" specification, for one sentence:
   - **Lines:**
     - comment lines;
     - word lines with exactly ten tab-separated fields;
     - multiword-token range rows (`a-b`, with `a < b`, the range starting
       at the next word ID and listing members that exist);
     - empty nodes (`n.k`).
   - **End of input:** the end of input ends the sentence, as in every
     capture (no final blank line is required).
   - **Ignored differences:** a byte-order mark, Windows line endings
     and trailing blank lines are each decoded exactly as clean input,
     and so are all three together (plan, Review Focus 4).
   - **Text comments:** exactly one `# text`. Its value is the written
     sentence.
   - **Failures,** each naming the physical line number and the field
     (document-level failures, such as a missing `# text`, name line 0):
     - word IDs that are not 1, 2, … in order;
     - a range row out of place or covering missing IDs;
     - an empty field (a field holding `_` is not empty);
     - a HEAD that is not a word ID or 0;
     - a word that is its own head;
     - a cycle;
     - a word unreachable from the root;
     - no root;
     - more than one sentence (a blank line followed by more word lines).
   - **Fields read:** the decoder reads ID, FORM, UPOS, HEAD and DEPREL,
     and `SpaceAfter=No` in MISC. It keeps LEMMA, XPOS, FEATS, DEPS and
     the rest of MISC opaque. An empty node decodes; the mapping refuses
     it (ruling 3).
   - **Types:** the decoded types live in `Domain`, so
     `Features.FromDependencies` may import them (the imports gate).
     `Program` connects the decoder to the mapping.
2. **Written words and syntactic words.** Alignment is by position, in
   sentence order:
   - **Rebuilding the surface:** the FORMs, joined with a space except
     after `SpaceAfter=No` (a range row's FORM standing for its members),
     must reproduce `# text` after collapsing runs of whitespace;
     otherwise refused (`text-mismatch`, line 0).
   - **Written words:** each written word, split as `Features.Validate`
     splits the sentence (whitespace and dashes), is matched to the
     syntactic words whose surface span it covers. Punctuation tokens
     inside that span are dropped exactly where `validate` strips those
     characters from the word's ends. A dash token is a separator
     ("Blanc—a"). Any other punctuation token is refused
     (`punctuation`).
   - **Range rows:** a range row of two members, where the second is
     `'s`, `'` or `’s` with relation `case`, is one possessive word: the
     range's FORM ("Elizabeth's"). The first member's head and relation
     govern it, and the marker's own head is ignored (N03: Stanza hangs
     "brother's" marker on "Mary"). Any other range row is a fused clitic
     with a different role, refused (`fused-clitic`, at the range's ID),
     as the skill declines contractions.
   - **Labels:** a word's label is its FORM, or its range's FORM. A
     period that is part of a FORM stays in the label ("Mr.", "St."). A
     period token never becomes part of a label. Validation compares
     "Mr." as "Mr" (P2-T05 ruling 2); this supersedes the design's "`Mr.`
     becomes `Mr`".
   - **Consumption:** every written word is consumed exactly once.
     `validate` then runs on the result, as a second check.
3. **The mapping** (`Features.FromDependencies.analysisOf`, pure; a
   top-down tree transduction, Engelfriet 1977, with the rule set ours).
   Its result must equal the expected file decoded by the JSON v2
   decoder: one alternative, structural equality of the decoded
   `Analysis`, arrays in sentence order.
   - **Clause:** the root is a `VERB` with exactly one `nsubj` or
     `nsubj:pass`, the subject. Its `aux` and `aux:pass` children and
     itself, in sentence order, are the verb's words ("was beheaded",
     "can breathe"). An `obj` child is the direct object (at most one).
     `advmod` and `compound:prt` children are adverbs ("down" in "blown
     down"). `obl` and `obl:agent` children are prepositional phrases.
   - **Noun phrase head:** a `PRON` is a pronoun. A name group is one
     name: a `PROPN` with its `flat` and `flat:name` children (any part
     of speech: "James I"), and its `compound` and `nmod:desc` children
     that are themselves `PROPN` ("Charter Oak", "Mr. Smith", "Suspension
     Bridge"). The name's words are in sentence order and use labels. Any
     other head is a noun.
   - **Noun modifiers,** in sentence order of each modifier's first word:
     - `det`: an article when it is a, an or the in any case, keeping its
       spelling, and otherwise an adjective;
     - `amod`, `nummod` and `det:predet`: adjectives, with their `advmod`
       children as the adjective's adverbs;
     - `nmod:poss` and `det:poss`: possessives. Inside one the modifiers
       allowed are P2-T05's: articles, adjectives, attributive nouns and
       possessives;
     - `compound` outside a name group: an attributive noun ("Niagara").
     - `nmod` with a `case` child: a prepositional phrase;
     - `appos`: the appositive (at most one, simple only).
   - **Phrases:** a phrase's preposition is its single `case` child, and
     its object is the noun phrase it heads. An `advmod` child of that
     noun standing before the `case` word modifies the whole phrase
     ("only" in "only in the atmosphere"; "just" in "just below the
     Falls", since UD does not mark the difference). Any other `advmod`
     on a noun is refused.
   - **Adverbs:** an adverb's own `advmod` children are its adverbs,
     recursively ("very quietly"). `punct` is dropped per ruling 2.
   - **Refusals and their order.** The mapping refuses by name: a code,
     the culprit word's ID, and a message naming the word. When several
     apply, the first in this order is reported, and within one kind the
     first in sentence order. The `code` field of an expected refusal uses
     these names:
     1. `empty-node`: an understood element, Phase 3.
     2. `fused-clitic` (ruling 2).
     3. `several-roots`.
     4. `clearnlp-labels`: `dobj`, `pobj`, `prep` or `poss`; the input
        looks like spaCy's, and UD v2 relations are needed.
     5. `coordination`: any `conj`, `cc` or `cc:preconj`; the message
        says "coordination is read in P2-T06b". This includes compound
        sentences.
     6. `unsupported-relation`: any relation not named above (`acl:relcl`,
        `xcomp`, `ccomp`, `iobj`, `cop`, `vocative`, `discourse` and the
        rest), with the relation named. Two subjects, two objects or two
        prepositions on a phrase are refused the same way, as are a
        non-verb root (a copula clause, so the design's copula
        re-heading is superseded: complements are Phase 3) and a form
        P2-T05 refuses inside a possessive or appositive.
4. **The CLI** (plan, interfaces).
   - `pinnule render` and `pinnule check` read a `.conllu` file through
     the bridge, or any file given `--from conllu`. `--from json` forces
     JSON, and `--from` overrides the suffix.
   - `-` reads standard input and requires `--from conllu` or
     `--from json`; without it, it is a usage error.
   - The output contract is unchanged: one alternative goes to standard
     output, several to numbered files in `--out-dir`.
   - Content failures (decoding, mapping, validation) exit 1 with the
     named failure on standard error. Usage and I/O failures exit 2, as
     today.
   - Arguments are parsed before standard input is read. `Runtime`
     reads standard input as UTF-8 through a capability in
     `Program.Outcome`, wired in `Program.Live`. Both commands share one
     decode, map and validate path.
5. **Hand-written fixtures** go under `test/fixtures/conllu/written/`,
   each with its expected outcome written beside it before the code. They
   cover what Stanza's English model does not emit:
   - an empty node with FORM `_`, and one with a FORM;
   - a two-member range row that is not a possessive;
   - ClearNLP-labeled input;
   - two sentences;
   - a `# text` the FORMs do not reproduce;
   - each normalization of ruling 1 alone and all together;
   - each decoder failure of ruling 1;
   - `det:poss` and `flat:name`, which Stanza did not emit;
   - an unknown relation subtype (`obl:tmod`), refused by name and not
     stripped to `obl`;
   - repeated words and a word with an inner apostrophe, aligned by
     position.
6. **Docs.** The skill and the README each gain one short section: pipe
   Stanza or UDPipe output into `pinnule render - --from conllu`, what is
   refused and why, and that the skill's JSON stays the primary path.
   Coordination is listed as coming in P2-T06b.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| Each of the 41 captures gives exactly its expected outcome: equal decoded analyses, or the same refusal code and culprit. A test checks that the captures and the expected files match one to one. | Captures checked only for decoding; a missing expected file passing. |
| Each normalization of ruling 1, alone and together, decodes to the same structure as the clean file. | A decoder that trims only some, or loses a field's leading tab. |
| Each decoder failure names its exact physical line and field. | A failure without a location. |
| C20, C22, C24 and C25 give their references: range-row possessives, "James I" and "King James's" as names, "was beheaded" as the verb's words. | Two possessive words; a split name. |
| N01 gives the name "Mr." "Smith" and validates; a written fixture with "Mr" and "Mr." in one sentence aligns each by position. | "Mr" as a label; a multiset match. |
| N02 splits at the dash and gives its expected appositive. | "Blanc—a" as one word. |
| Each refusal kind fires on its fixture, and a fixture with two faults reports the one ruling 3's order puts first. | A generic failure; an order that depends on traversal. |
| `obl:tmod` is refused, not mapped as `obl`. | Subtypes stripped silently. |
| `pinnule render - --from conllu` with a capture piped in exits 0 and writes the same non-empty SVG to standard output as `pinnule render <file>.conllu`. `-` without `--from` exits 2. A refused capture exits 1 with its message on standard error. `--from json` overrides a `.conllu` suffix. Run as real processes. | Two failed commands comparing equal; standard input read only for JSON. |
| The decoder and mapping are total: generated row sets and trees, including deep chains and malformed head graphs, give a value or a named failure, never an exception. Every mapped analysis validates. | An exception on odd input. |
| Every existing drawing keeps its bytes after `npm run gallery` (`test/fixtures/p2-t05-svg-baseline.json`). | A change to an existing drawing. |
| Every new test is shown failing first on its intended assertion, or on an in-place edit of existing code, restored by overwriting. | A test red only because a module is missing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes`,
   `readable-functional-code`, `compose-published-primitives`,
   `decision-core-architecture` and `gate-integrity`. Do not edit
   `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.agents/`, `tools/`,
   `.githooks/`, `.github/`, `web/`, `assets/`, `docs/plans/` or
   anything under `test/fixtures/conllu/stanza/`.
2. Read the design's "The parser bridge" and these task rulings (they
   supersede the design where they differ), `Features.Validate`, the
   grammar types, `Format.Analysis`, `Program` (`Arguments`, `Command`,
   `Outcome`, `Live`), `Facade`, `Runtime`, the captures and their
   expected files. The UD guidelines are not reachable offline; the
   rulings above are the contract.
3. Work test-first. No new packages. Name the published sources in the
   module headers: the CoNLL-U specification, and Engelfriet for the
   transduction.
4. Run `npm run format` before handing off, then `npm run check`,
   `npm run test`, `npm run test:slow`, `node scripts/style.mjs` and
   `npm run denylist`.
   - Earlier steps in this sandbox ran all of these. `check` stopped at
     `negative.mjs` on a `.claude` path, and timing tests failed only
     under outside load.
   - Report each command that did not run or stopped, with where and
     why, and each timing failure as it came, without changing a budget.
   - The supervising session runs the owner's check outside the sandbox
     after every step. It is the authority for `check`, timing and the
     denylist.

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
