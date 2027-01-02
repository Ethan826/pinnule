# Pinnule: agent instructions

Pinnule is a pure, compositional layout engine for traditional
Reed–Kellogg sentence diagrams. It takes a grammatical analysis, supplied
as structured data, and produces backend-independent drawing primitives,
then SVG. It does not parse English. `vision.md` states the intent; read it
first. It is a statement of intent, not a specification.

Status (2026-12-01): Phase 1, the minimal vertical slice, in tarlatan
tranches. T01 to T05 have landed: exact geometry and SVG; the grammar and
diagram ASTs with validation and notation rules; layout by boxes and glue
with per-band extents; JSON decoding, configured fonts' real metrics and
the `pinnule` command; T04b put words on the line; T05 added the analysis skill
(`skills/pinnule-analysis/`), the grammar primer and the gallery. Phase 1
is complete. Phase 2 is designed and planned
(`docs/plans/2026-12-01-phase-2-design.md`, `-plan.md`); its corpus is
`docs/corpus/phase-2.md`; P2-T01 (format v2), P2-T02 (modifiers of
modifiers), P2-T03 (prepositional phrases) and P2-T04 (compounds as forks) have
landed, and P2-T04c (the font embedded in published drawings) and
P2-T04e (fast and slow test tiers), P2-T04b (coordinated modifiers) and
P2-T04f (format and gallery scripts), P2-T04d (descenders clear the slants
under them) and P2-T05 (names, possessives, simple appositives), P2-T05b
(compound appositives), P2-T06 (the CoNLL-U bridge without
coordination) and P2-T06b (coordination in the bridge); P2-T07 ended
in the recorded rejection of a parser package (piping, with a Stanza
recipe in the README); P2-T08 (the skill run: replies compared with
their references, `npm run skill-report`) has landed, and the third skill
run matched all 82 records (2026-12-06), which completes Phase 2. Phase 3 (clauses and verbals) is designed and
planned (`docs/plans/2026-12-06-phase-3-design.md`, `-plan.md`; corpus
`docs/corpus/phase-3.md`); P3-T01 (complements), P3-T01b (load-independent timing), P3-T02a (connector layout), P3-T02b (relative clauses) and P3-T02c ("whose", "where", "when") have landed; P3-T02d
(fork tines spread for a pending clause) was closed without landing, and drawing tasks wait
for the geometry to be corrected to the print
(`docs/plans/2026-12-16-originals-first.md`, then
`docs/plans/2026-12-16-print-geometry-design.md`, tasks G0 to G5; G0, the
fidelity check against the print, has landed). The plan, each tranche's task file and the deferred work
are in `docs/plans/2026-11-30-phase-1-plan.md`.

Before any commit, `npm run denylist` must pass (the git hooks run it).
Before anything lands on `main`, `npm run verify` must pass on that exact
commit, normally in CI.

### Landing through CI

`.github/workflows/ci.yml` runs `verify`'s three parts on separate GitHub
runners (owner, 2026-12-25), because other work on the owner's machine slows
them and spoils the checks that read a clock. It has seven jobs: `check`,
`test`, `slow-1` to `slow-4`, which share out `test:slow`, and `slow-whole`,
which fails unless each of the four ran exactly its tests (CI-1). A slow test
that is added, renamed or deleted changes `test/fixtures/slow-tests.txt` in
the same commit, or every part refuses to run. Each part should finish within
25 minutes (owner, 2027-01-01).
The coordinator first pushes the same files with a `ci.yml` that runs `check`
alone, which takes about three minutes. Once `check` passes, the coordinator
pushes the commit to a `ci/` branch, waits for all seven jobs to pass, then
lands that same commit with `scripts/land.mjs`, without a merge commit. A
push to `main` starts no run, so nothing goes to `main` that has not passed
on a `ci/` branch. A red job is a failure to fix, never one to rerun until it
passes. The repository is public, so whatever a `ci/` branch holds is
published. Agents in a tarlatan session never push.

