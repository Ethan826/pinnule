# P2-T04c: the font embedded in published drawings

## Task

A tranche added to Phase 2 by the owner on 2026-12-02
(`docs/plans/2026-12-01-phase-2-plan.md`, Follow-ups), run before
P2-T04b. Pinnule measures every word with EB Garamond's metrics, but its
SVG only names the font. A viewer without EB Garamond installed (GitHub,
most readers) substitutes a wider font, and words overrun their lines:
"intentions" in the README's drawing, and every gallery and primer
drawing. This tranche lets `pinnule render` embed the font in the SVG it
writes, and embeds it in every drawing the repository publishes.

### Before the session (supervising session, outside the sandbox)

`tools/fonts/build.py` gains one output, `assets/fonts/<id>/embed.woff`:
the pinned font's configured instance (for EB Garamond, wght 400),
subset to the code points U+0020 to U+007E, U+00A0 to U+00FF, the en and
em dashes and the curly quotes, with no layout features, no hinting and
every name kept, as WOFF (zlib), built with fontTools 4.60.2 (already
reviewed, `docs/dependency-intake.md`); 19,476 bytes, 197 code points.
`embed.json` beside it records its SHA-256, the code points it covers
and the source it was built from (`metrics.json` is unchanged: its
decoder refuses unknown fields). The supervising session ran the build
twice with identical bytes and commits the script change, `embed.woff`
and `embed.json` before the session opens (owner approval of this file,
2026-12-02, covers it).

### Owner rulings for this task (do not reopen)

1. **Embedding is an option.** `pinnule render --embed-font` writes the
   SVG with one `<style>` element holding an `@font-face` rule whose
   `src` is the font entry's `embed.woff` as a `data:font/woff;base64,`
   URL, under the family name the drawing already names. Without the
   option the output is byte for byte what it is today. `Format.Svg`
   stays pure: it receives the font's bytes, already base64-encoded, as
   a value; `Runtime` reads the file; `Program` wires the option.
2. **Coverage is checked, not assumed.** With `--embed-font`, a word
   holding a code point outside the embedded set is refused with a typed
   failure naming the word and the code point (exit 1), since the viewer
   would draw it in a fallback font the layout did not measure. Without
   the option nothing changes.
3. **What is published with the font:** every SVG committed under
   `docs/gallery/` (drawings and their panel copies) and
   `docs/previews/`, regenerated with `--embed-font` by the same tests
   that check them today, byte for byte. The README's and the primer's
   images are those files, so they need no change. Corpus drawings in
   `.build/corpus/` stay as they are.
4. **The fonts gate** (`scripts/fonts.mjs`) checks `embed.woff` against
   the SHA-256 in `embed.json` and that the recorded code points are
   exactly the set "Before the session" names, with must-fail cases for a changed file, a
   missing file and a changed set (skill `gate-integrity`).
5. **The README's usage section** mentions `--embed-font` in one
   sentence, for drawings that will be viewed where the font is not
   installed.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| With `--embed-font`, the SVG holds exactly one `@font-face` whose data decodes to `embed.woff` byte for byte, under the drawing's family name. | A test that checks only that a `<style>` element exists. |
| Without it, every drawing is byte-identical to before (gallery, previews, C01 to C19, S01 to S04 in `.build/corpus/`). | A regenerated expected file. |
| A word with a code point outside the set ("naïve" passes; "Æsop" passes; "Đorđe" and "日本" fail) is refused with the word and code point named, exit 1, only with the option. | Refusal by a generic message, or refusal without the option. |
| The committed gallery and preview SVGs are a fresh `--embed-font` render, byte for byte; the panel copies are their drawings plus the panel rectangle. | Files checked for the presence of `@font-face` only. |
| The fonts gate fails on a changed `embed.woff`, a missing one, and a recorded set that differs from the set "Before the session" names. | A gate that only checks the file exists. |
| The owner's check, outside the sandbox: the README drawing rendered in headless Chrome with EB Garamond removed from the font list still sits its words on their lines. | Judged only with EB Garamond installed. |
| Every new test shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `purescript-gotchas`,
   `purescript-rows-and-newtypes`, `readable-functional-code`,
   `decision-core-architecture`, `test-first` and `gate-integrity`
   before writing code. Do not edit `AGENTS.md`, `CLAUDE.md`, anything
   under `.claude/` or `.agents/`, `tools/`, `.githooks/`, `.github/`,
   `web/`, `assets/`, `docs/plans/`, `docs/research/`,
   `docs/corpus/phase-2.md`, or any gate in `scripts/` other than the
   fonts, gallery and preview-panel gates' files.
2. Read `Format.Svg`, `Program.Render`, `Program.Arguments`,
   `Runtime`'s file reading, `scripts/gallery.mjs`,
   `scripts/branding.test.mjs`, `test/Test/Previews.purs` and
   `scripts/fonts.mjs`.
3. Work test-first.
4. No new packages. Base64 encoding is written in `Format` from its
   definition (RFC 4648, section 4) or taken from a package already in
   the lockfile; say which.
5. Run `npm run check`, `npm run test` and `npm run denylist`. All three
   must pass.

### Rules

- Pure and total in `Domain`, `Features` and `Format`.
- No lint-disable comments, no warnings, no change to a gate other than
  as rulings 3 and 4 say. If a gate blocks you, stop and report the line
  and the rule.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: each file changed, every command
  run with its result (repeated runs grouped with counts; each failing
  run's cause; each denied command's text), each mutant made and
  reverted, and anything you could not do. Each correction round's
  handoff restates that list, updated.
