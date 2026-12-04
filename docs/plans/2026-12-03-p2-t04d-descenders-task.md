# P2-T04d: descenders clear the slants under them

## Task

A tranche the owner added on 2026-12-02
(`docs/plans/2026-12-01-phase-2-plan.md`, Follow-ups), run after
P2-T04b, P2-T04e and P2-T04f. A level word's descenders pass through
its line by design (T04b ruling 1), but layout knows only the font's
overall descent. So a slant hanging from the line can cross a
descender. The clearance oracle exempts all text below the baseline
from the line's own slants (T04b ruling 3), so no test notices.

The supervising session scanned every drawing against EB Garamond's
glyph outlines on 2026-12-03. Nine collisions turned up in eight corpus
drawings: C04 "suggestion", C05 "pitch", C08 "Bridge", C12 "powers",
C14 "parentage", C15 "period" and "parts", C19 "proportion" and S02
"grows". In C04 and C08 the slant is the second one, under a 'g' in
mid-word. The gallery entries `adverb-of-preposition`,
`compound-object`, `compound-phrase-object`, `coordinated-adjectives`,
`coordinated-phrases` and `nested-phrase` show the same collisions. The
scan sampled distances, so it supplies the cases to reproduce, not the
exact list of files that change. The oracle of ruling 6 decides that
list.

A Codex review of the first draft (2026-12-03, verdict "rework") led
to this revision. The owner approved its resolutions the same day:
coordinations move rigidly, the clearance convention is
`Features.Layout.Clearance`'s, the depth filter is gone, the scope is
the whole line, and the font bounds are exact.

### Before the session (done by the supervising session)

`tools/fonts/build.py` now also writes
`assets/fonts/<id>/descenders.json`:

```json
{ "builtFrom": { "font": "<sha256>", "instance": { "wght": 400 } },
  "descenders": [ { "codePoint": 40, "depth": 214, "left": 100, "right": 264 }, … ],
  "id": "eb-garamond", "unitsPerEm": 1000 }
```

There is one record for each code point in the font's best cmap whose
glyph, at the configured instance, has ink strictly below the baseline.
The records are sorted by code point, each code point appears once,
and every value is a whole number of font units. `left` and `right` are
the least and greatest x of that ink, measured from the glyph's origin.
`left` may be negative, and `right` may exceed the advance. `depth` is
how far the ink reaches below the baseline, and is at least 1.

The values are computed in exact rational arithmetic from the quadratic
outlines, with components resolved. A bisection that only ever errs
outward brackets each crossing of the baseline, and each bound is
rounded outward (`left` down, `right` and `depth` up). A glyph that
only touches the baseline has no record, and the build refuses cubic
outlines.

The supervisor ran the build twice: `descenders.json` was identical
both times, and every existing file kept its bytes. Every bound
contains the earlier sampled measurement. Some examples, in units with
1000 to the em: p 19..333, depth 285; j -20..157, depth 287; Q
271..879, depth 248 (its advance is 763); o 157..322, depth 14. The
supervisor commits the script change and the file before the session
opens. `metrics.json` is unchanged.

### Owner rulings for this task (do not reopen)

1. **Descender boxes.** A glyph's descender box runs across from
   `left` to `right` and down from the baseline to `depth`. For a
   string at a font size, each glyph's box is measured from the
   string's start. The prefix P, the sum of the advances before the
   glyph, is summed exactly in font units, unkerned. The box then runs
   from floor((P + left) × size / unitsPerEm) to
   ceil((P + right) × size / unitsPerEm), down to
   ceil(depth × size / unitsPerEm). A code point with no record has no
   box. The text-metrics capability gives layout these boxes, and the
   core stays pure.
2. **Reading the file.** `Runtime` reads `descenders.json` beside
   `metrics.json`. `Program.Fonts` orchestrates the reads, as it does
   today, and `Format` decodes and checks the pair. The two must agree
   on the id, units per em, font hash and instance, and every code point
   must appear in the advances. A missing file, malformed JSON or a
   mismatched pair is a typed failure naming the file's path, never a
   crash and never a font without descenders. Every test that uses EB
   Garamond builds its metrics from both files through the same
   validated path. No constructor builds a real font from metrics
   alone.
