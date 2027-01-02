# CI-2: a landing script and a pre-push hook

The owner approved the CI task as one task (dfb5cea) and its split in three, 2027-01-01. The
table at the end gives every point that differs from the approved text. Codex reviews this task
as it now stands before its session opens.
The three run in this order: the slow tier
(CI-1), the landing script (CI-2), the workflows run by hand (CI-3). The Claude steps may cost
$40 for all three together; past that the coordinator stops and asks. Claude implements and
corrects, Codex reviews first and holds the gate.

Needs CI-1 on `main` first, for the names of its jobs.

## Task

Nothing but the coordinator's memory now stops a commit from landing without a green run or a
second reader. Add a script that lands a commit only when both are shown, and a `pre-push` hook
that makes the same checks on any push to `main`, and runs the denylist on a push to any branch
(owner, 2027-01-01).

## The checks

One module makes them, for the script and the hook alike. Each names what it found.

1. **Ancestry.** The commit descends from `origin/main`, freshly fetched.
2. **Denylist.** All of the commit's files pass, and so does every commit being landed: the
   files it adds or changes, and its message. They are read from git's objects and never from the checkout, so text added in one
   commit and removed in the next is still found. A missing or empty list is a refusal.
3. **CI.** Of the runs of `ci.yml` whose head is this same commit, count those started by a push to a
   `ci/` branch. At least one has passed, with exactly the seven jobs of CI-1, each once and
   each `success`. None has failed, in any attempt: a rerun that passes does not clear a red
   attempt. None is still running, and none was canceled (owner, 2027-01-01): `ci.yml` cancels a
   run when its branch is pushed again, and a job may have failed before that. Every page of
   GitHub's
   answer is read, and an answer that cannot be read is a refusal.
4. **Second reader.** The record below exists for this same commit.

## The record of the verdict

`node scripts/second-reader.mjs record COMMIT REPORT` reads the reader's saved report. Its last
two lines must be `Commit: <full hash>` and `Verdict: <one of the three>`, each appearing once
in the report. It refuses a report on another commit. It writes a git note under
`refs/notes/second-reader`, which is never pushed: the verdict, and the report's path and
SHA-256. The landing check reads the report again and requires the same hash.

- `NOTHING` needs no more.
- `LESSON ONLY` needs `--recorded-in`, the file that now holds the lesson.
- `FAILURE STANDS` needs `--owner-approved`, the owner's words approving the landing after
  being told of the failure, and `--date`.

## Landing

`node scripts/land.mjs COMMIT` makes the checks, then requires local `main` to be an ancestor
of the commit, then pushes the commit's full hash to `refs/heads/main` without force, then
fast-forwards local `main` in the checkout that holds it. If `main` on GitHub has moved since
the fetch, the push is refused and nothing moves. If GitHub moved and local `main` could not,
it says so, exits with failure, and prints the command that finishes the job.

`.githooks/pre-push` reads every line git gives it. For each that updates `refs/heads/main`, on
any remote, it checks the commit being pushed, whatever local `main` is, and it refuses a
deletion. For any other branch it makes check 2 alone, on every commit beyond `origin/main`
(owner, 2027-01-01). On that day eight throwaway commits made with `git commit-tree`, which runs
no hook, reached GitHub without it. They were clean.

## Provenance

| Component | Source |
|---|---|
| The hook's input, one line for each ref | git's `githooks` manual, "pre-push" |
| Notes | git's `git-notes` manual |
| Runs, attempts and jobs | GitHub's REST API, "Workflow runs" and "Workflow jobs" |
| The three verdicts | The `retrospective` skill, "The second reader" |

## Blind spots, to be stated in the headers

- The checks trust the workflow file in the commit. The second reader sees its diff.
- The coordinator writes the note. It shows that a report gave that verdict, and cannot show
  that the reader was given everything.
- `git push --no-verify` skips the hook.

## Tests

They use temporary repositories with real refs, an invented denylist, and saved answers in
place of GitHub's. They never use the network, the real list or the real `main`. Each refusal
is tested with its complete message, and passes once its one defect is removed.

| Fact | A counterexample the test must catch |
|---|---|
| A commit that meets all four lands, and both `main`s move | a script that refuses everything |
| Each broken condition alone is refused, and neither `main` moves | the push before the checks |
| Denylisted text in a file that no new commit changes; in a middle commit, and in a middle message, with a clean tip and a clean checkout | only the tip, or only the checkout, searched |
| No run; a run on another commit; a run started by hand; a canceled run beside a green one; a red first attempt under a green second; an older red run on the second page; a job missing, extra, doubled or skipped; an unreadable answer | the newest run alone read |
| A report on another commit, with two verdicts, or with the verdict only quoted in its text; a report changed after it was recorded; a note on the parent; each missing option | the note's presence alone checked |
| Local `main` diverged; GitHub's `main` moved after the fetch; the local update failing after the push | success reported in the last case |
| The hook: `main` as the second ref; a source other than local `main`; a deletion; another remote; a clean `ci/` branch let through; a `ci/` branch with denylisted text in a middle commit, or in a message, refused | only the first line read; only `main` checked |

## After the handoff, by the coordinator

Run everything on GitHub, update AGENTS.md, and land this task with its own script.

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
- Never run `land.mjs` or `second-reader.mjs` against this repository.

Load `test-first` and `gate-integrity` first.

## Changes from the approved text (dfb5cea)

The owner approved these on 2027-01-01.

| Approved | Now | Why |
|---|---|---|
| The denylist on the commit's files and every message | Also on what each new commit adds or changes | Text removed by a later commit is still published (Codex, F10) |
| The newest CI run is green, and no earlier one was red | Every run on the commit is read, each attempt included | A green rerun hides a red attempt (Codex, F9) |
| Any run of `ci.yml` | At least one green run was started by a push to a `ci/` branch | AGENTS.md already asks for that |
| The report states the verdict | Its last two lines give the commit and the verdict, and it is read again at the landing | A verdict quoted in the text, or a report on another commit, could pass (Codex, F11) |
| Nothing on local `main` | It must be an ancestor of the commit | Otherwise GitHub moves and local `main` cannot (Codex, F12) |
| The hook leaves other branches alone | It runs the denylist on them, and refuses to delete `main` | Eight pushes went out unchecked (owner, 2027-01-01, for the denylist) |
