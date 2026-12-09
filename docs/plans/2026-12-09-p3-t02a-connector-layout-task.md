# P3-T02a: connector layout (sheared coordinates, rays, the shelf, pending clauses)

## Task

The first half of P3-T02 (`docs/plans/2026-12-06-phase-3-plan.md`). The
owner split P3-T02 on 2026-12-09: this tranche builds and proves the
layout machinery for dotted connectors with no grammar change, and
P3-T02b uses it for relative clauses end to end. The design is
`docs/plans/2026-12-06-phase-3-design.md`, sections "Connectors in
sheared coordinates", "Ports and anchors" and "Rays, the shelf, and
where pending clauses stop", with findings F-A to F-E and R2-1 to R2-21
of its adversarial review. Read those sections first. They are the
specification, and this file does not repeat them.

No grammar, format, notation or drawing changes. Every existing drawing
stays byte-identical (`node scripts/svg-baseline.mjs`, 135 files), and
every existing test passes unchanged.

### Owner rulings for this task (do not reopen; approved 2026-12-09)

1. **Sheared coordinates.** A new `Domain.Shear` module holds
   coordinates u = x − 3y/4, y downward. Every connector is vertical in
   u. Use an exact type at a finer scale than the tenths of
   `Domain.Extent`'s `TenthPoint`. A shear of a tenth-point is exact in
   fortieths, since 3/4 of a tenth is 3/40, so the builder picks
   fortieths or another exact scale and says why in the module header.
   Drops between anchor and port are multiples of 4 units, so 3D/4 is
   whole.
2. **New members of `Fragment`** (`Domain.Fragment`):
   - `ports`: points where an outside connector must meet the fragment;
   - `rays`: reserved half-lines, downward from an anchor or upward from
     a port, in u, with no length bound;
   - `shelf`: one interval in u per pending clause, from its anchor to
     the right edge the clause will have once hung there;
   - `pending`: unplaced clause fragments, each with its anchor.

   Every existing fragment has them empty. `shiftFragment` and every
   other translation moves them with the fragment. A vertical move of Δy
   shifts the shelf and the rays by −3Δy/4 in u. These translation laws
   hold with exact equality and are tested with the `Gen` variants of
   `quickcheck-laws`, as `AGENTS.md` asks.
3. **Rays are compared, never folded into bands.**
   - Kennedy's `fit`, `fitBelow`, `merge` and every Phase 2 placement
     that is not a band fit keep a fragment's cells out of every ray of
     the other side.
   - A ray is never cut off at a depth.
   - The two rays of the one connector being placed are exempt from
     each other.
   - The task's first deliverable is the list, in the handoff and in
     `Domain.Extent`'s header, of every placement in `src/Features/Layout/`
     that positions one fragment against another without
     `fit`/`fitBelow`/`merge`. Start from the design's list (legs in
     `Leg.purs` and `Hanging.purs`, the nested-coordination bound in
     `Coordination.purs`, junction steps, `fitMoved` with bands in
     `CoordinationRow.purs`), then search `Lowering`, `Junction`,
     `ForkStack`, `Parentheses` and `TextBox`. Each placement gets its
     rule for rays and the shelf, and a test that a ray through it is
     respected.
4. **The shelf** is a member of its own, not a band. Every horizontal
   placement keeps the shelf intervals of its two sides apart by the
   gap, so a pending clause ends before the next anchor to its right.
   Moving a fragment down whole bands does not move the shelf.
5. **Placing pending clauses** (`Features.Layout.Connector`, new):
   `placePending` takes a fragment that is a stopping level (a clause,
   a raised fragment, a fork conjunct or an independent element: the
   callers come in P3-T02b and later) and places its pending clauses:
   - in order of anchor u, left to right;
   - each at its fixed u offset, so that its port lies on its anchor's
     vertical in u;
   - each at the least drop, a multiple of 4 units, at which `fitBelow`
     over sheared columns clears everything placed so far at that level;
   - with each connector added as a dotted stroke along (3, 4), from the
     anchor to the port, as a primitive and a shape the clearance oracle
     checks.

   Every pending clause it places is removed from `pending`, along with
   its shelf interval and the anchor's ray, now consumed. Anything
   pending that it was not asked to place is kept.
