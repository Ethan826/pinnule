# P3-T02d: room for a clause between a fork's tines

## Task

A relative clause on a conjunct of a fork with an apex before its
conjuncts (`Domain.Diagram.Sides`: `Opening`, a compound predicate,
object or object of a preposition; or `OpeningAndClosing`, a compound
predicate whose parts share what follows) hangs inside the fork, between
its conjunct's line and the next conjunct's. Today it is placed with the
least drop that clears (`placePending`), and the next conjunct is
stacked an em / 16 below it (`Features.Layout.ForkStack`), so the clause
sits a hair from both lines. The owner found the result cramped ("the
thing squeezed in the middle seems odd", 2026-12-12) on "They rang bells
that children and parents heard and drums." (P3-T02c session ruling
R17).

Reed and Kellogg give such a clause room. Scan check (supervising
session, 2026-12-12, image viewed): in the *Key* (p. 101, sentence 14,
"The men whom men respect, the women whom women approve are the men and
women who bless their species."; Internet Archive
`keycontainingdia00reed`, image n110) the first subject's clause stands
on a full line between the two tines, which are spread well apart for
it, its words running out past the tines' left ends; the second
subject's clause hangs below the lower tine. That fork closes (a
compound subject). Pinnule already draws that case so, and this task
leaves it as it is. The supervising session found no diagram in HL or
the *Key* of a clause on a non-last conjunct of a fork with an apex
before its conjuncts (an OCR search of both books for a relative clause
on a non-final conjunct, then the candidate pages viewed). The owner
extended sentence 14's spacing to those forks (2026-12-12, 2026-12-13):
the tines spread apart until the clause has clear room above and below
it.

### What stays as it is

- Forks that only close (`Closing`, compound subjects): their clauses
  already run out past the open ends, as in sentence 14.
- A clause on the last conjunct of any fork: it hangs below the fork.
- The clause's place along its connector. The connector keeps its
  direction (3, 4) and the clause keeps its layout relative to its
  port, so in sheared coordinates (the design's "Ports and anchors")
  the clause sits at the same u under its anchor; on the page a deeper
  drop moves it 3 units right for every 4 down. P3-T02c's held line
  (`Features.Layout.HeldLine`) still keeps the clause right of the
  fork's joiner, moving the conjunct right as far as that needs; the
  room is added in depth only. What follows from a changed frame moves
  with it: the apex, the arms, the joiner and its label, later tines,
  the fork body's place on its line, and the viewBox.

### Rulings for this task (owner, 2026-12-12 and 2026-12-13)

1. **Scope.** A *between-tines clause* is a pending clause placed from a
   conjunct of a fork whose sides open (`opens sides`, that is
   `Opening` or `OpeningAndClosing`) when another conjunct of that fork
   stands below it. Only forks holding one change.
2. **Room.** One new style setting, `clauseRoom`, an em ratio, scaled
   and rounded as the other em settings are (`Features.Layout.Settings`).
   - **Above:** from the bottom edge of the conjunct's line stroke to the
     top of the clause's own shapes, at least `clauseRoom`. The clause's
     own shapes are its lines, labels as the layout measures them
     (`Domain.TextMetrics` text and descender boxes), dividers, slants
     and nested forks; not its connector, which starts on the conjunct's
     line.
   - **Below:** from the bottom of the clause's own shapes to the top of
     the next conjunct's shapes (its line stroke's top edge, or anything
     of it standing higher), at least `clauseRoom`.
   - Both stay on the lattice the existing rules require: the clause's
     drop a multiple of 4 units (`placePending`), the last line a
     multiple of 4 units below the first, inner lines in one-unit steps
     (`ForkStack`). Each is the least that meets every rule (room,
     lattice, joiner room, clearance of rays).
   - Until the owner fixes the value from the previews, use half an em.
3. **Nothing else moves.** Drawings with no between-tines clause keep
   their bytes.
4. **The held line's fallback** (P3-T02c follow-up, review 7 F1): where
   the placement under the held line fails and the anchored one
   succeeds, `HeldLine.chosen` keeps the anchored placement without
   checking that it clears the line as the fork draws it. `check`
   decodes and validates only and lays nothing out, so no refusal can
   be added there without changing what `check` does. Find an input
   that reaches that branch (anchored success, held failure), or argue
   over admitted inputs that none does, backed by targeted tests (a
   generator run that misses the branch shows nothing). If one reaches
   it, stop and report the input; the owner decides.
