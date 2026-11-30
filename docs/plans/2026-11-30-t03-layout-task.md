# T03: text measurement, layout, and the first drawn sentences

## Task

The third tranche of Phase 1 (`docs/plans/2026-11-30-phase-1-plan.md`).
T01 gave exact geometry, primitives and SVG; T02 gave the grammar, its
check, the diagram language and the notation rules. This task adds the
layout between the diagram and the drawing: a measuring capability passed
in as a function, a bottom-up measurement of each diagram fragment, and
their composition into a `Drawing` that `Format.Svg` already writes. At
the end, the three reference sentences ("Love conquers.", "Clear
thinking makes clear writing.", "The cold November rain is falling.")
are drawn as SVG for the first time.

Decoding JSON and the command line are T04; real font metrics come with
them.

### Published sources (skill compose-published-primitives)

- **Boxes and glue.** Knuth, *The TeXbook* (1984), chapters 11 and 12:
  each fragment is measured on its own as a box with a reference point,
  and boxes are joined horizontally on a shared baseline with fixed glue
  between them. T03 adapts this to diagram fragments: conservative
  rectangles and fixed gaps, no stretch or shrink. This is the whole
  layout algorithm for T03; nothing here is invented beyond choosing the
  constants of ruling 7.
- **Contours, later.** Kennedy, "Drawing Trees", *Journal of Functional
  Programming* 6(3), 1996, packs subtrees by per-depth extents. It is the
  candidate for Phase 4's tighter packing (vision, "Collision avoidance
  and packing"). Do not implement it here; name it in the layout module's
  header as the planned refinement.
- **The overlap check in tests.** Whether a segment crosses a text box is
  decided with the separating axis test for convex polygons (de Berg et
  al., *Computational Geometry*, 3rd ed., 2008; Gottschalk, Lin and
  Manocha, "OBBTree", SIGGRAPH 1996), in exact integer arithmetic as
  ruling 5 describes.

### Owner rulings for this task (do not reopen)

1. **Slant direction (3, 4).** Every modifier slant runs down and to the
   right along the direction (3, 4), about 53.13 degrees below the
   horizontal. Its length is 5 per step, so geometry stays exact: for a
   required along-the-line span of `L` units, take `k = ceil(L / 5)` and
   the slant's displacement is `(3k, 4k)`, of length `5k ≥ L`. The text
   on a slant reads along it, from its upper end.
2. **Line weight.** Reed and Kellogg's heavy and light lines (notation
   reference, open question 3, settled by the owner): `Primary` lines
   (baselines and dividers) have stroke width 150 units (1.50 SVG user
   units); `Secondary` lines (modifier slants) 75 units (0.75).
   `Connector` lines are dotted at 75 units, unused in this slice. The
   mapping from role to stroke lives in a style record passed to layout,
   not in the layout's logic, so a later notation policy can flatten the
   weights.
3. **Measuring text.** Layout takes a pure measuring capability as a
   record argument, `{ advance ∷ String → Units, ascent ∷ Units, descent
   ∷ Units }`, for one font size given in the style record (ruling 7).
   No browser and no effect in the core. Tests use a fixed metric: each
   code point advances 0.6 times the font size, and a string's advance is
   `ceil(codePoints × 6 × fontSize / 10)` units; ascent is `0.8 ×
   fontSize` and descent `0.2 × fontSize`, each rounded up to a whole
   unit. With the ruling 7 font size these are whole numbers, so every
   expected position in the hand-worked fixtures can be computed by hand.
4. **Bounds that hold.** Every fragment's box contains everything it
   draws: each stroke's full extent (T01's segment bounds) and each
   label's text box. A horizontal label's text box is its advance by
   ascent plus descent, from its baseline start. A slanted label's text
   box is that rectangle rotated by (3, 4): compute its four corners
   exactly in fifths of a unit, then round outward (floor the least
   coordinates, ceil the greatest). Then grow it by an allowance for the
   SVG writer's angle, which it prints to two decimals (53.13 for an
   exact 53.130102...): the printed angle may differ from the exact one by
   up to 0.005 degrees, which moves a point at distance `d` along the
   label by at most `d × sin(0.005°) < d × 873 / 10,000,000`. Grow the
   box by `ceil(advance × 873 / 10,000,000) + 1` units on every side.
5. **Clearance.** No stroke crosses a text box it is not attached to:
   neither a baseline, a divider, nor another slant crosses any label's
   text box (the box of ruling 4 before the angle allowance, as a
   polygon). The check (tests only) uses the separating axis test on the
   segment's stroke rectangle and the label's quadrilateral, in exact
   integer arithmetic on coordinates scaled by 5.
6. **The algorithm.** A bottom-up fold over the diagram measures each
   slot as a fragment with its own origin, `{ bounds, anchors,
   primitives }`, where anchors include the slot's left and right ends on
   the baseline and each branch's attachment point. Fragments are placed
   only by translation and joined only by horizontal composition on the
   baseline with fixed gaps (ruling 7), conservatively: a slot begins
   after the right edge of everything the previous slot draws, slants
   included. In a slot, the words sit on the baseline (text baseline a
   fixed gap above the line), and the slants hang from the slot in the
   order given, attached left to right and spaced so their text boxes do
   not overlap; the slot's stretch of baseline is long enough for its
   words and for every attachment point. The clause's baseline is one
   `Primary` segment from the first slot's left end to the last slot's
   right end. A `SubjectPredicate` divider crosses the baseline, rising
   and descending by fixed heights; a `DirectObject` divider rises from
   it and does not descend (notation reference 2.2, 2.3). If you give
   horizontal composition a `Semigroup` or `Monoid` instance, prove its
   laws with exact equality through the `Gen` law checkers; otherwise
   give it none.
