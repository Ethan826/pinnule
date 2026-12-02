# Phase 2 design: recursive composition

Status: approved by the owner, 2026-12-01.

## Intent

Phase 1 draws a subject, a verb, an optional direct object and one-word
modifiers. Phase 2 (`vision.md`, "Phase 2: Recursive composition") draws
structures that nest: modifiers of modifiers, prepositional phrases,
compound parts and appositives. Its point is to show that layout stays
compositional at any depth, as `vision.md` requires: "any valid subtree
should be independently measurable and composable into a larger diagram
without knowledge of its eventual absolute position."

Phase 2 also adds a second way to produce analyses, without a language
model: Pinnule reads a dependency parse in CoNLL-U and maps it onto its
grammar AST (owner, 2026-12-01). The owner wants this partly because it
tests the architecture: the parser stays outside, a `Format` decoder reads
its output, and the pure core does the mapping.

## Decisions the owner made (2026-12-01)

1. **Finish line.** Phase 2 is done when it draws a fixed set of exercise
   sentences from Reed and Kellogg's *Higher Lessons in English* (1896,
   public domain), Lessons 14 to 33, that use only Phase 2's constructs.
   That set is the acceptance corpus (the "Reed–Kellogg exercises as the
   skill's corpus" item in the Phase 1 plan's "Later" section).
2. **Approach A** for the grammar AST: grammatical functions as named
   slots, categories as the values in them, recursive phrases, and one
   generic compound for coordination. Chosen over a dependency-shaped AST
   (B) and adopting lex00/sentences' IR (C); see Approaches.
3. **Parsers are never required.** The base install reads CoNLL-U from a
   file or standard input, so a person or an agent can pipe a parser's
   output in. If there is a sensible way, a separately installed parser
   package works like a Cargo feature: `pinnule` uses it when present and
   names the install command when absent. If not, piping is the whole
   story.
4. **No mechanized proof in Phase 2.** Two candidates are recorded under
   "Later" (below).
5. **The corpus is a sample.** About 25 to 40 sentences across Phase 2,
   chosen per tranche to cover each construct and its hard cases, each
   with its scan citation. The owner approves each tranche's list in its
   task file.
6. **Correctness is checked three ways.** (a) Before each tranche's task
   file, the supervising session compares every reference analysis with
   Reed and Kellogg's printed diagram on the scan (outside the sandbox,
   which has network). (b) At landing, the owner looks at the corpus
   drawings, as with previews. (c) Phase 2's finish line includes running
   the analysis skill on the corpus and comparing its analyses with the
   references (see "Testing the skill").
7. **Shared or own parts in UD.** The mapping uses enhanced dependencies
   (the CoNLL-U `DEPS` column) when present to tell a shared modifier or
   object from one that belongs to the first conjunct. Without them it
   emits both readings as alternatives, and refuses with a named reason
   past four alternatives. It never picks one silently.
8. **Unwritten conjunctions** follow decision 0002: the analysis records
   the understood conjunction itself ("and" between "wives" and
   "sisters"), and the default notation draws it in parentheses,
   "(and)". An R&K policy drawing "x" may come later; corpus drawings use
   the default notation.

## Goals

- **Constructs** (notation reference section; default notation as in
  `docs/decisions/0002-notation-defaults.md`):
  - modifiers of modifiers, "very quietly" (2.7): a parallel slant joined
    to its principal's slant by a short horizontal leg;
  - prepositional phrases (2.8): the preposition on a slant, its object
    on a horizontal leaving the slant's foot, the object's own modifiers
    and phrases hanging below; phrases nest ("of vibration" under
    "rapidity"); an adverb may modify a whole phrase or the preposition;
  - compounds (2.13) of subjects, predicates (with and without a shared
    object), direct objects, objects of a preposition, and modifiers:
    forks with a dotted line carrying the conjunction, a merged segment
    for shared modifiers, and a marker where no conjunction is written;
  - correlative conjunctions, "both ... and" (2.14);
  - appositives (2.17): the appositive after its noun on the same line,
    in parentheses, its modifiers hanging below it; compound appositives
    inside one pair of parentheses;
  - possessive modifiers ("Elizabeth's", "my") on a slant like any other
    modifier, a new modifier category;
  - multiword names as one label ("James I", "Mount Blanc") (2.21).
