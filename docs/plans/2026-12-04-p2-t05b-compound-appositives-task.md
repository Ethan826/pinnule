# P2-T05b: compound appositives and the mixed golden case

## Task

The second half of Phase 2's appositive work. On 2026-12-04 the owner
split P2-T05 in two (`docs/plans/2026-12-01-phase-2-plan.md`, tranche
table). P2-T05 drew names, possessives and simple appositives. This
tranche draws a compound appositive: a fork inside one pair of large
parentheses (design, "Notation": "A coordinated appositive"; notation
reference 2.17). It adds corpus row C23 and the mixed-construct golden
case (plan, Review Focus 1). It also carries two of P2-T05's follow-ups.
The third, P2-T05's slowdown, goes to a later performance pass (owner,
2026-12-04).

A Codex review of the first draft (2026-12-04, verdict "rework") led to
this revision. The owner ruled the same day on what the parentheses
enclose, on S05's reading and on the slowdown.

### What the sources draw

The supervising session checked these on 2026-12-04 against the
archive.org scans (`keycontainingdia00reed`, nN = page + 9).

- **At the end of the line** (*Key* p. 56, HL 33.10, C23):
  `wicks ( brain / blood / breath )`. The object's line runs on from
  "wicks", through a large "(", to the fork's opening apex. The three
  conjunct lines open to the right, a dotted line between them carries
  the conjunctions ("x" for the understood one, "and"), and a large ")"
  stands after the conjuncts' right ends. The fork does not close.
- **Mid-line** (*Key* p. 57, HL 33.13): `nations ( Russia / Austria /
  Prussia ) | united`. The fork opens after "(" and closes at an apex.
  The line runs on from that apex, through a large ")", to the divider.
  There is no line between the two apexes. "Three" and "powerful" belong
  to "nations" and hang outside, under "nations".
- **The parentheses** are thin curved strokes spanning the fork's lines,
  with a little to spare. They are drawn, not typeset: their weight does
  not grow with their height. The line passes through them.

### Before the session (done by the supervising session)

`test/fixtures/p2-t05-svg-baseline.json`, the file
`scripts/svg-baseline.mjs` reads, now records all 129 SVGs committed at
this tranche's base (40e74df), P2-T05's drawings included.
`scripts/svg-baseline.test.mjs` pins that count at 129. The supervisor
commits both with this task file.

### Owner rulings for this task (do not reopen)

1. **A curve primitive** (owner, 2026-12-04: a quadratic curve).
   `Domain.Primitive` gains a quadratic Bezier stroke: two end points and
   one control point in whole units, and a stroke. It satisfies three
   contracts, each tested:
   - **Centerline bounds:** the exact bounding box of the curve itself,
     computed in exact rational arithmetic (the turning point on each
     axis is where the derivative is zero; it counts when it falls
     strictly between the ends).
   - **Ink box:** the centerline box grown by half the stroke width on
     every side, then rounded outward to whole units. It contains every
     point the stroke inks, butt-capped ends included. It is the
     primitive's bounds for the drawing's bounds check.
   - **Envelope:** a convex polygon containing the inked stroke: the
     convex hull of the three points, each offset by the four corners of
     a square of side the stroke width centered on it. It is in the
     tenths the other shapes use. Collinear and coincident points still
     give a valid polygon. It is the curve's occupied shape for extents
     and the oracle.
   - **Fragments and drawing:** a fragment carries the curve's
     primitive, its envelope and its ink box, and moving a fragment moves
     all three. `Format.Svg` draws it as
     `<path d="M … Q … …" fill="none" …/>` with the stroke attributes and
     number formatting of the other primitives.
2. **Clearance with curves.** Curves enter layout only through extents:
   their envelope is banded like any shape, and Kennedy's fit, used
   wherever the fork is placed, keeps everything else clear of it. Curves
   never enter the junction search, and `Features.Layout.Clearance`
   keeps its four-axis predicate for its current callers. The oracle
   (`Test.DrawingChecks`) gains its own separating-axis test for curve
   envelopes: the edge normals of both polygons (de Berg et al.,
   *Computational Geometry*, 3rd ed., §15.1; the standard separating-axis
   theorem). It needs no layout code, and the four fixed axes cannot
   decide a triangle (the review's example: a triangle (0,0), (100,0),
   (0,100) against the box (55,50) to (57,52) separates only along
   x + y).