5. **Previews.** Render, in EB Garamond, the R17 sentence, the five
   `Test.KeptDrawings` fork rows and the new witnesses of the tests
   below, at `clauseRoom` of a quarter, a half and three quarters of an
   em, under `.build/previews/p3-t02d/<ratio>/`, through a test or
   scratch entry point that sets the ratio (the CLI takes no style
   setting and no fixed metric). The three sets must differ. The
   supervising session converts them to PNGs and sends them to the
   owner; the owner's choice becomes a session ruling and fixes the
   value.

### Reference analysis (format 2)

R17, "They rang bells that children and parents heard and drums.":

```json
{ "subject": { "head": { "pronoun": "They" } },
  "predicate": { "verb": { "words": ["rang"] },
    "directObject": { "conjuncts": [
      { "head": { "noun": "bells" }, "modifiers": [ { "relativeClause": {
          "subject": { "conjuncts": [ { "head": { "noun": "children" } },
              { "head": { "noun": "parents" } } ],
            "joiners": [{ "conjunction": "and" }] },
          "predicate": { "verb": { "words": ["heard"] },
            "directObject": { "head": { "relative": "that" } } } } } ] },
      { "head": { "noun": "drums" } } ],
      "joiners": [{ "conjunction": "and" }] } } }
```

### Before the session (supervising session)

The Codex task review (mxlzvfir-z91ufk) found no committed drawing (the
gallery, previews, plain fixtures and corpus) that holds a
between-tines clause, so no committed SVG should move. If one does, that
is a finding for the handoff, not a change to make.

### Tests (each fact with a counterexample it must not pass)

Red first means the new test fails at its intended assertion. A test
written after the code is proven on a mutant, made in place and
reverted or in a copy under `.build/`, the handoff saying which. Each
mutant named below must fail on a witness where its constraint binds.