- **JSON v2.** A new analysis format for approach A, replacing v1. It
  also fixes the format difficulties T05 recorded (Phase 1 plan,
  "Follow-ups for T05"): a category is only accepted where the grammar
  allows it (no adverb under a noun), and the verb becomes a phrase like
  the others rather than a bare array.
- **CoNLL-U input.** `Format` decodes CoNLL-U (the Universal Dependencies
  format); `Features` maps a UD tree onto the grammar AST or refuses it,
  naming each relation or shape it cannot map.
- **The skill, primer, gallery and examples gate** grow with each
  construct; the skill's decline list shrinks accordingly.
- **The acceptance corpus**: each chosen exercise sentence with a
  reference analysis in JSON v2, its source (lesson, sentence, scan page),
  and its drawing; a test that every one decodes, validates, renders and
  passes the clearance oracle.

## Non-goals

- Clauses and verbals (subordinate and relative clauses, infinitives,
  participles, gerunds, pedestals), complements, indirect objects,
  understood elements, interjections and nominatives of address. They are
  Phase 3. Compound sentences (two clauses joined) need clause baselines
  stacked and joined, so they go with Phase 3 too.
- Compact packing and typographic polish beyond what nesting needs:
  Phase 4.
- Analyzing the inside of proper names; a name stays one label (2.21).
- Any parser shipped in or required by the base install.

## Anti-goals

- A drawing that is wrong but looks plausible: a modifier attached to the
  wrong word, a word dropped or duplicated, a fork whose conjuncts
  overlap.
- A parser mapping that guesses. Where the UD tree does not determine
  the grammar AST, the mapping refuses with a named reason, or produces
  alternatives where the ambiguity is real; it never drops a token.
- Layout that knows about specific sentences, or that places a subtree
  by looking at where it will end up.

## Constraints

- The architecture in `AGENTS.md`: pure, total core (`Domain`,
  `Features`); `Format` for decoding and serializing; `Runtime` for
  effects; `Program` wires; `Facade` is the CLI. The parser bridge must
  fit this without exceptions.
- Exact integer geometry, the clearance oracle and the per-band extents
  of Phase 1 stay. Every new construct's drawings pass the oracle.
- Spacing in Bringhurstian ratios of the em; only stroke widths absolute
  (owner design preferences).
- No new package without a dependency-intake record; no npm package in
  the base install that downloads a model.
- The editing sandbox has no network.

## Prior art

Pinnule stands on a long literature, and Phase 2 borrows from it
directly.

- **The notation.** Alonzo Reed and Brainerd Kellogg, *Higher Lessons in
  English* (1877; revised 1896) and its *Key* (1889), the source of the
  notation and of the acceptance corpus. Before them, Stephen W. Clark's
  *A Practical Grammar* (1847) diagrammed sentences as linked balloons.
  Later teaching sources: Eugene Moutoux's diagramming pages and Kitty
  Burns Florey's *Sister Bernadette's Barking Dog* (2006). All are
  surveyed in `docs/research/2026-11-30-notation-reference.md`.
- **Grammar as structure.** Lucien Tesnière, *Éléments de syntaxe
  structurale* (1959), formalized dependency, the idea Reed–Kellogg
  diagrams already draw: heads on lines, dependents hanging from them.
  Huddleston and Pullum, *The Cambridge Grammar of the English Language*
  (2002), keep category and function apart, as approach A does. Aarne
  Ranta, *Grammatical Framework: Programming with Multilingual Grammars*
  (2011), gives a typed functional grammar of English whose coordination
  pattern we adapt. Universal Dependencies (de Marneffe, Manning, Nivre
  and Zeman, "Universal Dependencies", *Computational Linguistics*
  47(2), 2021) is the annotation scheme the parser bridge reads.
