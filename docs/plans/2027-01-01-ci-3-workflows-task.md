# CI-3: mutants, timing and drawings, run by hand on GitHub

Approved by the owner, 2027-01-01, as one of three tasks run in this order: the slow tier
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
- A final job requires one result for each mutant, and a control that passed.

## Timing

The inputs are a base commit, a limit, and optionally which analyses. Both commits are built on
one runner. After one unmeasured pass, each analysis runs six times for each commit, by turns
(the trial took five; `hosted-ci` asks for at least six).

- The time is the process's own user and system processor time, which it reports on exit.
- Each commit's figure is the median, less the median of starting the program and drawing
  nothing. A base figure under 0.1 s counts as 0.1 s, since smaller ones were noise in G4e.
- An analysis fails if the new figure is more than the limit times the base figure.
- Each analysis must end with the same status in every run of both commits. If not, it fails.
- Reading no analysis is a failure.

## Drawings

The input is a base commit. The analyses are all those either commit has, in the folders that
`render-shard.mjs` reads. Each is drawn with both, `docs/gallery/alternatives.json` into a
folder, since it gives several files.

- It lists the drawings that differ, and uploads both versions of each.
- These are failures: an analysis that only one commit has, one that fails to draw in either, a
  file that only one gives, and no analysis at all. A difference alone is only reported.
- It can also run `npm run gallery` on the new commit and upload what it writes, since agents
  no longer run that command on the owner's machine.

## Tests

| Fact | A counterexample the test must catch |
|---|---|
| Each outcome of a mutant is told apart | a crash counted as caught; a partial report counted as caught |
| The same leaf name under two describes is two tests | names compared by leaf |
| A missing, doubled or extra result fails the final job | the results counted only when present |
| Timing, on scripted samples: just past the limit fails, just under passes | the commits exchanged; the mean for the median; the first pass counted; the start not taken off; an analysis left out |
| An analysis whose status differs in one run fails | the status ignored |
| An analysis or a file on one side only, in each direction; a failed drawing; no analyses | two failed drawings read as the same |
| A changed drawing is listed, with both versions | only the new one kept |

## After the handoff, by the coordinator on GitHub

GitHub starts a workflow by hand only once its file is on `main`. So each is first tried from a
throwaway branch with a temporary push trigger, shown to pass once and to fail once. The
triggers are removed before the commit that lands, and each is started once by hand afterward.

## Rules for the agents

- Run no build, test, mutant or timing on this machine, however small. The configuration
  allows only `npm run format` and `npm run denylist`. The coordinator sends each step's tree
  to GitHub and returns the failures, with their messages.
- A reviewer reads the results from GitHub, recorded as rulings, and runs nothing.
- Never push. Never edit AGENTS.md; the coordinator does.
- Keep every existing gate as strict as it is: no allowlist, skipped test or lower floor.
- List in the handoff, for each new test, one change to the code that should make it fail. The
  coordinator runs these on GitHub and records the assertion that caught each.

Load `test-first`, `gate-integrity` and `purescript-gotchas` first.