| Fact | Counterexample |
|---|---|
| Room above and below (ruling 2), in both metrics, on the R17 sentence, `bells-first`, `men-who`, `bells-with-which`, an `OpeningAndClosing` fork with a between-tines clause, a three-tine fork with a clause on its middle conjunct, and a generated set. | Mutants, each failing alone on a witness where it binds: room above zero; room below zero; room measured to a stroke's center line; a clause label (or its descender box) left out of the clause's shapes; the connector counted as the clause's. |
| Each room is the least: the next tighter legal position (4 units for the clause's drop and the last line; 1 unit for an inner line) fails room, lattice, joiner room or ray clearance; the three-tine witness shows an inner line at a one-unit step. A mixed fork where one gap is spread and the next is set by ordinary stacking keeps the ordinary one. | Over-padding mutants, one for the clause's drop and one for the next tine. |
| `clauseRoom` scales and rounds with the em size as the other settings do, and each preview ratio reaches the renderer (three different drawings). | A hard-coded half em. |
| The clause keeps its place along its connector: its primitives relative to its port and its port's u relative to its anchor (sheared coordinates) are as in the base, on each positive witness. | A clause pushed sideways, or relaid out, by the room. |
| Controls draw byte-identically to the base: `bells-last` and `bells-subject` (already pinned), a clauseless opening fork, a clause on an opening fork's last conjunct, and a closing fork with a clause on its first conjunct. The last-conjunct control fails a mutant that applies the room there. | The room applied to a last conjunct or a closing fork. |
| Every path the SVG baseline pins (gallery drawings and panels, previews, plain fixtures, every alternative) re-rendered into `.build/` matches its pinned bytes; a mutant changing a shared constant (the room applied to every fork) fails it. | Hashing the untouched committed files. |
| Ruling 4: a witness that reaches anchored success with held failure, or the argument with its tests. | A claim of unreachability from a run that missed the branch. |
| P3-T02c's ruling 6 holds over the relative-clause generator, random and three fixed seeds: everything `check` accepts draws in both metrics with no fault, a nonempty drawing and its expected connector count, zero discards, JSON round trip through `check`; every generated input is accounted for. The census gains a between-tines clause with a compound subject inside it and one with a phrase hung below its verb, each shown to exercise the room in both metrics. | An empty drawing, a missing connector, a dropped or mislabeled form, a JSON `check` refusal, a collision. |

### Steps

1. Read `AGENTS.md` first and follow it. Load `test-first`,
   `purescript-gotchas`, `purescript-rows-and-newtypes` and
   `readable-functional-code`. Load `gate-integrity` only if you change
   a gate or its tests or judge whether a green run counts as evidence.
   Do not edit `AGENTS.md`, `CLAUDE.md`, `.claude/`, `.agents/`,
   `tools/`, `.githooks/`, `.github/`, `web/`, `assets/` or
   `docs/plans/`.
2. Before changing code, write a before manifest to
   `.build/p3-t02d/before.txt`: the hash of each drawing, in both
   metrics, for the R17 sentence, the five fork rows, the new witnesses
   and controls, and every drawable analysis checked in (each file under
   `docs/corpus/` that holds an analysis, every alternative of it, DS11
   and other refusal fixtures listed as refusals; `docs/gallery/*.json`;
   `docs/previews/*.json`), with the exact command. Write the after
   manifest to `.build/p3-t02d/after.txt` the same way at the end, and
   put the diff of the two in the handoff.
3. Read `Features.Layout.ForkStack`, `ForkHeights`, `ForkFrame`, `Fork`,
   `ClauseLevel`, `HeldLine`, `Connector`, `Features.Layout.Settings`,
   `Domain.Diagram.Sides`, `Test.KeptDrawings`, `Test.CorpusHashes` and
   `Test.Features.LayoutForkStackLeast`.
4. In `Test.KeptDrawings`: add the R17 sentence at its P3-T02c drawing
   first; then, with the room, update the pins of the R17 sentence,
   `bells-first`, `men-who` and `bells-with-which` in both metrics,
   keeping `bells-last`, `bells-subject` and D12 to D14 as they are; add
   the new controls; and reword the header: its fork-row hashes were
   taken from the tree with `HeldLine` reverted and confirmed against a
   base build in EB Garamond (P3-T02c ruling R14).
5. Work test-first: the room (ruling 2), the fallback (ruling 4), the
   generator's forms, then the previews.
6. Run `npm run format`, `npm run check`, `npm run test` and
   `npm run test:slow`; all must pass. Report the tiers' totals and
   slowest describes. The supervising session runs `npm run denylist`,
   `node scripts/svg-baseline.mjs` and the owner's check outside the
   sandbox; report them as not run.

### Rules

- No sentence-specific coordinates or special cases.
- Domain and Features stay pure and total; a failure is a value.
- Do not rewrite a committed SVG (`npm run gallery` or otherwise) and do
  not edit the baseline. If a committed drawing would move, stop and
  report it with the test that fails on it (`svg-baseline.test.mjs`,
  `gallery-write.test.mjs`, `Test.Previews`).
- American spelling everywhere.
- No lint-disable comments and no warnings. If a gate blocks you, stop
  and report.
- The timing tests are counts and ratios; never change a ceiling.
- Probes and scratch files go under `.build/`. Do not commit.
- The handoff covers the whole task: files, commands and results,
  denied commands, mutants and their witnesses, the manifests' diff and
  why each moved drawing holds a between-tines clause, ruling 4's
  witness or argument, the preview paths, and the tiers' times.

### Task review

The Codex task review (mxlzvfir-z91ufk) found F1 to F10, settled in the
text above: F1 (the R17 analysis, the inventory, the manifests, the
preview entry point), F2 (the clause's place along its connector, not
on the page; the phase plan's row corrected), F3 (`OpeningAndClosing`
included, owner 2026-12-13; the scan check recorded), F4 (no refusal in
`check`; a witness or an argument, else stop), F5 (the rooms' ends; a
witness for each mutant), F6 (least positions by lattice step; a
three-tine and a mixed witness), F7 (controls; fresh renders of the
baseline's paths), F8 (the generator's contract; the setting's scaling;
three different preview sets), F9 (the kept pins to update and to keep)
and F10 (no committed drawing should move; one that does is reported,
not regenerated).