3. **The large parentheses.** Each is one curve with a vertical chord.
   - **Height:** the chord runs from an em / 4 above the top of the
     highest conjunct's text box to an em / 4 below the lowest conjunct's
     line.
   - **Bulge:** "(" bulges left and ")" bulges right. The control point's
     y is the chord's midpoint (the sum of the ends halved, rounded
     down). Its x is the chord's x, less (for "(") or plus (for ")") a
     fifth of the chord's length, rounded half up.
   - **Stroke:** the light stroke of a modifier's slant.
   - **Placement:** "("'s chord stands the word padding before the first
     of the fork's shared attachments, or before its opening apex when
     there are none. ")"'s chord stands the word padding after the
     farthest of the conjunct lines' right ends, every attachment on them,
     and the closing apex if any.
   - **What they enclose** (owner, 2026-12-04: lines and attachments).
     Every attachment of the appositive, shared or on a conjunct, lies
     strictly between the two chords. The modifiers' slants and words may
     hang below the curves, as they hang below any line.
   - **Previews:** each constant is an em ratio or a ratio of the chord.
     The previews go to the owner before landing, and the constants may
     change on the owner's word then.
4. **The line through the fork.** The appositive is placed after its
   noun's words and branches, as P2-T05 places a simple appositive (its
   ruling 4 and session ruling R1: pushed right when the noun's branches
   need room).
   - **Mid-line** (a subject; the fork's sides are `OpeningAndClosing`):
     the carrier runs from the noun's slot through "(" and along the
     merged segment to the opening apex. No stroke runs between the two
     apexes. The carrier resumes at the closing apex and runs through ")"
     to the divider.
   - **At the end** (a direct object, an object of a preposition; the
     sides are `Opening`): the carrier, or the phrase's horizontal, runs
     through "(" to the opening apex and ends there. Nothing is drawn
     past the conjunct lines except ")".
   - **Topology:** the layout exposes to whoever draws the line the
     incoming segment, both apexes where present, the undrawn interval
     between them, the carrier's end and the fork's occupied right edge.
     That covers the clause's line rendering (`Line`) and the phrase's
     (`PhraseParts`). The fork's rise above the carrier is measured as a
     fork's is, including under a phrase object (`ObjectMeasure`). A
     module cycle between `Fork` and the slot modules is avoided by
     composing at the existing recursion boundary or by moving the shared
     measurement type below both.
   - **Shared modifiers** hang from the merged segment between "(" and
     the opening apex, as a compound object's do (P2-T04 ruling 4). The
     merged segment grows to hold them, as it does today.
   - **Conjuncts** are noun phrases with their own modifiers. The
     conjunction labels and the dotted line follow P2-T04, with "(and)"
     for an understood joiner (decision 8).
5. **What is accepted and refused.** `"appositive"` accepts either a
   noun phrase (P2-T05) or `{ "conjuncts", "joiners", "shared"? }`. The
   host is the noun phrase the appositive stands on. Entering a phrase's
   object starts a new host.

   | Host | Simple appositive | Compound appositive |
   |---|---|---|
   | A single subject, direct object or object of a preposition | accepted (P2-T05) | accepted |
   | A conjunct of a fork (subject, object or phrase object) | accepted (P2-T05) | refused at `….conjuncts[i].appositive` |
   | A conjunct of a compound appositive | refused at `….appositive.conjuncts[i].appositive` | refused there |
   | An appositive (simple) | refused (P2-T05) | refused at `….appositive.appositive` |
   | A possessive | refused (P2-T05) | refused (P2-T05) |

   - **Correlatives:** a `correlative` key on a compound appositive is
     refused at `….appositive.correlative`. No source draws one.
   - **Messages:** every refusal says "is not drawn yet". A missing
     `appositive` is no appositive, and `null` is refused as for any
     optional field today.
   - **Depth:** the depth limit counts the compound appositive's levels
     as P2-T05 counts the simple one's.
   - **Hand-built analyses:** the grammar's types, or `Features.Validate`
     as a structural check, enforce the same table, so an analysis built
     in code cannot hold a refused form either.
6. **Nothing else changes.** Every SVG in
   `test/fixtures/p2-t05-svg-baseline.json` keeps its bytes, P2-T05's
   simple-appositive drawings included.
7. **Corpus and gallery.**
   - C23 becomes `docs/corpus/phase-2/C23.json`, holding the reference
     analysis below. The corpus inventory (`trancheDrawn`) gains
     P2-T05b, and C23's hand-built reference joins `Test.Corpus` in table
     order.
   - The mixed golden case becomes supplemental row S05 (owner,
     2026-12-04). It joins `supplementalDrawn`, the row-count pin rises
     from 30 to 31, and its hand-built reference joins in table order. It
     is clearance-checked in EB Garamond and is the plan's Review Focus 1
     case. Unlike S01 to S04 it has no textbook source:
     `docs/corpus/phase-2.md` records it as constructed by the
     supervising session and approved by the owner on 2026-12-04.
   - Gallery entries `compound-appositive` (C23's sentence) and
     `mixed-phase-2` (S05), with their panels, are written by `npm run
     gallery` and linked from `docs/gallery/README.md`.
   - The skill's `format.md`, `examples.md` and decline list, and the
     grammar primer, change to match, with examples that run. The
     examples gate's required constructs gain `compound-appositive`, with
     probes: a direct one and one on a phrase's object count; a simple
     appositive, an ordinary compound and a refused host do not; the
     compiled decode check stays in the test path.
8. **P2-T05's test follow-ups** (plan, Follow-ups):
   - **Label text:** C10's and C21's tests assert the drawn label text
     ("St. Helena", "St. Paul"). In a controlled case, a recording metric
     sees exactly one advance request for the joined name string and none
     for its separate words.
   - **Baseline probes:** the baseline scratch tests build a fresh scratch
     manifest of real gallery entries under `.build/` and pass on the
     clean copy first. Separate probes then name the exact changed path
     for one changed byte, and the exact missing path for a listed file
     never written to the copy, so nothing needs deleting. The full
     129-file check stays as it is. The supervising session clears
     `.build/` scratch between steps.

### Reference analyses (JSON v2)

C23, "The lamp of a man's life has three wicks—brain, blood, and
breath.":

```json
{ "subject": { "head": { "noun": "lamp" }, "modifiers": [
    { "article": "The" },
    { "phrase": { "preposition": "of", "object": {
        "head": { "noun": "life" },
        "modifiers": [{ "possessive": { "head": { "noun": "man's" },
          "modifiers": [{ "article": "a" }] } }] } } } ] },
  "predicate": { "verb": { "words": ["has"] },
    "directObject": { "head": { "noun": "wicks" },
      "modifiers": [{ "adjective": "three" }],
      "appositive": {
        "conjuncts": [
          { "head": { "noun": "brain" } },
          { "head": { "noun": "blood" } },
          { "head": { "noun": "breath" } } ],
        "joiners": [{ "understood": "and" }, { "conjunction": "and" }] } } } }
```

S05, "The king's brave sailors and soldiers marched swiftly through the
narrow streets of Dover, the ancient port and fortress of the realm."
The owner's reading (2026-12-04): "the", "ancient" and "of the realm"
describe the port-and-fortress as one, so they are the compound
appositive's shared modifiers.

```json
{ "subject": {
    "conjuncts": [{ "head": { "noun": "sailors" } }, { "head": { "noun": "soldiers" } }],
    "joiners": [{ "conjunction": "and" }],
    "shared": [
      { "possessive": { "head": { "noun": "king's" }, "modifiers": [{ "article": "The" }] } },
      { "adjective": "brave" } ] },
  "predicate": { "verb": { "words": ["marched"], "modifiers": [
    { "adverb": "swiftly" },
    { "phrase": { "preposition": "through", "object": {
        "head": { "noun": "streets" }, "modifiers": [
          { "article": "the" }, { "adjective": "narrow" },
          { "phrase": { "preposition": "of", "object": {
              "head": { "noun": "Dover" },
              "appositive": {
                "conjuncts": [{ "head": { "noun": "port" } }, { "head": { "noun": "fortress" } }],
                "joiners": [{ "conjunction": "and" }],
                "shared": [
                  { "article": "the" }, { "adjective": "ancient" },
                  { "phrase": { "preposition": "of", "object": {
                      "head": { "noun": "realm" }, "modifiers": [{ "article": "the" }] } } } ] } } } } ] } } } ] } } }
```

Each file wraps its analysis as the other rows do. S05 covers a compound
subject with shared modifiers (a possessive with its own article, and an
adjective), an adverb, nested phrases, and a compound appositive on an
object of a preposition whose shared modifiers include a phrase.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| A curve's centerline bounds: exact outward corners for a curve whose interior extremum falls between grid samples, and for a degenerate (straight) curve; on generated curves, every sample lies inside and the bounds are met within one unit. | Bounds from the end points or the control points' box. |
| The ink box contains the stroked ink, butt caps included; the envelope contains the ink box's inked points and is convex for collinear and coincident points. | An ink box with no stroke allowance; a degenerate polygon. |
| The SVG writer gives `<path d="M … Q …" fill="none" …>` with exact numbers (a fixture string). | A curve dropped, filled, or drawn as segments. |
| The oracle's separating-axis test reports a label planted inside a curve's envelope, passes one planted just clear, and decides the review's triangle-and-box case as separate; a curve whose ink leaves a deliberately clipped drawing box is a bounds fault. | An oracle that ignores curves, or checks only the four fixed axes. |
| C23 and S05 decode to their hand-built analyses, validate, render in EB Garamond and pass the bounds and clearance oracle, curves included. | Rows checked only for decoding. |
| C23: no stroke past the opening apex but the conjunct lines and ")"; a subject with a compound appositive: no stroke between the apexes, the carrier resuming at the closing apex through ")" to the divider; on a phrase object, the phrase's horizontal ends at the opening apex. Asserted on stroke end points. | A carrier drawn through the fork. |
| Exactly two curves per compound appositive, "(" bulging left and ")" right; chord ends and control points as ruling 3 computes them, odd chord lengths included. | A mirrored or fixed-size parenthesis. |
| Every attachment of the appositive lies strictly between the chords, a shared phrase with a deep object included (its words may hang below). | An attachment outside; a curve grown to the hanging words. |
| A narrow and a wide noun branch: the appositive moves right by what the fit needs, the noun stays put (paired cases). | A fixed generous offset. |
| Each row of ruling 5's table gives its exact path and message; its positive neighbors (a simple appositive on a fork conjunct, a compound one inside a phrase inside a conjunct) are accepted. | A broad refusal that breaks a legal form. |
| Generated compound appositives (two to five conjuncts, with and without shared modifiers, on subjects, direct objects and phrase objects) under the fixed metric and EB Garamond draw with no fault. The test asserts the generator emitted every combination, and that each drawing contains the conjunct labels, joiners and two curves (slow tier if slow). | A generator that emits only two bare conjuncts; a drawing that dropped the appositive. |
| Every SVG in the baseline file keeps its bytes. | A change to an existing drawing. |
| C10 and C21 draw "St. Helena" and "St. Paul"; one advance request for the joined name, none for its words. | Split measurement passing a label check. |
| The baseline probes pass on a clean copy, then name the exact changed and missing paths, all under `.build/` and inside the sandbox. | A vacuous probe. |
| Every new test is shown failing first, or on an in-place edit of an existing declaration, restored by overwriting it. | A test only seen passing; a mutant file that needs deleting. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes`,
   `readable-functional-code`, `compose-published-primitives` and
   `gate-integrity`. Do not edit `AGENTS.md`, `CLAUDE.md`, `.claude/`,
   `.agents/`, `tools/`, `.githooks/`, `.github/`, `web/`, `assets/` or
   `docs/plans/`.
2. Read `Domain.Primitive`, `Domain.Fragment`, `Format.Svg` and its
   submodules, `Features.Layout.Clearance`, `StrokePolygon`, the `Fork*`
   modules, `Line`, `PhraseParts`, `ObjectMeasure`, `SlotAppositive`,
   `SlotGroup`, `Slot`, `Format.Analysis.Nominal`, `Coordination`,
   `Conjuncts`, `Features.Validate`, `Features.Notation`,
   `Test.DrawingChecks`, `Test.DrawingShapes`, `Test.Corpus`,
   `scripts/svg-baseline.mjs` and its test,
   `scripts/examples-constructs.mjs`, `skills/pinnule-analysis/` and
   `docs/grammar-primer.md`.
3. Work test-first. No new packages. Name each published source in its
   module header: the quadratic Bezier's derivative for the bounds, the
   separating-axis theorem for the oracle. Say that ruling 3's
   parenthesis geometry has no published source.
4. Write the gallery entries with `npm run gallery` and list them in the
   handoff, so the supervising session can send previews to the owner.
5. Run `npm run gallery` after drawings change and `npm run format`
   before handing off. Then run `npm run check`, `npm run test`,
   `npm run test:slow`, `node scripts/style.mjs` and `npm run denylist`.
   - Earlier steps in this sandbox ran all of these. `check` stopped at
     `negative.mjs` on a `.claude` path, and some timing tests failed
     under outside load.
   - Report each command that did not run, or stopped, with where and
     why. Report each timing failure as it came, never changing a budget.
   - The supervising session runs the owner's check outside the sandbox
     after every step. It is the authority for `check`, the timing
     budgets and the denylist.

### Rules

- No sentence-specific coordinates or special cases.
- American spelling everywhere (`scripts/spelling.mjs`, in `check`).
- No lint-disable comments and no warnings. Change no gate beyond
  ruling 7's examples-gate entry, ruling 8's baseline probes and ruling
  2's oracle test. If a gate blocks you, stop and report.
- Probes and scratch files go under `.build/`, never under `src/` or
  `test/`. A step cannot delete files.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: files, commands with their results
  and causes, denied commands, mutants, and every drawing added. Any
  change to an existing drawing is a failure to report.
