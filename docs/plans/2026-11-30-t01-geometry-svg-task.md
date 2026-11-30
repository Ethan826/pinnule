# T01: exact geometry, drawing primitives and SVG

## Task

The first tranche of Phase 1 (`docs/plans/2026-11-30-phase-1-plan.md`).
Pinnule has no source modules yet. This task adds the bottom of the
pipeline: the exact geometry every later layer computes in, the drawing
primitives layout will produce, and their serialization to SVG. Nothing
here knows grammar or notation. A later tranche maps line roles (primary,
secondary, connector; notation reference, "Line weight") to strokes; this
one only draws the strokes it is given.

### Owner rulings for this task (do not reopen)

1. **Units.** Geometry is exact: a length is a whole number of units,
   and one unit is one hundredth of an SVG user unit. `Domain.Geometry`
   exports a newtype for it with its constructor hidden, holding a
   `BigInt` from `JS.BigInt` (package `js-bigints`, never `bigints`,
   whose `Data.BigInt` imports an npm package; skill purescript-gotchas).
   It is built from an `Int` (`fromInt`). An `Int` is 32 bits and wraps,
   so it cannot be the representation: a bound on each value does not
   bound a sum (MileAhead's AGENTS.md, "Meters is an integer count of
   micrometers"). Units add with a lawful `Semigroup` and `Monoid`
   (addition, zero) and negate; they have no `Semiring`, since a length
   times a length is not a length. The y axis points down, as in SVG.
2. **Points and offsets.** A point is a place and an offset an amount,
   each a pair of units (x, y). Offsets form a `Monoid` (componentwise
   addition). Points have no `Semigroup`: two places do not add. Two
   functions relate them, `displace ∷ Point → Offset → Point` and
   `offsetBetween ∷ Point → Point → Offset` (from the first to the
   second), with these laws, tested exactly: `displace p (offsetBetween p
   q) == q`, `offsetBetween p p == mempty`, and `displace (displace p u) v
   == displace p (u <> v)`. They are plain functions, not a class: there
   is one instance. MileAhead's `AffineSpace` is the model.
3. **Primitives.** Two primitives:
   - a segment: two points and a stroke. A stroke is a positive width
     in units and a pattern, solid or dotted. Its smart constructor
     returns `Nothing` for a width of zero or less, and its constructor
     is hidden;
   - a label: its text, the point where its baseline starts, a font size
     in units, and a direction, a non-zero integer vector (dx, dy) of
     `Int`s along which the text reads (no arithmetic is done on it).
     Horizontal text has direction (1, 0). A zero vector is not a
     direction: its smart constructor returns `Nothing`, and its
     constructor is hidden.
4. **Bounds.** An axis-aligned box of two corners, with a `Semigroup`
   (the smallest box holding both) that satisfies associativity,
   commutativity and idempotence with exact equality. No `Monoid`: there
   is no empty box. A segment's box covers its stroke, not only its
   ends: the box of the two endpoints grown on every side by half the
   stroke width, rounded up to a whole unit. That holds every point of a
   butt-capped stroke at any angle, since each corner of the stroke is
   half a width from an endpoint. A label's box needs text metrics,
   which arrive in T03, so a drawing carries its bounds as a value the
   caller supplies: `Drawing = { bounds, primitives }`. Whether the
   primitives lie inside those bounds is the caller's contract;
   `Format.Svg` does not check it.
5. **SVG.** `Format.Svg` turns a drawing and a style record
   `{ fontFamily ∷ String, margin ∷ Units }` into one SVG document
   string, or a failure as a value, `Either (Variant r) String` with open
   rows (AGENTS.md). It fails, naming the case, in exactly two ways:
   - `emptyViewport`: the bounds grown by the margin have a width or a
     height of zero or less (an SVG viewBox needs both positive). A
     negative margin can cause this;
   - `invalidCharacter`: a label's text or the font family holds a
     character that XML 1.0 forbids, that is, any code point outside
     `#x9 | #xA | #xD | [#x20-#xD7FF] | [#xE000-#xFFFD] |
     [#x10000-#x10FFFF]` (XML 1.0, "Characters"). This includes NUL,
     U+FFFE and a lone surrogate. Escaping cannot repair these, so they
     are refused, not dropped or replaced.

   The output is deterministic: a fixed attribute order, no style sheet,
   no `id`, and the viewBox is the bounds grown by the margin on every
   side. Coordinates print exactly from units, with two decimals:
   `Units 1234` is `12.34`, `Units (-5)` is `-0.05`, `Units 0` is `0.00`.
   A dotted stroke prints a `stroke-dasharray` whose dash and gap are
   each the stroke's width. A label prints as `<text>` with
   `transform="rotate(<degrees> <x> <y>)"` only when its direction is not
   (1, 0); the degrees come from `atan2 dy dx`, printed with two decimals.
   That angle is the one inexact step, and it lives in Format. Label
   text and the font family are both escaped (`&`, `<`, `>`, `"`); every
   attribute value is written in double quotes.
6. **Layers.** Units, points, offsets and boxes are in `Domain.Geometry`;
   primitives and drawings in `Domain.Primitive`; serialization in
   `Format.Svg`. Format imports only Domain (AGENTS.md, layer table).
7. **Compile-fail cases.** The guarantees that live in types are tested
   by cases in `negative/`, run by `scripts/negative.mjs` (read its
   header for how to write one): the units constructor is hidden; the
   direction constructor is hidden; the stroke constructor is hidden;
   units have no `Semiring`; points have
   no `Semigroup`; boxes have no `Monoid`. One module per guarantee.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| The units `Semigroup` and `Monoid` and the offset `Monoid` hold their laws, through `checkSemigroupGen` and `checkMonoidGen` with generators that reach values past 2^53. | Generators of small values only, which an `Int` or `Number` representation also passes. |
| The three point and offset laws of ruling 2 hold for generated points and offsets, with exact equality. | One hand-picked example per law. |
| The box `Semigroup` is associative, commutative and idempotent, tested with the `Gen` variants of `quickcheck-laws` or plain `quickcheck` properties over generated boxes, with exact equality. | A check of one hand-picked triple. |
| A segment's box holds both ends grown by half the stroke width rounded up, whatever their order (a segment drawn right to left, one drawn bottom to top, and a width of 151, which grows by 76). | Only left-to-right, top-to-bottom segments; only even widths. |
| A lone horizontal segment's box has positive height (its stroke). | Endpoint-only bounds, which give zero height. |
| `mkStroke` refuses widths 0 and -1 and accepts 1. | Only a typical width. |
| Bounds of zero height with margin 0 fail with `emptyViewport`; the same with margin 1 serialize; a margin that shrinks the box to nothing fails. | Only a non-degenerate box. |
| Label text containing NUL, U+FFFE or a lone surrogate (`\xD800`) fails with `invalidCharacter`, and so does a font family containing NUL; tab, newline and U+10000 are accepted. | Only NUL; only label text. |
| A font family `A & "B"` prints as `font-family="A &amp; &quot;B&quot;"`. | Escaping label text only. |
| `mkDirection 0 0` is `Nothing`; any other pair is `Just`. | Testing only (1, 0). |
| Unit printing: `0.00`, `0.05`, `-0.05`, `1.00`, `12.34`, `-12.34`, `100.00`, and 2^53 + 1 units (9007199254740993) as `90071992547409.93`. | Positive whole numbers only, which `show (n / 100)` passes; small values only, which a conversion through `Number` passes. |
| Each of the six compile-fail cases fails with its expected error, and compiles when its guarantee is removed (shown in the handoff for each, on a scratch copy, then reverted). | A case that fails for another reason, such as importing the constructor with a selective import list. |
| A drawing with one solid segment serializes to an exact expected string (full document, compared with `shouldEqual`). | `shouldContain "<line"`. |
| A dotted stroke of width 150 prints `stroke-dasharray="1.50 1.50"`; a solid one prints no dasharray. | Only the dotted case. |
| A horizontal label prints no `transform`; direction (0, 1) prints `rotate(90.00 …)`; direction (1, 1) prints `rotate(45.00 …)`; direction (-1, 0) prints `rotate(180.00 …)`. | Only the horizontal case. |
| Text `a < b & "c"` prints `a &lt; b &amp; &quot;c&quot;`. | Plain text only. |
| The viewBox is the bounds grown by the margin: bounds (0, 0)–(1000, 500) with margin 100 give `viewBox="-1.00 -1.00 12.00 7.00"`. | A zero margin only. |
| Serializing the same drawing twice gives the same string. | None needed beyond the exact-string tests. |

### Steps

1. Read `AGENTS.md` first and follow it. The skills it names are
   vendored in `.claude/skills/`; load `purescript-gotchas`,
   `purescript-rows-and-newtypes`, `readable-functional-code` and
   `test-first` before writing code. Do not edit `AGENTS.md`,
   `CLAUDE.md`, anything under `.claude/` or `.agents/`, `scripts/`,
   `tools/`, `.githooks/` or `package.json`.
2. Read `vision.md` ("Architecture", "Geometry"), the notation reference
   sections 2 (preamble), 2.1 to 2.3 and 2.6, and `test/Main.purs`.
3. Work test-first. Add specs under `test/` (modules prefixed `Test.`)
   and wire them into `Test.Main`. Add the compile-fail cases under
   `negative/`; once `src/` has a module, `npm run check` fails until
   they exist.
4. Add packages to `spago.yaml` only from this list, which is in the
   worktree's cache: `arrays`, `foldable-traversable`, `integers`,
   `js-bigints`, `maybe`, `numbers`, `prelude`, `strings`, `tuples`,
   `variant`, `quickcheck`, `quickcheck-laws` (test only). Do not add any other package; the
   sandbox cannot download one. The build is pedantic: declare only what
   you import. Let spago update `spago.lock`.
5. Run `npm run check`, `npm run test` and `npm run denylist`. All three
   must pass.

### Rules

- Pure and total: no `Effect`, `unsafePartial`, `unsafeCoerce`,
  `fromJust` or foreign file in `src/`.
- Newtypes with private constructors for every type with an invariant
  (units, direction); no `Newtype` or `Generic` instance on them.
- No lint-disable comments, no warnings, no change to a gate or its
  configuration. If a gate blocks you, stop and report the line and the
  rule.
- Named numbers: no bare numeric literal other than 0 and 1 in `src/`
  outside a named top-level value.
- Do not commit; leave the work in the worktree.
- The handoff lists each file changed, each package added, every
  command run with its result, and anything you could not do.
