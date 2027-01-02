# CI-3: mutants, timing and drawings, run by hand on GitHub

The owner approved the CI task as one task (dfb5cea) and its split in three, 2027-01-01. The
table at the end gives every point that differs from the approved text. Codex reviews this task
as it now stands before its session opens.
The three run in this order: the slow tier
(CI-1), the landing script (CI-2), the workflows run by hand (CI-3). The Claude steps may cost
$40 for all three together; past that the coordinator stops and asks. Claude implements and
corrects, Codex reviews first and holds the gate.

## Task

Each drawing task has rewritten these workflows on a throwaway branch. Put them on `main`, so
that this work goes to GitHub by default. Start from these commits, which the local repository
holds:

| Workflow | Start from |
|---|---|
| mutants | `mutant.mjs` at 5ebacd1ec283f776618fd18d7fef6b0d78bc34dd |
| timing | `timing.py` at 18a4a06b717044444cc9a40150b022edeead41a4 |
| drawings | `render-shard.mjs` and `compare-trees.py` at d4690d6eeb5332bbed57bd1723a6452022d35fd3 |

Each starts only by `workflow_dispatch`, has read access only, pins its actions as `ci.yml`
does, and runs at most ten jobs at once. Inputs reach scripts through environment variables and
are never pasted into a shell command. The Python becomes Node scripts in `scripts/`.

## Mutants

The input is a JSON list: a name, a file, the text to replace, the replacement, and the full
name of the test that should fail. A control with no edit runs first. Each mutant then runs
alone through the fast tier, and its failing assertion is printed.

- The runner writes each test's full name and outcome to a file, and its message if it failed.
  The script reads that file, never the console.
- A mutant is caught only if the run finished and the named test failed. These are failures,
  each told apart: a text that does not occur exactly once, no compile, a crash, a survivor,
  and a mutant caught only by another test.
- An empty list is a failure.
- A final job requires one result for each mutant, and a control that passed.

## Timing

The inputs are a base commit, a limit, and optionally which analyses. Both commits are built on
one runner. After one unmeasured pass, each analysis runs six times for each commit, by turns
(the trial took five; `hosted-ci` asks for at least six).

- The time is the process's own user and system processor time, which it reports on exit.
- Each commit's figure is the median, less the median of starting the program and drawing
  nothing. A base figure under 0.1 s counts as 0.1 s, since smaller ones were noise in G4e
  (owner, 2027-01-01).
- An analysis fails if the new figure is more than the limit times the base figure.
- Each analysis must end with the same status in every run of both commits. If not, it fails.
- Reading no analysis is a failure.
- The script's header says that it misses any slowdown below the limit, and, for a base figure
  under 0.1 s, any below the limit times 0.1 s.

## Drawings

The input is a base commit. The analyses are all those either commit has, in the folders that
`render-shard.mjs` reads. Each is drawn with both, `docs/gallery/alternatives.json` into a
folder, since it gives several files.

- It lists the drawings that differ, and uploads both versions of each.
- These are failures: an analysis that only one commit has, one that only one commit draws, a
  file that only one gives, and no analysis at all. An analysis that both commits refuse, as
  `DS11` is meant to be, must be refused in the same words, or that is a failure too. A difference alone is only
  reported.
- It can also run `npm run gallery` on the new commit and upload what it writes, since nobody
  runs that command on the owner's machine now.

## Tests

Each refusal is tested with its complete message, and passes once its one defect is removed.

| Fact | A counterexample the test must catch |
|---|---|
| Each outcome of a mutant is told apart | a crash counted as caught; a partial report counted as caught |
| The same leaf name under two describes is two tests | names compared by leaf |
| A missing, doubled or extra result fails the final job, and so does an empty list | the results counted only when present |
| Timing, on scripted samples: just past the limit fails, just under passes | the commits exchanged; the mean for the median; the first pass counted; the start not taken off; an analysis left out |
| An analysis whose status differs in one run fails | the status ignored |
| An analysis or a file on one side only, in each direction; a drawing that only one commit refuses; two refusals in different words; the same refusal in both let through; no analyses | every refusal read as the same; every refusal read as a failure |
| A changed drawing is listed, with both versions | only the new one kept |

## After the handoff, by the coordinator on GitHub

GitHub starts a workflow by hand only once its file is on `main`. So each is first tried from a
throwaway branch with a temporary push trigger, shown to pass once and to fail once. The
triggers are removed before the commit that lands, and each is started once by hand afterward.
The coordinator adds the three workflows to AGENTS.md before landing.

## Rules for the agents

- Run no build, test, mutant or timing on this machine, however small. The configuration
  allows only `npm run format` and `npm run denylist`. The coordinator sends each step's tree
  to GitHub and returns the failures, with their messages.
- A reviewer reads the results from GitHub, recorded as rulings, and runs nothing.
- Never push. Never edit AGENTS.md; the coordinator does.
- The coordinator pushes each step's tree with the `check` job alone first, which takes three
  minutes, and starts the other jobs once it passes.
- No test here can be watched to fail before its code exists. The mutants run on GitHub stand in
  for that. One counts as caught only if the named test fails on its own assertion.
- Keep every existing gate as strict as it is: no allowlist, skipped test or lower floor.
- List in the handoff, for each new test, one change to the code that should make it fail. The
  coordinator runs these on GitHub and records the assertion that caught each.

Load `test-first`, `gate-integrity` and `purescript-gotchas` first.

## Changes from the approved text (dfb5cea)

The owner approved these on 2027-01-01.

| Approved | Now | Why |
|---|---|---|
| Nothing on very short times | A base time under 0.1 s counts as 0.1 s | Smaller times were mostly noise (owner, 2027-01-01) |
| The two commits end differently on an analysis | Any one run of either ends differently | One odd run is a fault too |
| An analysis missing from either side fails | So does one that only one commit draws, a file that only one gives, and two refusals in different words | Two failed drawings could look the same (Codex, F5) |
| Nothing on the gallery | The workflow can also run `npm run gallery` and upload the result | Nobody runs it on the owner's machine now |
| A mutant's test is read from the run's output | The runner writes each test's name, outcome and message to a file, and only that is read | Two tests can share a last name (Codex, F8) |