3. **Clearance** (owner, 2026-12-03).
   - Every segment of every slant hanging from a line keeps its stroke
     polygon (`Features.Layout.StrokePolygon`, butt ends included) at
     least the margin from every descender box of every word on that
     line.
   - The margin is `sixteenthOfEm`, as everywhere else.
   - Distance is measured as `Features.Layout.Clearance` measures it:
     the projections are at least the margin apart along one of the
     level, upright, along-(3, 4) or across-(3, 4) axes, and equality
     is legal.
   - There is no depth filter: every box counts, however shallow.
   - The line's own stroke is exempt, as today.
4. **Scope: the whole line** (owner, 2026-12-03). The words on a line
   may lie in several slots. A slant must clear the boxes of every word
   on its line, including a box from a neighboring slot whose ink
   overhangs that slot's padding. A fork's merged stretch carries no
   words; its shared modifiers attach as today. Conjunct lines and a
   phrase's horizontal are lines like any other.
5. **Placement.**
   - Each branch's floor is the position today's rules give
     (`Features.Layout.Attachments`: the padding, role spacing,
     Kennedy's fit) after the branches before it, as they have already
     moved.
   - The branch attaches at the least whole-unit position at or above
     its floor that clears every box (ruling 3). Each box forbids an
     open interval of positions, and the branch takes the least
     position at or above the floor in none of them.
   - A coordination of modifiers is one branch and moves rigidly
     (P2-T04b ruling 4). The forbidden intervals of each of its upper
     slants are translated into the coordination's own position and
     united.
   - The stretch is the larger of the padded words and the padded last
     attachment, as today, recomputed after the moves. Its marked
     endpoint follows, along with whatever a phrase's object shift and
     its junction checks then compute from it.
   - Positions are whole units. Name the interval search in the module
     header and say it has no published source beyond interval
     arithmetic.
6. **The oracle checks the glyphs.** `Test.DrawingChecks` narrows T04b
   ruling 3. A level label's own line may still cross its descender
   zone. A slant hanging from that line is exempt only where no glyph
   descends: it must keep the margin from each box of each word on the
   line, by the oracle's own geometry (`Test.Overlap`), from
   `descenders.json` and the drawing alone, apart from layout's code.
   `Test.OwnLine` exposes the carrier and its hanging slants
   separately. Any other stroke must clear the whole text box, as
   today.
7. **Nothing else moves.** A drawing in which no slant comes within
   the margin of a descender box keeps its bytes. Words on slants keep
   crossing their own slant (T04b ruling 1).
8. **Fixtures.** The tracked historical fixtures that change
   (`test/fixtures/p2-t02-corpus/C04.svg`,
   `test/fixtures/p2-t03-corpus/C05.svg` and `C08.svg`, as the oracle
   finds) are superseded by the new drawings. `scripts/gallery-write.mjs`
   gains them in its inventory, so `npm run gallery` writes them, and
   its test covers this. Every other historical fixture keeps its
   bytes and its comparison.
9. **Gates.**
   - The fonts gate (`scripts/fonts.mjs`) checks `descenders.json`: it
     exists, parses, and is an array of records sorted by code point
     with no duplicates. Each code point is a Unicode scalar value
     present in the advances. Every value is a safe integer, `left` ≤
     `right` and `depth` ≥ 1. Its id, units per em, font hash and
     instance match `metrics.json` and `source.json`.
   - Must-fail cases: malformed JSON, a duplicate record, an
     out-of-order record, an out-of-range integer and a mismatched pair.
   - Its header states the blind spot: it cannot tell that a real
     descender is missing.
   - The examples gate (`scripts/examples.mjs`) and the CLI test helpers
     (`Test.Cli`, `Test.Fonts`) supply `descenders.json` alongside
     `metrics.json`. Their assertions do not change.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| The oracle, given a committed drawing from before this tranche (C05's `pitch`), reports a fault naming the slant and the glyph. | An oracle that still exempts the whole descender zone. |
| Under EB Garamond, every corpus row, gallery entry and preview draws with no oracle fault. | Only the scanned words checked. |
| In C08 and C04 the second slant, not only the first, clears the 'g'. | A rule that moves only a slant under a word's first glyph. |
| Each attachment equals the least clear position at or above its floor, checked against an independent bounded enumeration of whole-unit positions from the floor (for example, with forbidden intervals (-1, 2) and (4, 7) and floor 0 it is 2, not 7). | A rule that steps past every box, or stops after one. |
| A box lying wholly beyond the slant leaves it in place. | A rule that moves the slant past every descender on the line. |
| A glyph whose ink lies right of its advance (Q, or the fixed metric's equivalent) and one whose ink lies left of its origin (j, J) are each cleared by a slant that clears [0, advance] but not the real box, one test per side. | Boxes spanning only [0, advance]. |
| Ink overhanging a slot's padding is cleared by the neighboring slot's slant (fixed metric with a large overhang). | Placement that sees only its own slot's words. |
| A coordination of modifiers whose second upper slant alone meets a descender moves rigidly to the least clear position, and a nested branch after it whose extent fit binds still lands clear. | Moving only the blocked slant; taking the larger of a separately computed clear position and the fit. |
| A slant moved within the old stretch on a clause baseline and on a phrase's horizontal; one moved past it grows the stretch by exactly the padding rule. | A stretch computed before the move. |
| A non-divisible em (for example 161) and a fractional prefix with a negative `left` give the boxes ruling 1 computes. | The rounded advance API used for the prefix. |
| Equality at the margin is legal; one unit closer is a fault. | A strict inequality. |
| A shallow glyph (o, depth 14) moves a slant only where ruling 3's margin requires it; the handoff lists every drawing a shallow glyph changed. | A depth filter. |
| An unaffected drawing that has descenders and attachments (for example the README's) keeps its bytes. | A blanket shift of every slant. |
| Generated analyses, under the fixed metric with descenders and under EB Garamond, draw with no fault (in the slow tier if slow). | Only the hand-picked words checked. |
| A missing, malformed or mismatched `descenders.json` is a typed failure naming the path. | A crash, or a font treated as having no descenders. |
| The fonts gate's must-fail cases fail. | A gate seen only passing. |
| Every new test is shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes`,
   `readable-functional-code`, `compose-published-primitives` and
   `gate-integrity`. Do not edit `AGENTS.md`, `CLAUDE.md`, `.claude/`,
   `.agents/`, `tools/`, `.githooks/`, `.github/`, `web/`, `assets/` or
   `docs/plans/`.
2. Read `Domain.TextMetrics`, `Domain.Font`, `Format.Metrics`,
   `Program.Fonts`, `Program.Render`, `Features.Layout.Attachments`,
   `Slot`, `Line`, `Slant`, `StrokePolygon`, `Clearance`,
   `CoordinationDraw`, `ForkMerged`, `PhraseParts`,
   `Test.DrawingChecks`, `Test.OwnLine`, `Test.Overlap`,
   `Test.Metrics`, `Test.Corpus`, `Test.Cli`, `Test.Fonts`,
   `scripts/fonts.mjs`, `scripts/examples.mjs` and
   `scripts/gallery-write.mjs`.
3. Work test-first. No new packages.
4. After drawings change, run `npm run gallery`; never copy drawings by
   hand. Run `npm run format` before handing off.
5. Run `npm run check`, `npm run test`, `npm run test:slow`,
   `node scripts/style.mjs` and `npm run denylist`; all must pass.

### Rules

- No sentence-specific coordinates or special cases. The rule reads only
  the glyph data, the style and the geometry.
- American spelling everywhere (`scripts/spelling.mjs`, in `check`).
- No lint-disable comments, no warnings, and no change to a gate
  beyond ruling 9. If a gate blocks you, stop and report.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: files, commands with their results
  and causes, denied commands, mutants, and every drawing that changed
  with the glyph that moved it.