7. **Constants.** One named style record holds every constant, with these
   values (units; 100 units = 1 SVG user unit): font size 1600; font
   family `"Iowan Old Style", "Palatino Linotype", Palatino, "Book
   Antiqua", Georgia, serif` (tarlatan.org's stack); text gap above a
   line 300; gap between slots 800; padding at each end of a slot's words
   400; subject–predicate divider rising 1400 and descending 1400;
   direct-object divider rising 1400; gap between successive slant
   attachments as small as ruling 6 allows but at least 800; extra
   along-the-line span on a slant beyond its word 400; SVG margin 1000.
   The owner judges them on the previews (ruling 9) and may change them
   afterwards; no other constant appears in layout.
8. **Layers.** The capability's type is in `Domain` (AGENTS.md: "the
   text-metrics capability as a type"); fragments and their composition in
   `Domain` or `Features` as fits; layout in `Features.Layout` (split into
   submodules as the 250-line limit needs). `Features` imports `Domain`
   and other `Features` modules only. The fixed test metric lives in
   `test/`.
9. **Previews for the owner.** A test writes the three reference
   sentences' SVGs, drawn with the fixed metric and ruling 7's style, to
   `.build/previews/` (gitignored), with `node-fs` from the test side
   only. They are not committed in this task: the owner approves them by
   eye, and the supervising session commits them afterwards.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| "Love conquers.": the exact `Drawing` (bounds and every primitive in order) equals one worked out by hand from rulings 1 to 7 under the fixed metric, written in the test as literals with a comment per value showing its arithmetic. | Comparing against what the layout returns today. |
| "Clear thinking makes clear writing.": the same, exact, by hand. | The same. |
| "The cold November rain is falling.": an exact check of the three subject slants, in order ("The", "cold", "November"): each slant's endpoints and label start, and of `is falling` as one label after the subject–predicate divider. | Checking only the number of slants. |
| Slant lengths: a word whose required span is a multiple of 5 gets exactly that; one unit more rounds up to the next 5; the displacement is always `(3k, 4k)`. | Spans that are all multiples of 5. |
| Rotated text box: for one slanted label, the box equals the hand-computed corners in fifths rounded outward, plus the allowance; and a property over generated advances that the rounded box contains the exact rotated corners. | A box computed from the horizontal rectangle. |
| Property, over generated valid analyses of T02's slice (its generators): the drawing's bounds contain every stroke extent and every text box. | Only the three references. |
| Property, over the same: no stroke crosses a text box it is not attached to (ruling 5), and no two text boxes overlap. | Only the three references. |
| A long modifier on one slot beside a short neighbouring slot ("The extraordinarily magnificent dog barks.", or generated words of length up to 30): the long slant's text box does not reach the next slot's divider or words. | Generators of short words only. |
| The divider sequence and geometry: the `SubjectPredicate` divider crosses the baseline (rises and descends); the `DirectObject` divider rises only; both are `Primary` (150 units). Slants are `Secondary` (75). | Checking only the number of segments. |
| The style record is used: a style with different stroke widths for `Primary` changes only the widths of baselines and dividers. | A test with the default style only. |
| The overlap checker itself: a segment through a slanted text box is reported, one passing beside it is not, one touching only at a corner is decided as stated in its docstring. | Testing the checker only on non-crossing cases. |
| Every new test is shown failing first, or on an in-place mutant made and then reverted (for example: slants spaced too closely; the angle allowance removed; a divider that does not descend). | A test only seen passing. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `purescript-gotchas`,
   `purescript-rows-and-newtypes`, `readable-functional-code`,
   `decision-core-architecture`, `compose-published-primitives` and
   `test-first` before writing code. Do not edit `AGENTS.md`,
   `CLAUDE.md`, anything under `.claude/` or `.agents/`, `scripts/`,
   `tools/`, `.githooks/`, `.github/`, `web/` or `package.json`.
2. Read `vision.md` ("Layout algebra", "Collision avoidance and packing",
   "Drawing primitives and rendering"), the notation reference sections 2
   (preamble), 2.1 to 2.3 and 2.6, and T01's and T02's modules and tests.
3. Work test-first, as the last row of the table says.
4. Add packages to `spago.yaml` only from this list, which is in the
   worktree's cache: `arrays`, `either`, `foldable-traversable`,
   `integers`, `js-bigints`, `maybe`, `nonempty`, `numbers`,
   `ordered-collections`, `prelude`, `strings`, `tuples`, `variant`, and
   for tests also `aff`, `effect`, `exceptions`, `node-buffer`,
   `node-fs`, `node-path`, `quickcheck` and `quickcheck-laws`. Record
   any newly declared package in `docs/dependency-intake.md`.
5. Run `npm run check`, `npm run test` and `npm run denylist`. All three
   must pass, and `npm run test` must leave the three previews in
   `.build/previews/`.

### Rules

- Pure and total: no `Effect`, `unsafePartial`, `unsafeCoerce`,
  `fromJust` or foreign file in `src/`.
- Newtypes with private constructors for every type with an invariant;
  no `Newtype` or `Generic` instance on them.
- No sentence-specific coordinates or special cases (AGENTS.md); the
  three references are drawn by the same rules as any other analysis.
- No lint-disable comments, no warnings, no change to a gate or its
  configuration. If a gate blocks you, stop and report the line and the
  rule.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: each file changed, each package
  added, every command run with its result (repeated runs may be grouped
  with counts; name each denied command and each failing run's cause),
  each mutant made and reverted, and anything you could not do. Each
  correction round's handoff restates that list, updated.
