# P2-T04f: format and gallery scripts

## Task

A small tranche the owner approved on 2026-12-03, before P2-T04d. The
implementer's sandbox runs only the commands tarlatan lists in
`checkCommands`, which refuse globs and shell redirection. So the
formatter could not run (rounds ended on purs-tidy and style findings),
and regenerated gallery drawings and plain fixtures had to be copied by
the supervising session every round. This tranche adds two npm scripts
that do this work themselves, so tarlatan can list them. No production
code or drawing changes.

### Owner rulings for this task (do not reopen)

1. **`npm run format`** runs `purs-tidy format-in-place` over every
   PureScript source the check formats (`src`, `test`, `negative`,
   `tools/style/src`), with the project's `.tidyrc.json`. After it,
   `purs-tidy check` (part of `npm run check`) passes.
2. **`npm run gallery`** renders every committed gallery drawing and its
   panel copy, the previews and their panels, and the plain-output
   fixtures under `test/fixtures/p2-t04c-plain/`, writing each file
   itself (no shell redirection), from the same code the gallery,
   branding and preview tests use, so a fresh `npm run gallery`
   followed by `npm run test` leaves those tests green. It writes only
   those files and reports each file it changed.
3. **Gates.** The script-shape gate (`scripts/tier-scripts.mjs`) accepts
   the two new scripts as plain chains of `node` or `npm run` steps; a
   test runs each script against a scratch copy and checks that it
   changes only the files it owns (a planted stray file elsewhere is
   untouched), with a must-fail case.
4. **AGENTS.md** (the supervising session edits it at landing) says:
   run `npm run format` before handing off; run `npm run gallery` after
   any change to drawings, never copying files by hand.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| A misformatted file in each formatted directory is fixed by `npm run format`. | A script that formats only `src`. |
| After changing a gallery analysis in a scratch copy, `npm run gallery` regenerates its drawing, panel and plain fixture, and the gallery tests pass. | A script that regenerates drawings but not panels or fixtures. |
| The scripts touch only their own files. | A script that rewrites the whole `docs/` tree. |
| Every new test shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first` and
   `gate-integrity`. Do not edit `AGENTS.md`, `CLAUDE.md`, `.claude/`,
   `.agents/`, `tools/`, `.githooks/`, `.github/`, `web/`, `assets/`,
   `docs/`, or any production module under `src/`.
2. Read `package.json`, `scripts/gallery.mjs`, `scripts/tier-scripts.mjs`,
   `scripts/branding.test.mjs` and `test/Test/Previews.purs`.
3. Work test-first. No new packages.
4. Run `npm run check`, `npm run test`, `npm run test:slow`,
   `node scripts/style.mjs` and `npm run denylist`; all must pass.

### Rules

- No change to production code or any drawing; every golden file stays
  byte-identical.
- No lint-disable comments, no warnings, no change to a gate other than
  as ruling 3 says. If a gate blocks you, stop and report.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task (files, commands with results and
  causes, denied commands, mutants).
