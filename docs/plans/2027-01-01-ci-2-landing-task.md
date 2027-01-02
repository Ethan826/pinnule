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

## What is refused outright

Pinnule has one repository, a linear history and no reruns. The scripts refuse anything else, and
do not try to judge it:

- a `main` on any remote but `origin`, an `origin` whose fetch and push URLs differ, or one that
  is not the GitHub repository whose runs are read;
- a merge commit, or a shallow clone, among the commits to be checked;
- a run of `ci.yml` with more than one attempt;
- an object, a note, a report or an answer from GitHub that cannot be read whole.

## The checks

One module makes them, for the script and the hook alike. Each names what it found.

1. **Ancestry.** `origin/main` is fetched now, and a failed fetch is a refusal. The commit descends
   from it. The hook uses the old hash that git gives it, which must be the fetched one.
2. **Denylist.** All of the commit's files pass, and so does every commit being landed: the
   files it adds or changes, and its message. They are read from git's objects and never from the
   checkout, so text added in one commit and removed in the next is still found. The matching,
   the messages (a name and a line, never the text) and the skipping of binary files are
   `scripts/denylist.mjs`'s own, and its three modes stay as they are. A missing or empty list is a
   refusal. The check says how many files and messages it read, and reading none is a refusal.
3. **CI.** Take the runs of `ci.yml` whose head is this same commit and that a push to a `ci/`
   branch started. There is at least one. Every one has completed with `success` on its first
   attempt, with exactly the seven jobs of CI-1, each once and each `success`. So any other ending
   refuses the commit: failed, canceled (owner, 2027-01-01), timed out, skipped or one not known
   today. So does a run still going. GitHub's words for these are data: keep them in
   `test/fixtures/`, as `job-results.json` does, since the spelling gate refuses one of them. Every page is read until `total_count` results
   are in hand, for runs and for jobs.
4. **Second reader.** A verdict is recorded for this same commit, as below.

## The record of the verdict

`node scripts/second-reader.mjs record COMMIT REPORT` reads the reader's saved report. Its last
two lines must be `Commit: <full hash>` and `Verdict: <one of the three>`, each appearing once
in the report. It refuses a report on another commit. It writes a git note under
`refs/notes/second-reader` as JSON: the commit, the verdict, the report's absolute path and
SHA-256, and what the verdict needs:

- `NOTHING` needs no more.
- `LESSON ONLY` needs `--recorded-in`, the absolute path of a file, and `--lesson`, the words of
  the lesson, which that file must contain. The file need not be in the commit.
- `FAILURE STANDS` needs `--owner-approved`, the owner's words approving the landing after
  being told of the failure, and `--date`.

The landing check trusts none of it. It reads the report again, requires the same hash, commit and
verdict, and requires each field above, so a note written or edited by hand gets no further.

## Landing

`node scripts/land.mjs COMMIT` makes the checks, then requires local `main` to be an ancestor
of the commit. It pushes the commit's full hash to `refs/heads/main` with
`--force-with-lease` set to the hash it fetched, so if `main` on GitHub has moved at all since the
fetch, nothing moves. The ancestry check keeps that push a fast-forward.

It then moves local `main`, only if it is still where the check found it: with `merge --ff-only` in
the checkout that holds it, or by updating the ref if none does. If GitHub moved and local `main`
could not, it says so, exits with failure, and prints the one command, with the full hash, that
finishes the job without losing local work.

`.githooks/pre-push` reads every line git gives it.

- For `refs/heads/main` it makes all four checks on the commit being pushed, whatever local `main`
  is, and refuses a deletion.
- It refuses any update of `refs/notes/second-reader`, by name or by a mirror push.
- For any other branch or a tag it makes check 2 alone, on every commit beyond `origin/main`
  (owner, 2027-01-01). One with no commit beyond `origin/main` passes once its tip's files and
  an annotated tag's own message do. Deleting one passes. On that day eight throwaway commits made with
  `git commit-tree`, which runs no hook, reached GitHub without it. They were clean.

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
- `git push --no-verify` skips the hook, and a clone without `core.hooksPath` has none.
- GitHub shows only the runs it still has. A deleted run, or one that starts after the check, is
  not seen.
- Binary files are not searched, as today.

## Tests

They use temporary repositories with real refs, an invented denylist, and saved answers in
place of GitHub's. They never use the network, the real list or the real `main`. Each refusal
is tested with its complete message, and passes once its one defect is removed.

