# Phase 2 design: adversarial review

Date: 2026-12-01. Reviews the two new procedures in
`2026-12-01-phase-2-design.md`: fork stacking, and the UD → grammar AST
mapping. Method: skill adversarial-procedure-review.

## 1. Claims ledger

| # | Claim | Backing |
|---|---|---|
| F1 | Stacked conjuncts never overlap: every pair clears by the gap in every column both occupy. | The clearance oracle on generated forks, including forks nested through objects and conjuncts with branches hanging below (planned property test). The bounded run in section 6 checks the offset arithmetic only. |
| F2 | Each conjunct sits at the least downward offset allowed by the column envelopes, the ordering floor and the 4-unit lattice. | Argument for the arithmetic (section 6; the closed form and the search share their bounds, so agreement is expected); the plan adds a test that removing any one unit of offset makes the clearance oracle fail. |
| F3 | Conjunct lines are strictly ordered top to bottom in source order. | Follows from F1 with reserved line strips (every conjunct occupies every column at its line height); bounded oracle, strip variant. |
| F4 | No line extension or arm crosses any conjunct's content. | Argument, not yet checked: right of W no conjunct content exists, and strips reserve the lines up to W. Backed in the plan by the clearance oracle on generated forks with conjuncts of very different widths. |
| F5 | Arms need only slopes (3, 4), (3, −4), horizontal and vertical. | Argument: each line is extended so its arm start lies on the 3:4 ray from the apex; checked in the plan by the oracle refusing any other slope (`strokeRectangle` returns `Nothing`). |
| F6 | No minimality is claimed beyond F2's stated constraints (envelopes, floor, arm and joiner room). | Stated scope, not a property. |
| U1 | Every written word of the sentence lands in the analysis exactly once, or the mapping refuses. | Argument, not yet checked; backed at runtime by `validate` on every result, and in the plan by a round-trip property (below). |
| U2 | The mapping never emits an analysis `validate` rejects. | Argument; property test in the plan: map every generated CoNLL-U, validate every success. |
| U3 | A shared-versus-own decision is never silent: settled by enhanced edges, else both readings as alternatives, else (past four) refused by name. | Fixtures (design, "Fixtures"); argument for the count. |
| U4 | Every refusal names its relation or shape and the word it concerns. | Fixtures, one per refused relation. |
| U5 | On the supported fragment the mapping is complete: an analysis Pinnule can draw, written as UD, maps back to itself (or to alternatives that include it). | Round-trip property in the plan, with an independent AST → CoNLL-U printer written for the test from the UD guidelines, not from the mapper. |

## 2. Restrictions table