Before anything lands on `main`, documents included, the coordinator has a
fresh agent read the work, as the `retrospective` skill's "The second reader"
describes, and tells the owner its verdict. For a change to a drawing rule,
the reader also gets the scans and the coordinator's notes, and the
coordinator sets each corpus sentence the rule governs beside its original and
shows the owner every exception. If the verdict is FAILURE STANDS, the
coordinator checks the evidence and talks to the owner before landing (owner,
2026-12-31).

The coordinator then asks the owner to approve the landing. No script checks
that the owner did: with a verdict of `NOTHING` or `LESSON ONLY`, `land.mjs`
lands the commit without asking for the owner's words.

`scripts/land.mjs` refuses a commit that has no recorded verdict (CI-2). Ask
the reader to end the report with two lines, and save the report unaltered:

```
Commit: <full hash>
Verdict: <NOTHING, LESSON ONLY or FAILURE STANDS>
```

The labels `Commit:` and `Verdict:` may appear nowhere else in the report.
Once the owner has approved, run:

```
node scripts/second-reader.mjs record COMMIT REPORT
GITHUB_TOKEN=$(gh auth token) node scripts/land.mjs COMMIT
```

For `LESSON ONLY`, add `--recorded-in` with the absolute path of a file, and
`--lesson` with words that the file contains. For `FAILURE STANDS`, add
`--owner-approved` with the owner's words, and `--date`.

`land.mjs` checks the ancestry, the denylist, the CI runs and the verdict. It
then pushes the commit and moves local `main`. It refuses the commit if any
run on it from a `ci/` branch failed, was canceled, was run again or has not
finished. A second push to a `ci/` branch cancels the run in progress there,
so wait for that run or use another branch. A changed commit needs a new run
and a new reading.

Git runs `.githooks/pre-push` before each push. The hook makes the same four
checks on a push to `main`, and runs the denylist on a push to any other
branch or a tag. Never use `git push --no-verify`, which skips the hook.

When a task is revised after the owner approved it, the coordinator gives a
fresh agent only the approved text and the revised text, and asks for every
difference. The coordinator shows the owner each one before the session
opens (owner, 2027-01-01).

Builds and tests run on GitHub, never on the owner's machine (owner,
2027-01-01), because many agent sessions share it. This covers `build`, `check`, both test tiers, single
specs and script tests, `gallery`, mutants, timing, and drawing the corpus
in bulk. No test is too small to count. An agent in a tarlatan session
writes the code and its tests and runs neither; the coordinator pushes the
result to a `ci/` branch and returns what fails. These stay local: reading
and editing, `npm run format`, `npm run denylist`, and cropping the scans
and setting them beside drawings to look at. `.claude/settings.json` denies
build and test commands to every Claude session here, the coordinator's
included. It reads a command as typed, so a script that runs one gets past
it, and it does not bind Codex. Where `test-first` asks to watch a test fail,
a mutant run on GitHub stands in for it.