- **Drawing trees.** Reingold and Tilford, "Tidier Drawings of Trees"
  (*IEEE Transactions on Software Engineering*, 1981), and Andrew
  Kennedy, "Drawing Trees" (*Journal of Functional Programming* 6(3),
  1996), whose extents, `fit` and `merge` Pinnule's layout uses; Knuth's
  boxes and glue (*The TeXbook*, 1984) for text on lines.
- **Software.** lex00/sentences (github.com/lex00/sentences, MIT, 2026)
  is the closest existing tool: in the browser it runs a neural
  constituency parser (benepar), lowers the parse to a recursive IR, and
  lays out a Reed–Kellogg diagram, with a collision check gating its
  tests. Its README notes that the one earlier tool that diagrammed
  arbitrary text automatically ran on Silverlight and no longer works.
  We found no published paper mapping a dependency parse onto
  Reed–Kellogg notation.

**Why not lex00/sentences** (to write up properly later, for the README;
see "Later"). In short: its IR has no category/function split, so
adjectives and adverbs are one "word" kind and a category in the wrong
place is representable; its layout reserves rectangles left to right
with no general packing; it makes a 72 MB parser model part of the
product, where Pinnule keeps any parser optional; and it is TypeScript
outside Pinnule's pure, total core. We take its IR's shape as a
cross-check and none of its code.

## Approaches (owner chose A)

- **A. Function slots, recursive phrases, one generic compound.** Draws
  on Huddleston and Pullum's *Cambridge Grammar of the English Language*
  (2002), which keeps category (noun phrase, clause) and function
  (subject, object, modifier) apart, and on Grammatical Framework's
  resource grammar library, whose coordination is one pattern for every
  category: a conjunction applied to a list of two or more conjuncts
  (`ConjNP : Conj -> [NP] -> NP`). Types rule out a category in the wrong
  place. The parser mapping has real work to do (re-heading copulas and
  coordination), which is the architecture test the owner wants.
- **B. A dependency-shaped AST**, every node a head with UD-labelled
  dependents. The parser mapping is nearly trivial, but "an adverb cannot
  modify a noun" moves from the types to runtime checks, and Reed and
  Kellogg's units (a prepositional phrase as one piece, conjuncts as
  equals, the copula as the verb) must be recovered from labels.
- **C. lex00/sentences' IR** (MIT, 2026; a recursive TypeScript union:
  `Clause`, `Nominal {head, modifiers, appositive}`, modifiers of kind
  `word`, `prep`, `clause`, `participle`, and `Compound<T> {items,
  conjunction}`). Proven on about ninety sentences, but it has no
  category/function split ("word" covers adjectives and adverbs alike),
  and it would tie our format to another project's. Its ideas inform A;
  none of its code is used.

## The grammar AST (approach A)

A sketch for the builder, not final names. It gives every distinction the
renderer draws a field of its own, so neither the mapper nor the layout
has to infer it.

```text
Sentence       = SimpleSentence Clause
Clause         = { subject : Nominal, predicate : Predicate }

Coordinated a  = { first : a,
                   rest : NonEmpty { joiner : Joiner, item : a },
                   correlative : Maybe Word }      -- "both" of "both ... and"
Compound a     = Single a | Coordinated (Coordinated a)
Joiner         = Conjunction Word | Understood Word -- drawn "(and)", decision 8

Nominal        = { conjuncts : Compound NounPhrase,
                   shared : [NounModifier] }      -- hang from the merged segment
NounPhrase     = { head : Head, modifiers : [NounModifier],
                   appositive : Maybe Nominal }
Head           = Noun Word | Pronoun Word | Name (NonEmpty Word)
NounModifier   = Article Word | Adjective AdjectivePhrase
               | AttributiveNoun Word | Possessive NounPhrase  -- "my brother's"
               | Prepositional PrepPhrase
               | Coordinate (Coordinated NounModifier)

Predicate      = { parts : Compound PredicatePart,
                   sharedObject : Maybe Nominal,   -- rejoin before the divider
                   shared : [VerbModifier] }
PredicatePart  = { verb : Verb, directObject : Maybe Nominal }
Verb           = { words : NonEmpty Word, modifiers : [VerbModifier] }
VerbModifier   = Adverb AdverbPhrase | Prepositional PrepPhrase
               | Coordinate (Coordinated VerbModifier)

AdjectivePhrase = { word : Word, modifiers : [AdverbPhrase] }
AdverbPhrase    = { word : Word, modifiers : [AdverbPhrase] }
PrepPhrase      = { preposition : { word : Word,
                                    modifiers : [AdverbPhrase] }, -- "just" below
                    object : Nominal,
                    phraseModifiers : [AdverbPhrase] }           -- "only" in ...
```