6. **No caller yet.** No existing construct creates pending clauses, so
   no drawing changes. Tests build fragments with anchors, ports and
   pending clauses through test helpers, from real Phase 2 fragments
   (slots, slants, phrases, forks) plus synthetic clause fragments
   (rectangles of strokes with a port at a line's right end).
7. **The oracle.** The supervising session's bounded oracles
   (`connectors.py`, `depths.py`; results in the design's "Oracle"
   section, extended as recorded below) are the reference. This task
   ports their check, not their procedure, into a property test:
   - generated arrangements are placed by `placePending`;
   - an independent check then finds no two bodies sharing area and no
     connector crossing a stroke or label;
   - include anchors at different depths, the "real-x shelf" variant as
     a must-fail mutant, and two clauses on one anchor, which must be
     refused (`TwoClausesOnOneAnchor`, a named failure, R2-9).
8. **The port rule** (R2-1, scan-checked on HL pp. 102 and 103). A
   clause's port is the right end of the line holding the connecting
   word. That line is lengthened inside the clause until the port's
   upward ray clears every stroke and label of the clause above it: the
   word's own label, and a divider standing just after it.
   `lengthenToClearRay` (in `Connector`) does this for a synthetic line
   with a label and a divider beside the port. A test shows the shortest
   such line clears, and that one unit less crosses the label or the
   divider.

### The oracle extension (done by the supervising session)

`~/Desktop/pinnule-state/oracle/ports.py` (outside the sandbox; the
design's "Oracle" section records it) packs slots whose slants lean
under later words, with rays as members, and moves each port by the
port rule beside a label and a divider. Over 200,000 random cases
(seed 20261209) the design's procedure gives 0 violations; with no
port rule, 94,724; with packing that ignores rays, 31,332. The
property test of ruling 7 must include both kinds of case: a slant
under a later anchor, and a port beside a label and a divider.

### Tests (each fact with a counterexample it must not pass)

| Fact | Counterexample |
|---|---|
| Translation moves ports, rays, shelf and pending exactly; a vertical move shifts the shelf and the rays by −3Δy/4 in u (laws, exact). | A shelf that stays put under a vertical move. |
| `fit` and `fitBelow` keep cells out of the other side's rays; the connector's own pair is exempt. | A ray folded into bands, or truncated. |
| Each listed non-band placement respects a ray passing through it, one test each. | A leg or lowering step that slides a slant into a reserved column. |
| Two pending clauses side by side with the left one wide: placed without crossing; without the shelf the same case crosses (mutant). | A shelf-less placement passing. |
| Anchors at different depths ("Men who wrote long letters sat on chairs that broke", built from fragments): no crossing with the shelf in u; the shelf in real x crosses (mutant). | A shelf compared in real x. |
| Two clauses on one anchor are refused by name. | Two connectors drawn along one column. |
| A drop that is not a multiple of 4 never occurs; each connector's ends are exact integer points on the anchor and the port. | A connector ending a fraction off its port. |
| `lengthenToClearRay`: the shortest line clears the label and the divider; one unit shorter crosses. | A port under the word's label. |
| The generated property: random arrangements placed by `placePending` pass an independent geometric check, at least 1000 cases in the slow tier, with the generator shown to emit anchors at two or more depths and three clauses. | A generator that only emits one clause. |
| Every SVG in the baseline keeps its bytes; every existing test passes unchanged; `npm run gallery` writes 0 files. | Any drawing changed. |
| Every new test is shown failing first, or on an in-place mutant made and then reverted. | A test only seen passing. |

### Steps

1. Read `AGENTS.md` and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes`,
   `readable-functional-code`, `decision-core-architecture` and
   `compose-published-primitives`. This task designs modules and an
   adapted algorithm. Load `gate-integrity` only if you write or change
   a gate. Do not edit `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.agents/`,
   `tools/`, `.githooks/`, `.github/`, `web/`, `assets/` or
   `docs/plans/`.
2. Read the design sections named above, `Domain.Extent`,
   `Domain.Fragment`, `Domain.Geometry`, and every module in
   `src/Features/Layout/` that places one fragment against another.
   Write the list of ruling 3 before changing code.
3. Work test-first. No new packages. Each new module's header names its
   source (the design's provenance table: Kennedy's fit, ports after
   Spönemann et al. and Schulze et al., the affine shear), and says that
   the shelf and the stopping rule are adapted, with the review findings
   that shaped them.
4. Run `npm run gallery` and `npm run format` before handing off. Then
   run `npm run check`, `npm run test`, `npm run test:slow`, `node
   scripts/style.mjs` and `npm run denylist`. All must pass. Report any
   command you could not run as not run, never as passed.

### Rules

- No sentence-specific coordinates or special cases.
- Domain and Features stay pure and total; a failure is a value
  (`TwoClausesOnOneAnchor` and any other) in an open row.
- American spelling everywhere.
- No lint-disable comments and no warnings; change no gate.
- The timing tests are now counts and ratios (P3-T01b). If one fails,
  that is a real slowdown: report it with the numbers; never change a
  ceiling or a factor.
- Probes and scratch files go under `.build/`.
- Do not commit; leave the work in the worktree.
- The handoff covers the whole task: the list of ruling 3, files,
  commands with their results, denied commands, mutants, and any
  existing test whose expectation changed (none should).
