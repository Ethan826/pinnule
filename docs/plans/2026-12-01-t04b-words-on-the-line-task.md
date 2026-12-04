# T04b: words on the line

## Task

An addition to Phase 1 (`docs/plans/2026-11-30-phase-1-plan.md`, "Next:
T04b"), before T05. T04 lifts every word clear of its line: the text
gap is descent + Primary width / 2 + em / 16, so the words float. The
owner compared three placements (`docs/mocks/2026-12-01-word-placement.png`)
and chose the middle one: a word sits a hair above its line and its
descenders pass through the line, as on ruled paper. This task makes that
change, on level and slanted words alike, and keeps every other stroke
clear of every word.

### Owner rulings for this task (do not reopen)

1. **Text gap** = Primary width / 2 + em / 16, the halves and the
   sixteenth each rounded up to a whole unit as now: 175 units at 1600,
   whatever the font. The descent term goes, and `settingsAt` takes only
   the font size. Every spacing constant stays a fraction of the em
   (Bringhurstian ratios; owner, 2026-11-30 and 2026-12-01), and only the
   stroke widths are absolute. No fixed values chosen by eye.
2. **The slant's word is placed by two distances.** It still reads the
   text gap off its own slant (ruling 1), so its descenders cross that
   slant. Its distance from the line it hangs from becomes a setting of
   its own, `hangGap` = Primary width / 2 + 3/8 em (675 at 1600): the
   text box's highest corner lies at least `hangGap` below the center of
   that line. That keeps the words about where T04 put them along their
   slants (T04 used the text gap there, 652 at 1600), as in the mock.
   If the descenders of the words on that line reach lower than that
   (descent − text gap below the line's center), the slant's word slides
   further down its slant until its highest corner lies em / 16 below
   them (owner, 2026-12-01): the corner lies at least
   max(`hangGap`, descent − `textGap` + em / 16) below the center of the
   line. With EB Garamond at 1600 that is max(675, 477 − 175 + 100) =
   675, so the slide never applies to the reference style.
   `wordSteps` and the attachment spacing use `hangGap` and the text gap
   where each belongs, and their comments are rewritten to match.
3. **Clearance.** A label's own line (the line it is written on, level or
   slanted) may cross only the label's descender zone: the part of its
   text box below its text baseline. The slants that hang from the
   label's own line may also cross that zone, since they start on the
   line and run down through it beneath the word; they must not meet the
   body above the baseline (a slant's upper end reaches only 3/10 of its
   width above the line's center). Every other stroke, dividers
   included, must clear the whole box, as before. This is a narrow exception, not
   T03's removed carve-out of the whole box. No two labels' text boxes
   overlap, as before.
4. **Drawable style** (`mkStyle`, `Features.Layout.StyleChecks`). T04's
   relation (a), `textGap ≥ descent + width / 2`, is replaced by two, for
   every role: `textGap > width / 2` (a letter's body never touches its
   line) and `hangGap > width / 2` (a slant's word never touches the line
   it hangs from), each decided on doubled whole units (`2 × textGap >
   width`). Relations (b) and (c) and every other relation stay. Each is
   tested at its boundary.
5. **Dividers re-fitted.** Layout already packs a divider against the
   words beside it by their per-band extents (T03 R3). Lowering the words
   changes their extents, so the dividers move; nothing about the
   dividers' own constants changes. The mock moved only the words, which
   is why "Love" nearly touched its divider there.
6. **The fixed test metric and its hand-worked fixtures stay as they
   are**, with their own style (`textGap` 400, which satisfies ruling 4;
   `hangGap` set equal to it, 400, so no fixture coordinate moves). The
   new placement is tested with EB Garamond and with the generated
   diagrams.
7. **Previews.** Regenerate the three reference sentences with EB
   Garamond to `.build/previews/` for the owner's eye. `docs/previews/`
   and the README panel are replaced by hand after the owner approves,
   not in this task.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| `settingsAt` at 1600: `textGap` 175 = 75 + 100 and `hangGap` 675 = 75 + 600; at 1000: 75 + 63 = 138 (62.5 rounded up) and 75 + 375 = 450; the same values for two fonts with different descents. | A gap that still depends on the descent. |
| Ruling 4 at its boundaries, by relation name: with Primary width 150, `textGap` 75 refused and 76 accepted; `hangGap` 75 refused and 76 accepted; with a light width of 75, 37 refused and 38 accepted. EB Garamond's reference style is accepted. | Only the reference style; a non-strict inequality. |
| The clearance oracle (`Test.DrawingChecks`, apart from layout's code) reports: the own line through a label's body; a slant hanging from the own line that reaches the body; a divider, or a line or slant not attached to the own line, through the descender zone. It does not report: the own line through the descender zone; a slant hanging from the own line through the descender zone only. Each case is a drawing built by hand in the test. | An oracle that exempts the whole box, or finds the "own line" by asking layout. |
| For each reference sentence in EB Garamond: every level word's baseline is 175 above its line's center; every slanted word's baseline is the rounded text gap off its slant; and at least one word's descender zone ("thinking", "conquers", "falling") meets its own line, so the exception is exercised. | Words that still float; testing only the fixed metric. |
| For each reference sentence in EB Garamond: each slanted word's text box clears the line it hangs from by at least `hangGap` from that line's center. | A slant's word moved up against the line. |
| Ruling 2's slide: with EB Garamond metrics and a style whose `hangGap` is at its least (76), a slanted word's highest corner lies 477 − 175 + 100 = 402 below its line's center, worked in the test, and its text box clears the text boxes of the words on that line; with the reference style it lies at 675. | A slide that never binds in any test; a slanted word overlapping the descenders above it. |
| For "Love conquers.": the subject divider's stroke stands at least the slot gap from the text boxes of "Love" and "conquers" in every band they share, with the expected positions worked in the test. | Dividers left where T04 put them. |
| The property tests over generated analyses (bounds and clearance, words of up to 30 code points, every role assignment) pass with the new oracle, for the fixed metric and for EB Garamond. | Properties run only on the fixed metric. |
| `Program`'s expected EB Garamond output (`Test.Program.Expected`) is the new layout: `textGap` 175, `hangGap` 675, coordinates worked out or checked against the oracle, not copied from a run. | A golden file regenerated without a check. |
| Every new or changed test shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `purescript-gotchas`,
   `purescript-rows-and-newtypes`, `readable-functional-code`,
   `decision-core-architecture` and `test-first` before writing code. Do
   not edit `AGENTS.md`, `CLAUDE.md`, anything under `.claude/` or
   `.agents/`, `scripts/`, `tools/`, `.githooks/`, `.github/`, `web/`,
   `assets/`, `docs/` or `README.md`.
2. Read `docs/plans/2026-11-30-phase-1-plan.md` ("Next: T04b"), the T03
   and T04 task files, `Features.Layout.Settings`, `Style`,
   `StyleChecks`, `Slot`, `Slant` and `TextBox`, and `Test.Overlap`,
   `Test.DrawingChecks` and `Test.LayoutFixtures`.
3. Work test-first.
4. No new packages.
5. Run `npm run check`, `npm run test` and `npm run denylist`. All three
   must pass, and `npm run test` must leave the three previews in
   `.build/previews/`.

### Rules

- Pure and total in `Domain`, `Features` and `Format`: no `Effect`,
  `unsafePartial`, `unsafeCoerce`, `fromJust` or foreign file there.
- No sentence-specific coordinates or special cases in layout.
- Every comment that states the old text gap, R1's clearance of the whole
  box, or relation (a) is brought up to date; none is left describing
  T04's placement.
- No lint-disable comments, no warnings, no change to a gate or its
  configuration. If a gate blocks you, stop and report the line and the
  rule.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: each file changed, every command run
  with its result (repeated runs may be grouped with counts; name each
  denied command and each failing run's cause), each mutant made and
  reverted, and anything you could not do. Each correction round's
  handoff restates that list, updated.