Invariants, each structural or checked by a smart constructor:

- **One joiner per gap, two or more conjuncts**: structural. `rest` is a
  non-empty list of joiner-and-item pairs after `first`, so a compound
  cannot have fewer than two items or a joiner count other than the gaps.
- **A shared object only on a coordinated predicate whose parts have no
  object of their own**: checked when the predicate is built; the
  failure names its JSON path.
- **Shared modifiers only on a coordinated nominal or predicate**:
  checked the same way. On a single conjunct they would be the same as
  its own modifiers, so the format refuses the ambiguity.

One worked AST per distinction (abridged JSON-like notation; words as in
the sentence):

- *James and John study and recite grammar and arithmetic.* (HL Lesson
  28, sentence 15): a shared object, drawn as a rejoin.
  `predicate = { parts: Coordinated { first: {verb: study, directObject:
  none}, rest: [{joiner: and, item: {verb: recite, directObject: none}}] },
  sharedObject: Coordinated { first: grammar, rest: [{and, arithmetic}] } }`.
  Contrast *James studies grammar and recites poems*: each part carries
  its own `directObject`, `sharedObject` is none, and the arms do not
  rejoin.
- *Anxious wives, sisters, and mothers wait.* (after HL Lesson 20,
  sentence 1, without its interjection): a shared modifier.
  `subject = { conjuncts: Coordinated { first: wives, rest: [{Understood and,
  sisters}, {and, mothers}] }, shared: [Adjective anxious] }`. Contrast
  *anxious wives and calm mothers*: each conjunct carries its own
  adjective and `shared` is empty.
- *Both friend and foe applauded.* (HL Lesson 20, sentence 16): a
  correlative. `subject.conjuncts = Coordinated { first: friend, rest:
  [{and, foe}], correlative: both }`.
- *only in the atmosphere of freedom* (HL Lesson 17): `only` modifies the
  whole phrase, `PrepPhrase { preposition: {word: in, modifiers: []},
  object: atmosphere ..., phraseModifiers: [only] }`, drawn hanging from
  the phrase's horizontal.
- *just below the Falls* (HL Lesson 17): `just` modifies the preposition
  alone, `PrepPhrase { preposition: {word: below, modifiers: [just]},
  object: Falls, phraseModifiers: [] }`, drawn hanging from the
  preposition's slant.

Other points:

- **Categories by position.** A noun's modifiers and a verb's modifiers
  are different types, so an adverb under a noun cannot be written.
- **Words** are written exactly as they appear, once per occurrence;
  `validate` keeps its multiset check over written words. An understood
  joiner's word is not in the sentence and is not counted.

## JSON v2

The JSON mirrors the AST as v1 mirrored T02's (T04 ruling 1): field
names are the code's, unknown fields are refused, every failure names its
JSON path. v1 is retired, not kept alongside: the examples, primer,
gallery, fixtures and the root `README.md` (whose usage example is v1
today) are rewritten to v2. The examples gate's scan grows to include
`README.md`, so that example is checked from now on and none can be
missed. A top-level `"format": 2` field makes the version
explicit so a v1 file fails with a message that says so.

## Layout

New fragments and operations, each measured on its own and composed by
the existing extents:

- **Nested slant** (2.7): a modifier's own modifiers hang from its slant
  through a short horizontal leg, as parallel slants. A slant fragment
  gains attachment anchors along its length.
- **Prepositional branch** (2.8): a slant carrying the preposition, then
  a horizontal carrying the object's slot (the same slot fragment the
  baseline uses, so the object's modifiers and nested phrases come for
  free). Sibling branches under one line are packed left to right with
  Kennedy's fit, as slants are today.
- **Fork** (2.13): conjunct lines stacked vertically, in source order
  from top to bottom, and joined to a shared segment by arms; a dotted
  vertical joiner carrying the conjunction between neighbouring conjunct
  lines.
  - *Stacking* is Kennedy's fit on the transposed axis, against the
    accumulated extent: each conjunct's extent is measured in vertical
    columns of the band height, and conjunct k is placed at the least
    downward offset that clears the merge of conjuncts 1 to k − 1 by the
    gap in every column, no higher than conjunct k − 1 (the ordering
    floor). Fitting against only the conjunct above is wrong: an earlier
    conjunct can occupy columns the one between leaves open (a bounded
    check of 216 three-fragment stacks in two columns found 36 clearance
    violations with previous-only placement and none with accumulated
    placement; Codex review, 2026-12-01).
  - *Reserved line strips.* Before stacking, every conjunct's line is
    extended to the fork's common edge W (the farthest edge of any
    conjunct's extent, known before stacking because stacking does not
    move anything sideways), and that strip is part of the conjunct's
    extent. Without it, a short upper conjunct's line, extended later to
    meet its arm, can cross a longer lower conjunct that the fit tucked up
    into the columns the short one left open. With it, every conjunct
    occupies every column at its line height, so lines are strictly
    ordered and no extension crosses another conjunct.
  - *Both sides.* A fork has an opening side and a closing side, and
    each is specified the same way: a closing side (a compound subject,
    a predicate that rejoins before a shared object) reserves lines to a
    common right edge W; an opening side (every compound predicate,
    which leaves the short merged segment after the divider) reserves
    lines from a common left edge V. Joiners stand just inside the apex
    side's edge, and a fork with both sides has an apex on each.
  - *Amended 2026-12-02 (owner, from the scans):* only the first and
    last conjuncts have arms; an inner conjunct's line ends at the dotted
    joiner, as in every printed fork (HL 20.1, *Key* 28.12), so only the
    outer lines are held to the 4-unit lattice. The apex is level with
    the middle of the stack. A fork with both sides has one joiner, on
    its opening side (HL 28.15). See P2-T04's task file.
  - *Arms* run along the slant directions the oracle already handles,
    (3, 4) and (3, −4), with horizontal and vertical segments. Beyond W
    nothing of any conjunct exists, so there each line is extended to
    where its arm must start for the arms to meet at one apex, and no arm
    needs another slope. A 3:4 stroke between whole-unit points drops a
    multiple of 4, so each conjunct line's height relative to the apex
    is rounded down to a multiple of 4 units (a lattice constraint on the
    offsets, applied in the fit). The dotted joiners stand just beyond W, before
    the first arm starts, with room for their labels; the apex is placed
    far enough out to leave it. A correlative ("both") stands on a short
    dotted line between the joiner and the apex (2.14), and the apex
    leaves room for it too. The arms and the
    dotted joiners are part of the fork's own extent, and the clearance
    oracle checks them like any stroke; a joiner's conjunction label is
    checked like any label.
  - *Claim*: conjuncts never overlap, and each sits at the least offset
    allowed by the column envelopes, the ordering floor, the 4-unit
    lattice and the arm, joiner and correlative constraints. No minimality is claimed beyond those stated
    constraints.
  Forks open rightward for predicates and close rightward for subjects; a
  predicate fork rejoins before a shared object.
- **Shared parts of a predicate fork.** Shared modifiers hang from the
  short merged segment between the divider and the fork's opening apex
  (GL Lesson 35); a shared object stands after the closing apex.
