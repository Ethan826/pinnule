# T05: the analysis skill and the developer documentation

## Task

The last tranche of Phase 1 (`docs/plans/2026-11-30-phase-1-plan.md`;
the owner placed it before Phase 2 on 2026-12-01). T01 to T04b give a
command that decodes, validates and draws an analysis written as JSON.
This task adds what lets a language model write that JSON and a developer
read it: the analysis skill (`vision.md`, "The analysis skill"), a gate
that keeps every example in it working, a grammar primer, docstrings on
the grammar and diagram constructors, and a gallery of rendered
constructs ("Documentation for developers without grammatical
background" in the plan).

### Owner rulings for this task (do not reopen)

1. **The skill** is `skills/pinnule-analysis/SKILL.md`, in the Agent
   Skills format: YAML front matter with `name: pinnule-analysis` and a
   `description` that says when to use it (encoding an English sentence
   for Pinnule), then the body. It may split detail into further `.md`
   files in the same directory, linked from `SKILL.md`. It covers, for
   Phase 1's constructs only:
   - the analysis procedure of traditional grammar, in the order the
     vision gives (the finite verb, then its subject, then the object,
     then modifiers, working outward);
   - the JSON format (T04 ruling 1), field by field and category by
     category, with what each category means in plain words;
   - how to write genuine ambiguity as several `alternatives`, and when
     to do so instead of choosing;
   - how to check an encoding, and the limit of that check: validation
     proves the analysis is complete and well formed, not that it is
     grammatically right. The skill gives one copyable workflow that
     works from a checkout:

     ```sh
     npm run build
     node bin/pinnule.mjs check sentence.json
     node bin/pinnule.mjs render sentence.json > sentence.svg
     node bin/pinnule.mjs render sentence.json --out-dir drawings
     ```

     and says when each `render` applies: one alternative writes one
     SVG to stdout (redirect it to a file); several alternatives need
     `--out-dir`, which writes `drawings/1.svg`, `drawings/2.svg` and so
     on, and without it `render` exits 2 and writes nothing. It states
     the exit statuses (0, 1 for a wrong analysis, 2 for usage or font
     problems) and that errors name their JSON path;
   - worked examples: every required example of ruling 3, each once.
2. **Sentences Pinnule cannot draw yet.** The skill tells the model to
   say so and produce no analysis: name the constructs the sentence needs
   that Phase 1 lacks (prepositional phrases, compound parts, clauses,
   complements, verbals, appositives, understood elements, indirect
   objects, modifiers of modifiers), and stop. It never approximates by
   dropping words or forcing a word into a category it does not have.
   The skill lists those constructs and gives two or three short
   sentences it must decline, as prose or `text` blocks, never as `json`
   blocks.
3. **Examples are inline, named and gated.** A new gate,
   `scripts/examples.mjs`, wired into `npm run check` after the build,
   reads two document sets: the skill (every `.md` file under
   `skills/pinnule-analysis/`, taken together) and the primer
   (`docs/grammar-primer.md`).

   *The Markdown subset it reads.* An example is exactly three lines'
   worth of syntax around its JSON: a marker line
   `<!-- example: <name> -->` (exactly that, at column 0, `<name>` in
   lowercase letters, digits and hyphens), then on the next line an
   opening fence that is exactly three backticks and `json` at column 0,
   then the JSON, then a closing fence that is exactly three backticks at
   column 0. Other fenced blocks are allowed only in the same narrow
   form: three backticks and a lowercase word (`sh`, `text`) at column 0,
   closed by exactly three backticks at column 0. Anything else that
   could hide or fake an example is a finding, and nothing inside it
   counts toward coverage:
   - a fence of four or more backticks, or of tildes;
   - an indented fence, or one inside a block quote (`> ```);
   - whitespace before or after the language tag, or an info string that
     starts with `json` but is not exactly `json`;
   - a `json` block without its marker line, or a marker line not
     followed by a `json` fence;
   - a line starting with three backticks inside any open block, other
     than its closing fence (so no block can sit inside another);
   - an unclosed fence;
   - any HTML comment other than a marker line, since a comment can hide
     a block;
   - a name used twice in one document set.

   *What each example must do.* Each is run through the compiled
   `Program` with in-memory capabilities, as the tests do. `check` must
   exit 0 with empty stdout and stderr. With EB Garamond, a single
   alternative's `render` must exit 0 with empty stderr, no file written
   and exactly one SVG document on stdout; several alternatives' `render
   --out-dir out` must exit 0 with empty stdout and stderr and write
   exactly `out/1.svg` to `out/<n>.svg`, one per alternative, and
   nothing else.

   *Coverage.* Each document set must hold every required example, by
   name, and each named example must show its construct in its decoded
   JSON, so ten copies of one analysis cannot pass:

   | Name | Must show |
   |---|---|
   | `noun-subject` | a noun head, a one-word verb, no modifiers anywhere, no direct object |
   | `pronoun-subject` | a pronoun head in the subject |
   | `verb-phrase` | a verb of two or more words |
   | `article` | an `article` modifier |
   | `adjective` | an `adjective` modifier |
   | `attributive-noun` | a `noun` modifier |
   | `adverb` | an `adverb` among the predicate's modifiers |
   | `direct-object` | a direct object |
   | `object-modifiers` | a direct object with at least one modifier |
   | `alternatives` | two or more alternatives |

   Further named examples are allowed. Each failure names its file, the
   marker or fence line, and the cause (the command's stderr, the
   unexpected output, or the missing construct).

   Its header states what it checks and its blind spot: it cannot judge
   whether an analysis is grammatically right, it reads only the files
   above, and it reads only the Markdown subset described. Its must-fail
   cases go in `scripts/gates.test.mjs` (see the test table).
4. **The primer** is `docs/grammar-primer.md`, written for developers
   who never learned traditional grammar. For each term the code uses
   (sentence, clause, subject, predicate, verb, direct object, modifier,
   noun, pronoun, article, adjective, attributive noun, adverb, and
   "alternative analysis") it gives the meaning in plain words, an
   example sentence, the analysis as a named, gated `json` block, and the
   rendered diagram from the gallery. It also says what Phase 1 cannot
   draw yet (ruling 2's list) and that later phases will add sections.
   It stands on its own; the skill does not depend on it, and the skill
   is not the primer.
5. **Docstrings.** Every constructor and record field of the grammar AST
   (`Domain.Grammar`, `Domain.Grammar.Head`, `Domain.Grammar.Modifier`)
   and the diagram AST (`Domain.Diagram`) gets a docstring that names the
   construct in plain words, gives a one-line example (a sentence and the
   word in question), and cites the section of
   `docs/research/2026-11-30-notation-reference.md` it follows (for
   instance 2.2 for the subject–predicate divider, 2.6 for a diagonal
   modifier). No code changes in those modules.
6. **The gallery** is `docs/gallery/`, built from one analysis per
   construct of ruling 3's table, each saved as `<name>.json` under the
   same name. An analysis with one alternative is drawn as `<name>.svg`;
   one with several as `<name>/1.svg`, `<name>/2.svg` and so on, exactly
   as `pinnule render --out-dir <name>` writes them (EB Garamond,
   reference style). `docs/gallery/README.md` shows each entry with its
   sentence, a line on the construct, a link to its JSON, and every
   alternative's drawing, each captioned with its reading. The three
   reference sentences are among the entries, under their existing names
   where those fit the table. The `alternatives` entry is "French
   teachers protest.": *French* as an adjective (teachers who are French)
   or as an attributive noun (teachers of French). Both readings draw
   *French* on the same slant, so the two SVGs are identical; the
   captions say so and explain that the analyses differ while the
   drawings do not. A test (`scripts/gallery.test.mjs`, run by `npm run
   test`) renders every `<name>.json` through `bin/pinnule.mjs` and
   fails unless the committed files are exactly the rendered set (no
   missing, extra or misnamed file) with identical bytes, and unless the
   page shows every drawing and links every JSON. The primer's diagrams
   are the gallery's files.
7. **Scope.** No change to the JSON format, the CLI, layout or any
   `src/` code other than docstrings. If writing the skill shows the
   format is hard for a model to write, record that as a finding in the
   handoff; do not change the format.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| The examples gate passes the committed skill and primer and reports, per document set, the names it found. | A gate that passes because it found no blocks. |
| Each Markdown near-miss of ruling 3 is a finding, one fixture each: four backticks, tildes, an indented fence, a block-quoted fence, ```` ``` json````, ```` ```json ```` with a trailing space, `json5`, a `json` block without a marker, a marker without a block, a fence line inside an open block, an unclosed fence, a block inside an HTML comment, a repeated name. | A gate tested only on passing documents. |
| Hidden blocks do not count: a document set whose only `adverb` example sits inside an HTML comment, or inside a four-backtick block, or in a block quote, fails coverage for `adverb` as well as reporting the hiding form. | A scanner that counts fence-like lines. |
| Coverage is by construct: ten copies of the `noun-subject` analysis under the ten required names fail for every name but `noun-subject`; a set missing one required name fails naming it. | A floor on the number of blocks. |
| Running each example: a decode failure, a validation failure (a word missing from the tree) and a two-alternative example whose writes are tampered with (in a test double: one file missing, one extra) are each reported; a single alternative with two SVG documents on stdout is reported; exit 2 is never taken as success. | Checking only the exit status. |
| The skill is one document set: a required example in a linked file of `skills/pinnule-analysis/` counts; the same example in a file outside it does not. | Counting per file, or reading the whole repository. |
| The gallery test passes on the committed gallery, and fails (each shown on an in-place change, then reverted) when one SVG is edited by a byte, when one alternative's SVG is removed from `alternatives/`, when an extra SVG is added, and when an entry or one alternative's drawing is missing from the page. | A drift check that compares a file with itself, or only files that exist. |
| Every constructor and every record field of the grammar and diagram ASTs has a docstring with a plain name, an example and a notation reference section; the handoff lists each constructor and field with its section. | Docstrings on constructors only. |
| `skills/pinnule-analysis/SKILL.md` front matter is read with `name` and `description`, and the gate refuses a skill without it. | A skill without front matter. |
| Every new test shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `gate-integrity`,
   `readable-functional-code`, `purescript-gotchas` and `test-first`
   before writing code. Do not edit `AGENTS.md`, `CLAUDE.md`, anything
   under `.claude/` or `.agents/`, `tools/`, `.githooks/`, `.github/`,
   `web/`, `assets/`, the existing gates in `scripts/` or their
   configuration, the repository's `README.md`, or `docs/` outside
   `docs/grammar-primer.md` and `docs/gallery/`. In `scripts/` add only `examples.mjs`,
   `gallery.test.mjs` and the new cases in `gates.test.mjs`; in
   `package.json` change only `check` to run the new gate.
2. Read `vision.md` ("LLM integration"), T02's and T04's task files
   (T04 ruling 1 is the format), `Format.Analysis`, `Features.Validate`,
   `Program.Command`, `test/Test/Cli.purs`, the notation reference's
   sections 2.1 to 2.3, 2.6 and 2.20, and its section 3.
3. Work test-first.
4. No new packages, npm or PureScript. The gate's front-matter check
   reads the few YAML lines itself and refuses anything else.
5. Run `npm run check`, `npm run test` and `npm run denylist`. All three
   must pass.

### Rules

- Example sentences are invented or common textbook sentences; none is
  taken from a real person's document.
- Prose follows the house style of the existing docs: plain words, no
  marketing, no bold labels as headings.
- No lint-disable comments, no warnings, no change to a gate other than
  wiring in the new one. If a gate blocks you, stop and report the line
  and the rule.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: each file changed, every command run
  with its result (repeated runs grouped with counts; each failing run's
  cause; each denied command's text), each mutant made and reverted, any
  difficulty the format gave a model-shaped reader, and anything you
  could not do. Each correction round's handoff restates that list,
  updated.