The tests have two tiers (P2-T04e): `npm run test`, the fast tier, and
`npm run test:slow`. `verify` runs both. Run `npm run format` before a
handoff. After any change to drawings the coordinator has
`npm run gallery` run on GitHub and brings its files back (it writes the
gallery, previews and plain fixtures itself); never copy drawings by hand
(P2-T04f).
`verify` runs `check` (strict build, purs-tidy, layout, imports, negative
cases, fonts, style, vendored skills) and `test` (the PureScript specs and the
gates' own tests).
`denylist` is separate because its list exists only on the owner's
machine; there it also runs from the git hooks and as a tarlatan check.

## Sensitive material

`~/.config/pinnule/denylist` lists strings that must never enter this
repository, a commit message, a task file, a brief or a tool argument. The
list lives outside the repository so it cannot leak itself. Do not read it
into a conversation, print it, or copy its entries anywhere; the gate
prints only file names and line numbers. The pre-commit and commit-msg
hooks in `.githooks/` run it (`git config core.hooksPath .githooks` in
the owner's clone; it fails closed where the list is missing). The stress-test sentence in `vision.md` is a stylized stand-in;
there is no other version to look for.

## Architecture

Use the decision-core architecture (skill `decision-core-architecture`),
written in PureScript as purescript-rows-and-newtypes describes. Load
`purescript-gotchas`, `purescript-rows-and-newtypes` and
`readable-functional-code` before writing or reviewing PureScript, and
`test-first` before any code change. Copies of these and of
`decision-core-architecture`, `compose-published-primitives` and
`gate-integrity` are vendored in `.claude/skills/` (Codex reads them
through the link `.agents/skills`), pinned by
`.claude/skills/VENDORED.json`. Refresh them
from `git archive` of a commit of the source repository and rewrite the
manifest; never edit a copy.

Layers, by module prefix. A module whose name starts with none of these
fails the imports gate.

| Layer | Holds | May import |
|---|---|---|
| `Domain` | grammar AST, diagram AST, geometry, primitives, the text-metrics capability as a type | Domain |
| `Features` | notation rules (grammar to diagram), layout (diagram to primitives) | Domain |
| `Format` | decoding analyses, serializing primitives (SVG, later TikZ) | Domain |
| `Runtime` | file IO, real font metrics | Domain |
| `Program` | wiring | all of the above |
| `Facade` | the CLI | Domain, Features, Format, Program |

Domain, Features and Format are pure: no `Effect`, `Node`, `Web` or
`Unsafe` module and no foreign (`.js`) file. `scripts/imports.mjs` enforces
the table from `purs graph`. Format may not import Features, stricter than
the skill: the primitives Format serializes are Domain types.

- Pure and total in the core. Failures are values: `Either (Variant r)`
  with open rows. No `unsafePartial`, `unsafeCoerce` or `fromJust` outside
  `Facade` and tests.
- Newtypes with private constructors for every meaning; no `Newtype` or
  `Generic` on a type with an invariant.
- Text measurement is a capability passed as a record. Tests use fixed,
  deterministic metrics; no browser in the core.
- Geometry that must satisfy a law uses an exact representation (integer
  units), and the law is tested with exact equality through the `Gen`
  variants of `quickcheck-laws`. Claim no instance whose law does not hold.
- No sentence-specific coordinates or special cases, ever. A layout that
  needs one is a missing combinator.
- Compose published algorithms (skill `compose-published-primitives`):
  tidy-tree layout, contour-based packing and the like.
- The print decides what a drawing looks like. Reed and Kellogg's *Key*
  (1889) is the model, and *Higher Lessons* (1896) beside it; the *Key*
  governs where they differ (owner, 2026-12-16). Every slope, height,
  weight, gap, joining point and arrangement cites a page and sentence,
  or a measurement in `docs/research/2026-12-16-print-proportions.md`.
  Spacing may be a little tighter than the print; arrangement may not
  differ, apart from the owner's recorded choices.
- No original means stop and ask. Saying that a rule has no source does
  not permit it. Show the owner the nearest originals; the owner refuses
  the input or approves a named extension. Before saying that no example
  exists, look at the pages and list them: a text search of the scans
  misses diagrams.
- A new or changed drawing rule applies to approved designs and plans that
  are not built yet. Check each one against the print, and correct it with
  the owner, before drafting the next task from it. The compound sentence
  was designed on 2026-12-06 with a slanted connector that HL p. 134 rules
  out, and the check of 2026-12-16 covered only what was already drawn.
- Originals beside proposals. A task that changes a drawing opens with
  crops of the originals beside the proposed drawing, and so does every
  preview sent to the owner. Exact arithmetic serves the look: where the
  two conflict, find another exact representation.

## Style

`readable-functional-code` governs: `where` over `let … in`, named
lambdas, branches that call named functions, eliminators over two-arm
matches, named numbers, the per-declaration budgets, 80 columns and 250
lines per file (`scripts/layout.mjs`), top-down module order, no
abbreviations. `purs-tidy` formats with `.tidyrc.json` (unicode, width 80).
The build is strict: warnings fail it.

## Gates

Fonts are configuration: each lives in `assets/fonts/<id>/` with a
`source.json` pinned to an upstream commit and hashes, and
`tools/fonts/build.py` regenerates its `metrics.json` and `LICENSE.txt`
byte for byte. `scripts/fonts.mjs` checks every entry offline.

A guarantee that some program does not compile (a hidden constructor, an
absent instance) is tested by a case in `negative/`, which
`scripts/negative.mjs` builds and requires to fail with the error its
`-- expect:` line names. Its header gives the rules for writing a case.

Each gate in `scripts/` states what it checks and its blind spot in its
header, and `scripts/gates.test.mjs` holds its must-fail cases. A new gate
or rule comes with its must-fail case (skill `gate-integrity`). No
allowlists.

## Writing

American spelling, in code and prose alike: `scripts/spelling.mjs`
(part of `check`) refuses the British forms listed in
`scripts/spelling-words.txt`; add a form there when one slips past it.
Run the humanizer skill on README prose.

## Tool denials under tarlatan

A don't-ask Bash denial of a read or edit inside the worktree is tool
routing, not a policy denial: make the same change with Read, Edit or
Write. A denial of the effect itself (anything outside the worktree, a
protected path, or the purpose of a denied command such as git commit,
push or config) is a stop, as the baseline below says (tarlatan owner's
ruling, 2026-12-01).

<!-- agent-baseline:start v6 -->
## Agent baseline

These rules hold in every session and every subagent. They live here
because skills load only when they trigger, and this file is always read.
The agent-baseline skill installs this block from its source file, so
change that file and reinstall.

- Own every failure you see: name it in your report, then fix it or file
  it. "Already broken" exempts nothing, and a check that fails and then
  passes on a rerun has still failed. Fix every instance of a pattern,
  including the ones nobody pointed at. Writing a limitation down instead
  of fixing it keeps the failure. Treat each check as a floor: never
  loosen a tolerance, weaken an assertion, or delete a test to get green
  (root-cause-debugging).
- When a check, a review, or the user finds a defect, or you find your own
  mistake, ask at once what let it through: which rule, skill, or gate
  should have caught it, and why it did not. Say so in your report, say
  where else it occurs, and fix that cause as well as the instance: name
  the test, script, or gate that now stops it. A promise, a note, or firmer
  wording for a rule that was already broken is not a fix. If the change
  needs approval, propose it in the report and ask
  (root-cause-debugging).
- When you find that you made a mistake, broke a rule, or reported
  something wrongly, in this session or in a step that your log records,
  you must open the retrospective skill before you commit. Where the skill
  is not installed, tell your human partner what you did and wait for
  their answer before you commit (retrospective).
- Never use an escape hatch: no lint-disable or type-checker suppression
  comments, no casts or non-null assertions to silence the compiler, no
  skipped or focused tests, no new allowlist entries, and no edits to
  checks or configs to get green. Overriding a rule on your own judgment
  is worse than a mistake, however good the reason. If a rule blocks you,
  stop and report the line and the rule.
- In coding practice, take the stricter option without asking. Product
  decisions, such as a threshold, a default, or behavior a user would
  notice, go to the human.
- Run the command that proves a claim before you make the claim
  (verify-before-claiming).
- You must run the humanized-prose-review skill on any prose that other
  people will read (a README, documentation, release notes, a pull request
  description) before you show it, commit it, or paste it into a task. Put
  the summary line of its linter beside the text. Prose with no summary line
  has not been reviewed. Running the examples on a page checks its facts,
  and says nothing about whether a reader can follow it. For a commit
  message, you must run the linter, with `--plain`. Where the skill is not
  installed, say that the prose is unreviewed.
- Stage explicit paths, never a directory. Leave the user's untracked
  files alone; they are the user's work in progress.
- Never push, publish, or file anything remotely without an explicit OK
  for that action. One OK covers one action. If CI or deploys are
  billed, batch commits and wait to be asked (landing-a-branch).
- If a tool call is denied, stop and quote the denial. Never reach the
  same effect another way, since that defeats the policy behind the
  denial. A message that only asks you to reshape a command
  is not a denial; follow it.
- Brief every subagent as if it sees only this file and its brief. Some
  harnesses pass memory or the conversation to a subagent and some do
  not, so never rely on either. Put the rules a subagent needs in this
  file or in its brief (dispatching-agents).
- Before expensive agent work, state the cost, and wait for a yes when
  the cost is large; the human pays for it. Answer status questions
  cheaply.
- Count a finding as captured only once it has a durable record, such as
  an issue. A chat message or an agent report does not count
  (decisions-as-issues).
- Use no emoji anywhere. Write words such as PASS and FAIL instead.
<!-- agent-baseline:end -->
