# P2-T08: the skill run

## Task

The last Phase 2 tranche (`docs/plans/2026-12-01-phase-2-plan.md`,
tranche table; design, "Testing the skill", owner decision 6c). The
analysis skill (`skills/pinnule-analysis/`) has been run on every corpus
sentence and on a held-out set, by two models, and each raw reply is
recorded. This tranche builds what turns those replies into evidence:
- reading the analysis out of a reply, or saying why there is none;
- comparing two analyses as decoded ASTs, with each difference named by
  its JSON path (`Features.Compare.differences`, the plan's interface);
- the run report, generated from the records and checked for drift, and
  a test that every record gives its expected outcome.

Skill and reference revisions that the report calls for come after this
tranche, settled with the owner, and are not part of it.

### Before the session (done by the supervising session)

Committed with this task file, approved by the owner with it. These are
fixed inputs and the oracle: do not edit them.
- **Held-out set:** `docs/corpus/held-out/H01.json` to `H10.json`
  (`docs/corpus/phase-2.md`, "Held-out set"), ten sentences from the same
  lessons that appear nowhere in the skill, scan-checked against the
  *Key*.
- **Run records:** `test/fixtures/skill-runs/2026-12-05/`, made by
  `tools/skill-run/run.mjs`:
  - `claude-opus-5-5/<id>.txt` and `claude-sonnet-5-5/<id>.txt`, one reply
    per corpus row (C01 to C26, S01 to S05) and held-out sentence (H01
    to H10), byte for byte as the model wrote it: 82 replies;
  - `references/<id>.json`: each reference as it stood at the run;
  - `run.json`: the Claude Code version, the commit, the flags, the
    message, the SHA-256 of the system prompt and of each skill file,
    each id's group, and each session's model, tokens, time and cost.
  Each session was a fresh `claude -p` in an empty directory, with no
  tools, settings or MCP servers; its system prompt was the skill's three
  files and its one message "Encode this sentence for Pinnule:" and the
  sentence (owner, 2026-12-05).
- **Expected outcomes:** `test/fixtures/skill-runs/expected/2026-12-05.json`
  gives each record (`<model>/<id>`) its group, its outcome and, for
  `differs`, its differences in order. The supervising session derived
  them with its own reader and comparator, written apart from Pinnule
  under the rulings below, and checked every extracted analysis with
  `pinnule check`; a read-only Codex review of the first draft
  (2026-12-05, verdict "rework") checked them again and found no
  disagreement, and led to this revision. 77 match;
  H06 has no JSON in either reply (both models declined the sentence);
  S02 differs in both and H08 in Sonnet's.

### Owner rulings for this task (do not reopen)

1. **Reading a reply** (`Format`, pure; Review Focus 5). A reply is read
   line by line; `\r\n` and `\n` end a line alike.
   - Fences follow CommonMark's fenced code blocks (spec 0.31.2, 4.5),
     narrowed to this grammar, which is the whole rule:
     - an opening fence is a line that starts with exactly three
       backticks, the fourth character not a backtick, followed by an
       info string that holds no backtick; a line starting with four or
       more backticks, or with tildes, is an ordinary line;
     - a closing fence is a line of exactly three backticks followed
       only by ASCII spaces and tabs, and may be the reply's last line
       without a line ending;
     - every line between an opening fence and its closing fence is
       content, so a ```` ```json ```` line inside another block is not
       an opener; an opening fence with no closing fence runs to the end
       of the reply, as CommonMark says.
   - The analysis block is the last block whose info string, with ASCII
     spaces and tabs trimmed from both ends, is exactly `json`.
     ```` ```JSON ````, ```` ```jsonc ```` and a block with no info
     string are not analysis blocks.
   - The outcome, decided in this order:
     - `no-json-found`: no analysis block (a reply that declines, or
       prose only);
     - `not-json`: the block's content is not JSON (parse with the
       parser first, before `decodeAnalysis`); the outcome keeps the
       parser's message, but the report writes only "not JSON", since
       the message comes from the JavaScript runtime and may change with
       Node's version;
     - `does-not-decode`: the JSON is not an analysis; the outcome keeps
       `decodeAnalysis`'s structured failure (`undecodableAnalysis` with
       every failure, `retiredFormat`, `unknownFormat`), and the report
       renders it with the same lines the CLI writes for these three
       failures (`analysisLines` in `Program.Render`, private today and
       typed for a wider row: share its three cases through one
       formatter both use, by `Variant.expand` or a function of its own,
       and keep the CLI's output byte for byte);
     - otherwise the decoded analysis, which is compared (ruling 2).
   - There is no fallback: a later analysis block that fails is the
     outcome even when an earlier block would decode. The reply is never
     changed, and no outcome is an exception.
2. **Comparison** (`Features.Compare.differences`, pure, on decoded
   analyses; the interface the plan names). Both sides are decoded
   ASTs, so spellings the decoder takes as equal compare equal. A
   difference is a path in the **canonical v2 spelling** of the AST,
   which is how the format reads when every optional part is written
   out in full, whether or not the JSON wrote it that way:
   - an adjective, an adverb and a preposition are word objects: a
     changed word is at `….adjective.word`, `….adverb.word`,
     `….preposition.word`; their adverbs at `….modifiers`;
   - every `modifiers` list, and a compound's `shared`, is present,
     empty when there are none, so one more modifier is a difference at
     the list's path, never a missing field;
   - a coordination is written as its `conjuncts` and `joiners` arrays,
     each compared on its own, however the AST stores them;
   - a single-valued optional part (`directObject`, `sharedObject`,
     `appositive`, `correlative`) present on one side only is a
     difference at its own path.
   The rules, applied from the top:
   - **Kind.** Two nodes of different kinds give the node's path and
     nothing below it: a `noun`, `pronoun` or `name` head against
     another (`….head`); one modifier category against another
     (`….modifiers[1]`); a written against an understood joiner
     (`….joiners[0]`); a single noun phrase against a compound, as a
     subject, object, phrase object or appositive (`….appositive`); a
     single predicate against a compound (`….predicate`). A kind change
     in one field does not stop the comparison of its sibling fields:
     a noun phrase whose head changes kind and which gains a modifier
     gives both `….head` and `….modifiers`.
   - **Lists.** Two lists of different lengths give the list's path and
     nothing below it (a coordination that grows gives both `….conjuncts`
     and `….joiners`); lists of equal length are compared item by item,
     in order, so modifier order matters.
   - **Words.** Two words or strings that differ give their path
     (`….article`, `….head.noun`, `….head.name[1]`,
     `….joiners[0].conjunction`, `….correlative`).
   - **Sentence.** A different `sentence` gives `sentence`, whatever the
     alternatives.
   - **Alternatives.** When both sides have one alternative, the paths
     run under `alternatives[0]`. Otherwise the alternatives are matched
     as a multiset, order ignored: each candidate alternative, in order,
     takes the first reference alternative it equals that no earlier one
     took; a candidate alternative that takes none is `alternatives[i]`
     (its index in the candidate), and a reference alternative no
     candidate took is `reference alternatives[j]`. So a candidate
     `[A, A]` against a reference `[A]` reports `alternatives[1]`.
   - Differences are listed once each, in code-point order of their
     paths (`[10]` before `[2]`).
   Validation is not required: an analysis that decodes but fails
   `validate` is still compared. These paths are promised for analyses
   the decoder produces, which is all the report compares. For a tree
   built in code that the decoder could not produce (a correlative on
   coordinated modifiers, which the AST can hold and the decoder
   refuses), the function stays total and reports the path its field
   would have in the format's spelling (`….coordinated.correlative`);
   no test pins more than that.
3. **The verdict.** A record matches when it has an analysis and no
   differences. The design's "alternatives marked primary" has no field
   in the format; every reference has one alternative, so a match is that
   alternative alone.
4. **Each run is self-contained.** A run directory holds its replies,
   `references/<id>.json` (each reference as it stood when the run was
   made) and `run.json`, whose `groups` gives each id's group as the
   harness computed it from the skill files it sent: `held-out` for an
   `H` row, otherwise `in-skill` when the reference's sentence appears
   character for character in a skill file, and `corpus` when not
   (owner, 2026-12-05). The report reads the group and the reference
   from the run, never from `skills/` or `docs/corpus/phase-2/`, so
   revising a reference or the skill later changes no earlier report.
   The 2026-12-05 run's references and groups were added after the run
   by the same rule, from the files at the run's commit (`run.json`,
   `backfilled`).
5. **The report.** The run records are test data and live under
   `test/fixtures/skill-runs/<date>/` (owner, 2026-12-05: the format gate
   reads every `.json` under `docs/` as an analysis); the report is the
   document a reader opens. `npm run skill-report` writes
   `docs/corpus/skill-runs/<date>.md` for every directory under
   `test/fixtures/skill-runs/` that holds a `run.json` (`expected/`
   holds none and is not a run).
   - **Inventory.** `run.json`'s `models` and `groups` are the authority;
     its other fields are kept as metadata and not read. `models` is a
     nonempty list of distinct names, `groups` a nonempty object whose
     values are `in-skill`, `corpus` or `held-out`, and every model name
     and id is one path component (no `/`, not `.` or `..`, not empty).
     The run directory holds exactly: `run.json`; `reasons.json`,
     optional; `references/` with `<id>.json` for
     every id in `groups`; and for every model a directory with
     `<id>.txt` for every id in `groups`. Each departure is an error
     naming its path: a malformed `run.json`, a missing reply or
     reference, an extra file or directory anywhere, and a reference that
     does not decode.
   - **All or nothing.** `npm run skill-report` checks every run
     directory before it writes any report, and on any error exits 1,
     naming each error, and writes nothing, so a bad second run leaves
     the first run's report untouched. It writes a report that is
     missing or stale. A file in `docs/corpus/skill-runs/` with no run
     directory of its date is an error too.
   - **Reasons.** `reasons.json`, when present, maps `"<model>/<id>"` to
     one line of text written by the supervising session. A key that is
     not a record, a blank reason, a reason with a line break and a
     reason on a record that matches are each an error, as above.
   - **Layout.** Per model in `run.json`'s order, a table of every record
     in code-point order of id: id, group, outcome, detail and reason.
     The detail is the differences, or the decoder's lines, joined by
     `; ` in their order, "not JSON" for `not-json`, and empty for
     `match` and `no-json-found`. In every cell a `\` is written `\\`
     and a `|` `\|`, and a line break, which only a decoder line could
     hold, is written as one space. After the table, the matches per
     group, always the three groups in the order in-skill, corpus,
     held-out, each "n of m" (`0 of 0` when a group is empty); then
     "Unexplained", listing each record that does not match and has no
     reason, or "none". Lines end in `\n` and the file ends in exactly
     one. The report is a pure function of the run directory, with no
     dates, times, versions or absolute paths of its own; the supervising
     session decides its headings and wording in review, and the drift
     test pins them.
   - **Drift.** A test generates every run's report in memory and
     requires the committed file byte for byte, without writing it. The
     writer is tested on a scratch copy. This tranche commits the
     2026-12-05 report with no `reasons.json`; reasons come after it.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| Each of the 82 records gives exactly its expected group, outcome and differences in order, and the records and the expected file match one to one. | A missing record passing; differences compared as a set. |
| Fences: prose, a `json` block and prose reads the block; two `json` blocks read the last; a later malformed `json` block gives `not-json` though an earlier one is valid; a ```` ```json ```` line inside a ```` ```text ```` block is content; an unclosed final `json` block after a different, closed and valid `json` block is read to the end and wins; a closing fence on the last line without a line ending closes; ```` ```JSON ````, ```` ```jsonc ````, an info string holding a backtick, and no info string are not analysis blocks; a line of four backticks or of three tildes before a ```` ```json ```` line is ordinary and does not hide it; a tab before `json` in the info string is trimmed; `\r\n` reads as `\n`. | The first block; the last valid block; any fenced block; full CommonMark. |
| No block gives `no-json-found`; malformed content gives `not-json` with the parser's message; `{ "format": 1 }` gives `retiredFormat`, `{ "format": 7 }` `unknownFormat`, and a v2 document with two decode failures keeps both. None throws. | A crash; one outcome for all; only the first failure. |
| Equal spellings compare equal: a short and a long word, a missing, empty and null `modifiers`, a null `directObject`, key order. | Comparing JSON text. |
| One case per field, each changing only that field and giving its one canonical path: an adjective's word (`.adjective.word`); an adverb added to a preposition alone gives `….phrase.preposition.modifiers`, and an adverb added to the whole phrase gives `….phrase.modifiers` (separate cases); a name's word (`.head.name[1]`); a correlative (`.correlative`); a written joiner's word (`.joiners[0].conjunction`) and an understood joiner's word (`.joiners[0].understood`); a simple appositive against a compound one (`.appositive`); a nested possessive's word; a shared object's word. | Paths in the JSON as written; one path for both adverbs. |
| Kinds: a `noun` head against a `name` gives `.head` only; the same plus a new modifier gives `.head` and `.modifiers`; swapping two articles with different words gives both `.article` paths; swapping an article and an adjective gives both items' paths; a grown coordination gives `.conjuncts` and `.joiners` only; a single predicate against a compound gives `.predicate`. S02's and H08's records give their expected paths. | A path for every leaf below a changed kind; traversal that stops at the first difference. |
| Alternatives: two-alternative analyses in the other order match; a replaced alternative gives `alternatives[i]` and `reference alternatives[j]`; `[A, A]` against `[A]` gives `alternatives[1]`, and `[A]` against `[A, A]` gives `reference alternatives[1]`; a sentence differing only in its final punctuation gives `sentence` with one alternative and with two. A path at index 10 sorts before index 2. | Order-sensitive alternatives; sets that drop duplicates; `sentence` ignored with several alternatives. |
| An analysis that decodes but fails `validate` is compared. | Validation before comparison. |
| Generated (quickcheck, the existing grammar generators): every analysis has no differences from itself; for analyses of one alternative with a single predicate, replacing `predicate.verb.words[0]` with a word not in the tree, the sentence unchanged, gives exactly `alternatives[0].predicate.verb.words[0]`. | A comparison that always reports something, or never. |
| The report, on scratch copies: a second, constructed run directory reports apart; a missing reply, a reply without a reference, an extra file, an extra directory, a malformed or empty `run.json` (no models, no groups, an unknown group, a model name with `/`), and each bad `reasons.json` case of ruling 5 each fail with the path named, and a bad second run leaves the first run's report unchanged; the writer replaces a missing or stale report; a report with no run directory fails the drift test, and the drift test fails on both; a decoder result with two failures fills one row's detail, joined by `; `; a reason appears in its row; a mismatch without one is under "Unexplained"; `\|` and `\\` cells are escaped; a group with no records reads `0 of 0`. | A report written once by hand; a check that rewrites the file. |
| No tracked SVG changes: the supervising session diffs every tracked `.svg` between the step's kept refs (`refs/tarlatan/<session>/<op>/start..end`); `node scripts/svg-baseline.mjs` passes. | Any change to a drawing. |
| Every new test is shown failing first on its intended assertion, or on an in-place edit restored by overwriting. | A test red only because a module is missing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes`,
   `readable-functional-code` and `decision-core-architecture`. Load
   `gate-integrity` only if you write or change a gate (`scripts/`,
   `gates.test.mjs`, `negative/`), add an exemption, or judge whether a
   green run counts as evidence. Do not edit `AGENTS.md`, `CLAUDE.md`,
   `.claude/`, `.agents/`, `tools/`, `.githooks/`, `.github/`, `web/`,
   `assets/`, `docs/plans/`, `skills/`, `docs/corpus/` (except the
   generated reports in `docs/corpus/skill-runs/`), or anything under
   `test/fixtures/skill-runs/`.
2. Read this file, the design's "Testing the skill", `Format.Analysis`
   and its modules (`Modifier`, `Conjuncts`, `Coordination`),
   `Domain.Grammar` and its modules, `Features.Validate`,
   `analysisLines` in `Program.Render`, the run directory (`run.json`,
   `references/`, the replies for C01, H06, S02 and H08 of each model)
   and the expected file. `scripts/gallery-write.mjs` and its test show
   how a script drives the built library and how a drift test is
   written.
3. Work test-first. No new packages. Place each part by the layer table:
   reading a reply in `Format`, the comparison in `Features`, file
   access in `Runtime`, the report's wiring in `Program`. A rule with no
   published source says so in its module header.
4. Run `npm run format` before handing off, then `npm run check`, `npm
   run test`, `npm run test:slow`, `node scripts/style.mjs`, `node
   scripts/svg-baseline.mjs` and `npm run denylist`.
   - A known sandbox failure: `check` stops at `negative.mjs` on a
     `.claude` path. That is a command failing, not a tool call being
     denied. Report it, then run the checks `check` would have run after
     it one by one (`fonts`, `style`, `spelling`, `vendored`) and go on.
     A tool call that is denied is different: follow `AGENTS.md`, stop
     and quote the denial.
   - `npm run denylist` needs the owner's list, which the sandbox may
     lack; if it exits 1 because the list is missing, report that and go
     on. The supervising session runs it outside.
   - The toolchain and the package caches are already in the worktree
     from earlier tranches; nothing needs the network.
   - Any other gate failure is yours to fix. If fixing it would mean
     changing a gate, a budget or a fixed input, stop and report.
   - Report each command that did not run or stopped, with where and
     why, and each timing failure as it came, without changing a budget.
   - The supervising session runs the owner's check outside the sandbox
     after every step. It is the authority for `check`, timing, the
     denylist and the drawings.

### Rules

- No record-specific code. Every rule keys on the reply's text, the
  analyses and the run directory.
- American spelling everywhere (`scripts/spelling.mjs`, in `check`).
- No lint-disable comments and no warnings. Change no gate except to add
  the report's drift test and its must-fail case.
- Probes and scratch files go under `.build/`, never under `src/` or
  `test/`. You cannot delete repository files. The project's own
  commands may delete what they generate (the build pruning `output/`,
  `negative.mjs`'s `.build/negative`, a test's scratch copy); nothing
  may delete a tracked file or a fixed input.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: files, commands with their results
  and causes, denied commands, mutants, and each record's outcome.

### After the tranche (supervising session, with the owner)

Not part of the session. A run is resumed only with the inputs it began
with: `tools/skill-run/run.mjs` refuses to resume a directory when the
models, the skill's files or a kept reference have changed, so a new run
after any revision goes into a fresh dated directory. Each mismatch
gets a reason in `reasons.json` and either a skill revision or a
reference revision, or the owner's decision to leave it; changed
sentences are run again into a new dated directory, and its report is
generated. The first run's mismatches:
- H06, "the New York press": both models declined, since a name cannot
  modify a noun and splitting it misstates the grammar; the reference
  follows the *Key*'s two slants (owner's choice, 2026-12-05).
- S02, "the United States": both models wrote one name; the reference
  has "United" as an attributive noun, while H04's has the name "United
  States".
- H08, Sonnet: "with the greatest schools of Europe" on "rank" rather
  than shared by the predicate as the *Key* draws it.