| Restriction | Why believed harmless | Challenge example |
|---|---|---|
| Conjuncts stack in source order, top to bottom | R&K draw them so (HL Lesson 20) | None found that R&K draw otherwise |
| Every conjunct's line reserved to the common edge W | Matches R&K's forks, whose conjunct lines reach the arms | A very short conjunct beside a very long one gets a long empty line; accepted (R&K's lines are equal length too) |
| Arms only at 3:4 slopes | Lines can be extended to suit | Many conjuncts make a wide fork, since outer arms are long; Phase 4 packing may revisit |
| "Shared" means shared by every conjunct | R&K hang a shared modifier from the merged segment, which serves all conjuncts | *anxious wives, sisters and calm mothers*: "anxious" shared by the first two only. Not representable; the mapper refuses by name when enhanced edges show partial sharing |
| At most four alternatives from sharing | Two independent sharing ambiguities is already rare in the corpus | A sentence with three compound slots each ambiguous (8 readings): refused by name |
| Empty nodes refused | Understood elements are Phase 3 | Gapping, "John ate rice and Mary beans": refused, correctly out of scope |
| A written word made of several syntactic words must form one Pinnule word with one role | Possessive `'s` is the common case | "isn't" (`is` + `n't`, two roles): refused |
| Punctuation dropped only where `validate` strips it | Keeps the two word counts identical | A hyphen token between words ("well - known" tokenized apart): refused by name |

## 3. Soundness pass (try to make it accept something invalid)

- **Fork, previous-only fit.** The first draft fitted each conjunct
  against the one above. Bounded oracle: 160 of 3,375 stacks (2 columns,
  height 2, 3 conjuncts) violate clearance; Codex independently found 36
  of 216. Fixed: fit against the accumulated extent.
- **Fork, extensions after stacking.** Accumulated fit alone places a
  long lower conjunct up into the columns a short upper conjunct leaves
  empty; the upper line, extended afterwards to its arm, then crosses it.
  Found by construction in this pass. Fixed: reserved line strips to W
  before stacking.
- **Fork, equal offsets.** Without strips, a conjunct with columns
  disjoint from everything above is placed at the floor, its line level
  with the previous one (846 of 3,375 stacks). The strips remove this.
- **UD, partial sharing.** Enhanced edges to the first and third of
  three conjuncts only: neither "shared" nor "own" in the AST. The design
  now refuses it by name (restrictions table).
- **UD, a second `'s`.** "Mary's brother's car": the first draft's
  `Possessive Word` could not hold "Mary's" under "brother's". Fixed:
  `Possessive NounPhrase`.

## 4. Completeness pass (valid constructions it might reject)

- **R&K's own forks**: HL Lesson 20 sentence 1 (three subjects, one
  understood joiner, shared modifier) and Lesson 28 sentence 15 (compound
  subject, predicate and object, rejoin). Built by hand in the design's
  worked ASTs; the stacking places them (two- and three-conjunct stacks
  are inside the oracle's grammar).
- **A compound inside a compound**: `Compound` items are not themselves
  compounds, so a fork never sits directly in a fork; nesting comes only
  through objects, prepositional objects and appositives, each measured
  as a fragment. Backed by the clearance oracle on generated nested
  forks in the plan, not by the bounded run.
- **UD for a drawable sentence**: completeness is claim U5, backed by the
  round-trip property in the plan; no oracle exists yet.

## 5. Distinguishing examples

- F1 versus "clears the conjunct above": the soundness-pass stack (a
  short middle conjunct between two long ones).
- F2 versus "some clearing offset": brute force finds the least; any
  extra slack fails the oracle comparison.
- F3 versus "lines distinct": equal-offset stacks without strips.
- F4 versus "conjuncts clear before extension": short-above-long, above.
- U3 versus "first-conjunct default": "study and recite grammar" without
  enhanced edges must give two alternatives, not one.
- U1 versus "counts syntactic words": `Marie` + `'s` must count one word.

## 6. Oracle

- **Grammar** (fixed before running): C columns; each fragment gives
  every column either nothing or an interval [top, bottom] with
  0 ≤ top ≤ bottom ≤ H − 1; at least one column occupied; gap 1;
  N conjuncts in order. Semantics: every pair clears by the gap in every
  column both occupy; floor o_k ≥ o_(k−1). The oracle finds the least o_k
  by trying offsets upward, using none of the procedure's logic.
- **Runs** (script kept in the session scratchpad; to be committed as a
  test when the fork tranche is planned):

  | C | H | N | Stacks | Accumulated ≠ brute force | Previous-only violations | Equal offsets |
  |---|---|---|---|---|---|---|
  | 2 | 2 | 3 | 3,375 | 0 | 160 | 846 |
  | 3 | 2 | 3 | 250,047 | 0 | 8,640 | 41,598 |
  | 2 | 3 | 3 | 110,592 | 0 | 3,496 | 19,253 |

- **Grammar change after the runs** (labelled): each fragment also gets
  a line row L occupying every column (the reserved strip). Runs: 343,
  3,375 and 17,576 stacks for the same three bounds; accumulated equals
  brute force on all; previous-only has no violations (a full-width row
  makes the previous conjunct dominate); line order holds on every
  stack.
- The evidence is bounded: three conjuncts, three columns, height three.
  Not a proof.

## 7. Open items

- F4 and F5 are arguments until the fork tranche's property tests run.
- U1, U2 and U5 are arguments until the bridge tranche's round-trip
  property runs; the AST → CoNLL-U printer must be written from the UD
  guidelines, independently of the mapper.
- Fixtures to add: "Mary's brother's car", partial sharing by enhanced
  edges, three ambiguous compounds (refused).

## 8. Independent review

An independent reviewer reported eleven breaks; each was checked against
the code or the UD guidelines before acting, and each is closed in the
design as follows (regression fixtures and properties are plan items):

| # | Break | Closed by |
|---|---|---|
| 1 | 3:4 arms drop multiples of 4; least offsets need not | 4-unit lattice on line heights (design, Fork) |
| 2 | Predicate forks: joiners and F4 covered only the closing side | Both sides specified, edges V and W (design, Fork) |
| 3 | Coordinated appositives, coordinated modifiers, the correlative's line, predicate shared modifiers had no geometry | Each specified (design, Layout) |
| 4 | Enhanced graphs leave function words unpropagated, so "absent edge = own" misreads `det` and `case` | Fixed rules for function words; enhanced edges read only for content dependents, trusted only where propagation is present |
| 5 | `validate` strips sentence words, not tree words: `Mr.` would mismatch | The mapper strips each placed form as `validate` strips written words (checked in `Features.Validate`) |
| 6 | Dash tokens refused though `validate` splits on dashes | Dashes are separators in alignment |
| 7 | `Possessive Word` cannot hold "Mary's" under "brother's" | `Possessive NounPhrase` |
| 8 | The cap of four bites on one compound with three dependents | Only content dependents can be ambiguous; function words follow rules |
| 9 | spaCy emits ClearNLP labels; `det:poss`, names under `compound`, `obl` under adjectives, several roots, `# text` mismatch, compound sentences unhandled | UD v2 required (Stanza, UDPipe), spaCy refused with a message; each case mapped or refused by name |
| 10 | The bounded oracle shares its bounds with the procedure, so it cannot catch a geometric failure | F1, F2 relabelled; the clearance oracle on generated forks is the backing |
| 11 | Nesting "through forks" overstated | Completeness pass corrected |

No break was found in the stacking order, the line order with strips,
the joiner-label clearance on a closing fork, or the clause's horizontal
fit against a fork whose arms are in its extent.

## 9. Verdict

Approve with fixes. The fixes above are in the design; the open items in
section 7, and the regression fixtures and properties named there and in
section 8, become tasks in the fork and bridge tranches.