- **Coordinated modifiers** (2.13, "the mental, moral, and muscular
  powers") are not a vertical fork: their slants stand side by side under
  the word they modify, packed by the existing horizontal fit, with a
  dotted line between neighbouring slants carrying the conjunction.
- **A coordinated appositive** is a fork with both sides inside one pair
  of large parentheses after its noun; the line continues after the
  closing apex.
- **Appositive**: the appositive's slot placed after its noun's words on
  the same line, inside parentheses that are part of its label; its
  modifiers hang below as usual.

The clause still joins slots on one baseline by Kennedy's fit and merge.
Every new spacing constant is a fraction of the em.

## The parser bridge

- **The CoNLL-U subset.** `Format.Conllu` decodes the format as
  specified at universaldependencies.org ("CoNLL-U Format"): comment
  lines (`# text` is required, as the written sentence), word lines with
  their ten fields, multiword-token range rows (`1-2`), and empty nodes
  (`5.1`). Failures name the line and the field. Pure. What the bridge
  then accepts:
  - the basic tree (`HEAD`, `DEPREL`) is required; enhanced edges
    (`DEPS`) are optional and used only to settle shared dependents;
  - empty nodes stand for elided words, an understood element, which is
    Phase 3: a sentence with one is refused by name;
  - range rows join syntactic words into one written word;
  - input must be UD v2 relations (Stanza and UDPipe emit them). spaCy's
    English models emit ClearNLP labels (`dobj`, `pobj`, `prep`, `poss`)
    and are refused with a message saying so; a label map for them is a
    later option;
  - one sentence per input with exactly one root; several sentences,
    several roots, or a `# text` that the word forms do not reproduce are
    refused by name;
  - two coordinated verbs each with its own `nsubj` (a compound sentence,
    Phase 3) and `obl` under an adjective ("proud of his son") are refused
    by name;
  - any relation outside Phase 2's constructs is refused by name
    (`acl:relcl`, `xcomp`, `ccomp`, `iobj`, `cop`, `vocative`,
    `discourse`, and so on), with the word it concerns.
- **Written words and syntactic words.** Preservation counts the source
  sentence's written words, split as `Features.Validate` splits them,
  not UD's syntactic words. Each written word is aligned to the
  syntactic words that make it up, by range rows and by `SpaceAfter=No`
  in `MISC`. Cases:
  - a possessive split into `Marie` and `'s` (`nmod:poss` plus `case`)
    becomes one written word, `Marie's`, on a `Possessive` modifier;
  - punctuation (`PUNCT`) is dropped only where `validate` strips the
    same characters from the written word; dash tokens (em and en dash)
    are word separators, as in `validate` ("Blanc—a"); any other
    punctuation token is refused by name;
  - each word form placed in the tree is stripped exactly as
    `validate` strips written words, so `Mr.` becomes `Mr` (`validate`
    strips the sentence's words, not the tree's);
  - a fused clitic that is its own syntactic word with a different role
    (`is` + `n't` in `isn't`) is refused, as the skill declines
    contractions;
  - every written word lands in the tree exactly once, or the mapping
    refuses; `validate` then runs on the result as on any analysis.
- **Shared dependents** (owner decision 7). In basic UD a dependent of
  the first conjunct may belong to it alone or to every conjunct (UD
  guidelines, "conj", shared dependents and effective parents). The
  bridge decides:
  - function words follow fixed rules, never sharing ambiguity: `case`
    lifts to the preposition of a prepositional phrase over the whole
    coordination when it precedes the first conjunct; `det` and `det:poss`
    stay with the conjunct they precede; `cc:preconj` is the correlative;
    `punct` follows the punctuation rules. UD's enhanced graphs leave
    these unpropagated, so enhanced edges are not read for them;
  - content dependents (`amod`, `nmod`, `nmod:poss`, `advmod`, `obj`,
    `obl`, `appos`): with enhanced edges, a dependent that has an
    enhanced edge to every conjunct is shared and one with an edge only
    to the first is the first conjunct's own, trusted only when the
    sentence's enhanced graph shows conjunct propagation at all;
    partial sharing is refused by name;
  - without enhanced edges: both readings of each ambiguous content
    dependent are emitted, and the bridge refuses, by name, a sentence
    whose readings multiply past four (two ambiguous content
    dependents);
  - never a silent choice.
- `Features.FromDependencies` does the mapping: it re-heads copulas and
  coordination, gathers `case` into prepositional phrases,
  `amod`/`advmod`/`det`/`nmod:poss`/`compound` into modifiers, `appos`
  into appositives, `conj`/`cc`/`cc:preconj` into compounds (the last
  as the correlative), `det:poss` and `nmod:poss` into possessives, and
  `flat`, `flat:name`, and `compound` between proper nouns into names
  (one label, 2.21).
- **Fixtures** include `Mr. Smith arrived.`, "Blanc—a", "Mary's
  brother's car", "the old men and women" with and without enhanced
  edges, "in the park and garden", spaCy-labelled input, a compound
  sentence, `Marie's` as two syntactic words, a shared object
  ("study and recite grammar") and a conjunct-local one ("studies grammar
  and recites poems") each with and without enhanced edges, an empty
  node, a range row, and a fused clitic.
- **CLI**: `pinnule draw <file.conllu | ->` (or a `--from conllu` flag on
  `render` and `check`; the plan settles the spelling). `-` reads
  standard input, so Stanza or UDPipe output can be piped in.
- **The optional parser package**, if the last tranche finds a sensible
  form: a separate npm package that `Runtime` loads by dynamic import
  when present, running a parser the user installed (for instance Stanza
  through its own model download) and returning CoNLL-U. Absent, the CLI
  names the install command. Nothing in the base install downloads a
  model. If no form is sensible, this item is dropped and piping is the
  answer (owner decision 3).

## Provenance

| Component | Source | Fidelity |
|---|---|---|
| Category/function split in the AST | Huddleston and Pullum, *The Cambridge Grammar of the English Language* (2002), ch. 1 §4 | Adapted: Reed–Kellogg's functions and Phase 2's subset only |
| Coordination as conjunction over a list of two or more | Grammatical Framework resource grammar library, `Conjunction` module (`ConjNP : Conj -> [NP] -> NP`) | Adapted: a joiner per gap (to record unwritten conjunctions) instead of one conjunction per list |
| Measuring subtrees bottom-up, placing them by offset | Kennedy, "Drawing Trees", *JFP* 6(3), 1996 | Faithful (existing) |
| Horizontal packing of slots and branches | Kennedy's `fit` and `merge` over extents, 1996 | Adapted (existing): bands of fixed height; polygon clipping |
| Vertical stacking of fork conjuncts | Kennedy's `fit` applied to the transposed axis | Adapted: columns instead of bands, downward offset |
| Text placement on lines | Knuth, boxes and glue, *The TeXbook* (1984), ch. 11–12 | Faithful (existing) |
| CoNLL-U decoding | Universal Dependencies, "CoNLL-U Format" specification | Faithful |
| UD → grammar AST mapping | Deterministic top-down tree transduction (Engelfriet, "Top-down tree transducers with regular look-ahead", 1977); UD v2 relation definitions | Adapted: the formalism is published; the rule set is ours, written per relation |
| Word preservation check | Multiset equality (existing `validate`) | Faithful (existing) |
| Optional parser package | npm optional dependency loaded by dynamic `import()` | Faithful (standard Node practice) |

Nothing is invented outright. Two adapted components carry new claims
and go to adversarial review before approval: the transposed fit for
forks (claim: stacked conjuncts never overlap and are as close as the gap
allows) and the UD mapping (claims: every token is placed exactly once or
the mapping refuses; the mapping never produces an analysis that
`validate` rejects).

## Tranches (a sketch for the plan)

1. **Format v2 and the AST**, with today's constructs only: v1 retired,
   examples, primer, gallery and fixtures migrated; nothing new drawn.
2. **Modifiers of modifiers** (2.7), end to end: format, layout, skill,
   gallery, corpus sentences (HL Lesson 14).
3. **Prepositional phrases** (2.8), nested and modified.
4. **Compounds and correlatives** (2.13, 2.14): forks, joiners, shared
   objects.
5. **Appositives, possessives and names** (2.17, 2.21).
6. **CoNLL-U and the UD mapping**, with the pipe path.
7. **The optional parser package**, or its recorded rejection.
8. **The skill run**: the corpus run, its record and comparison, and any
   skill revisions it calls for (owner decision 6c).

Each construct tranche adds its corpus sentences, each with a scan-page
citation, and its gallery entries.

## Left to the builder

- Final type and field names, and the JSON spelling of each construct.
- Layout constants for the leg, the branch slant and the fork spacing,
  as em ratios, shown to the owner as previews before they are fixed.
- The CLI spelling for CoNLL-U input.

## Testing the skill (owner decision 6c)

- **Comparison** is pure and lives in the core: two analyses are compared
  as decoded ASTs, ignoring nothing but the order of alternatives, and a
  difference is reported by JSON path ("`alternatives[0].subject.items[1]
  .modifiers` differs"). A skill run passes a sentence when its
  alternatives include every reference alternative marked primary and
  contain no alternative the reference does not list.
- **Runs** happen outside the sandbox, by the supervising session: a
  fresh model session given only the skill and the sentence, its JSON
  saved as a run record (`docs/corpus/skill-runs/<date>/`, with the model
  name). A test compares every recorded output with its reference, so a
  run is evidence that stays checkable.
- **Finish line** (the supervising session's call, open to the owner's
  correction): a recorded run over the whole corpus in which every
  sentence matches, or each mismatch has a written reason and either the
  skill or the reference was revised.

## Calls the supervising session made (open to the owner's correction)

- **The corpus is pinned before any tranche is dispatched**: a corpus
  file listing each sentence, its lesson, sentence number and scan page,
  and a coverage table with a row for every construct this design
  promises (each modifier-of-modifier case, phrase modifiers of both
  kinds, nested phrases, each compound slot, shared and own objects and
  modifiers, correlatives, appositives simple and compound, possessives,
  names). Where Lessons 14 to 33 have no sentence for a row, a named
  supplemental fixture fills it and says so. The owner approves the
  file; each tranche takes its rows from it.

- Adversarial review of the fork stacking and the UD mapping runs before
  the design is approved, so its findings reshape the design, not the
  plan.
- Scan checks (wording, the R&K diagram, and the second correlative
  example that notation reference open question 4 asks for) are the
  supervising session's step before each task file, since the editing
  sandbox has no network; the task file carries the wording and the
  citation.
- The UD mapping is tested on hand-written CoNLL-U and on parser output
  captured outside the sandbox with the parser and model version
  recorded; no UD treebank text is copied (the English treebanks are
  CC BY-SA). Tranche 6 is done when every corpus sentence's captured
  parse either maps to its reference analysis (or alternatives that
  include it) or is refused with a named reason, and the refusals are
  listed.
- The optional parser package (tranche 7) is judged "sensible" if it
  installs with one command, adds nothing to the base install, and needs
  no model until the user asks for one. Pinnule is a private package
  today, so publishing anything to npm is the owner's call at that
  tranche; until then the CLI's absent-parser message names the piping
  workflow.
- Compound sentences, indirect objects and understood elements stay in
  Phase 3, as listed under Non-goals.

## Later

- **Prior art and "why not" in the README** (owner, 2026-12-01): a
  section acknowledging the literature above and saying, for
  lex00/sentences and any other tool found, what it does well and why
  Pinnule is built differently.
- **A mechanized proof of fit's soundness and minimality** (Lean): that
  for clean fragments, `fit` returns the least offset at which they clear
  each other by the gap in every shared band. The claim the whole layout
  rests on; property tests cover it today.
- **A word-preservation theorem for the UD mapping**: every token placed
  exactly once. `validate` checks it at runtime today.