| Fact | A counterexample the test must catch |
|---|---|
| A commit that meets all four lands by the real script through the installed hook, and both `main`s are at its exact hash | a script that refuses everything |
| Each broken condition alone is refused, and neither `main` moves. A failed fetch counts as one | the push before the checks; a cached `origin/main` trusted |
| Each case refused outright | a merge commit's own content read as clean |
| Denylisted text in a file that no new commit changes | only changed files searched |
| Denylisted text in a middle commit or its message, where the tip and the checkout are clean | only the tip, or only the checkout, searched |
| A list that is missing or has no entry; an unreadable object | nothing read counted as nothing found |
| No run on the commit that counts: none at all, one on another commit, one by hand, one from outside `ci/` | any run counted |
| A green run beside one that is red, canceled, timed out or unfinished; a second attempt | the newest run, or the newest attempt, alone read |
| A red run on the second page; a job on the second page of jobs; an answer short of `total_count`, or unreadable | the first page alone read |
| A job missing, extra, doubled or skipped | the run's own result trusted |
| A green run beside a failed one started by hand lands | every run on the commit counted |
| A report on another commit; one with two `Verdict:` or two `Commit:` lines; one that only quotes them | the words found anywhere in the text |
| A report changed or deleted after it was recorded; a note on the parent | the note's presence alone checked |
| A note edited by hand, for each field; each missing option | the report's hash alone checked |
| `NOTHING`, `LESSON ONLY` and `FAILURE STANDS` are each recorded and land, with what each needs | one that can never land |
| Local `main` diverged; GitHub's `main` moved after the fetch to a commit between the base and this one | an ordinary push, which accepts the in-between commit |
| No checkout holds local `main`; local `main` moved after the check; the local update fails after the push. Each asserts the exact hashes, and the last the printed command | success reported in the last case |
| The hook refuses a bad `main` that comes second | only the first line read |
| The pushed commit and local `main` have opposite results, tried both ways | local `main` checked |
| The hook refuses a deletion of `main`, a `main` on another remote, and the notes ref by name or by mirror | only ordinary updates read |
| The hook refuses a `ci/` branch, and a tag, with denylisted text in a middle commit or its message. It lets a clean `ci/` branch through, and the deletion of one | only `main` checked; every push refused |

The tests are `scripts/*.test.mjs`, so `npm run test` finds them. They run the real scripts and the
real hook, and replace only GitHub's answers, the remote, the list and the clock.

## After the handoff, by the coordinator

- To run `check` alone, push a throwaway commit whose `ci.yml` has only that job. The other jobs
  then run on a commit with the real `ci.yml`.
- Update AGENTS.md before the last run. The commit that lands has its own run of all seven jobs
  and its own reading.
- Land this task with its own script.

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

The source text is in `2027-01-01-ci-2-sources.md`. The owner approved every row on
2027-01-01. The six from "A red, running or canceled run" to "Nothing on tags" answer Codex's
second review of the task, `F1` to `F10`. The last two were added while the session was open.

| Approved | Now | Why |
|---|---|---|
| The denylist on the commit's files and every message | Also on what each new commit adds or changes | Text removed by a later commit is still published (Codex, F10) |
| The newest CI run is green, and no earlier one was red | Every run on the commit is read, each attempt included | A green rerun hides a red attempt (Codex, F9) |
| Any run of `ci.yml` | At least one green run was started by a push to a `ci/` branch | AGENTS.md already asks for that |
| The report states the verdict | Its last two lines give the commit and the verdict, and it is read again at the landing | A verdict quoted in the text, or a report on another commit, could pass (Codex, F11) |
| Nothing on local `main` | It must be an ancestor of the commit | Otherwise GitHub moves and local `main` cannot (Codex, F12) |
| The hook leaves other branches alone | It runs the denylist on them, and refuses to delete `main` | Eight pushes went out unchecked (owner, 2027-01-01, for the denylist) |
| A red, running or canceled run refuses | So does any ending but `success`, and any run with a second attempt | A timed-out run is no pass, and AGENTS.md forbids reruns (F5) |
| Nothing on other remotes, merges or shallow clones | All refused | Pinnule uses none of them, and each would need rules of its own (F4, F8) |
| A push without force | `--force-with-lease`, set to the hash that was fetched, so the push fails if `main` has moved at all | An ordinary push accepts a move to an in-between commit (F3) |
| The note records what the reader found, where the report is, and its hash | It records the lesson's file too, or the owner's words and date. The landing checks each again | A hand-written note could pass (F6) |
| The note is never pushed | The hook refuses to push it | Nothing enforced that (F7) |
| Nothing on tags | The denylist runs on them too | A tag publishes its commits (F8) |
| `LESSON ONLY` gives the file that now holds the lesson | It gives the file's absolute path and quotes the lesson. The file need not be in the commit | The task's revision had required a file in the commit, and did not list that here. Nobody could meet it, because the reader finds the lesson by reading the commit (F8 of the code's first review) |
| A branch or tag is refused when there is no commit message to check | One with no commit beyond `origin/main` passes | Otherwise a release tag on a landed commit would be refused |
