# Phase 3 design: clauses and verbals

Status: approved by the owner, 2026-12-06, after the builder check and two adversarial passes.

## Corrections from the print (2026-12-29)

This design was approved before the owner made the *Key* the model for every
drawing (2026-12-16). The parts not yet built were checked against *Key* pp. 58 to
98 on 2026-12-29. The sections below now say what the print shows. Page and
sentence numbers are the *Key*'s unless they say HL; T is the height of a tall
letter.

| Construct | This design said | The print, and the rule now |
|---|---|---|
| Compound sentence | a slanted connector with a label | a stepped dashed line, "not slanting" (HL p. 134; pp. 91 to 97) |
| Adverb clause | the connector lands at the right end of the verb's line | at the start of the verb in 38 clauses, its end in 12 and the complement in 5, on pp. 80 to 86 and 94 to 97 (listed under "Ports and anchors"); the complement where the connecting word modifies it. The rule takes the start unless it does not fit, which is the owner's choice (2027-01-01): the print sometimes uses the end where the start is free |
| Clause of an adverb ("so cold that") | not covered | a dashed leg from the adverb's slant, then the connector (pp. 80 to 82, 95) |
| Participle | a break between slanted and level letters | the letters turn one by one around the corner (pp. 59 to 61) |
| Gerund | the participle's break rule | the word breaks before "ing", with a hyphen |
| Pedestal stem | under the middle of the raised line | clear of the raised line's modifiers; for a clause, under its verb |
| Phrase as subjective complement ("proved beyond the power of science") | in the grammar, but no drawing given; refused since P3-T01 | on a pedestal after the slanted divider (p. 74 s. 10; explained in HL Lesson 48) |
| "To" omitted ("made me wait") | "(to)" on the slant | an empty slant (p. 64 s. 12 and 15) |
| Absolute phrase | open | below the main line (five of six) |
| Coordinated relatives; two clauses under one connective; an adverb clause with a compound sentence | refused | drawn as printed (p. 94 s. 3; p. 96 s. 10; p. 94 s. 5) |

The owner settled the choices the print left open on 2026-12-29, and added
the phrase as complement and the landing at a complement on 2026-12-31. Two
procedures are not designed yet: placing a clause under a stepped connector,
and landing a connector at a verb's start or a complement's. Each needs its own procedure and
adversarial review before its task is drafted.

## Intent

Phase 2 draws simple sentences whose parts nest: modifiers of modifiers,
prepositional phrases, compounds, appositives. Phase 3 (`vision.md`,
"Phase 3: Clauses and verbals") draws sentences that contain other
clauses and verb forms used as nouns, adjectives and adverbs:
complements, indirect objects, participles, gerunds, infinitives,
relative (adjective) clauses, adverb clauses, noun clauses and compound
sentences, with the notation that goes with them (pedestals, bent and
stepped lines, the dotted connector).

The owner wants Phase 3 to move Pinnule toward the stress-test sentence
in `vision.md` (the stylized stand-in; see `AGENTS.md`, "Sensitive
material"). That sentence needs a relative clause ("… specialist, that
holds any of my donated materials"), a verb with an indirect object and
an infinitive phrase ("permit the Committee … to furnish …"), and
participial phrases ("pertaining to my ancestry", "concerning any
domestic, or foreign expedition"). Phase 3 builds those first and ends
with a drawing of the whole sentence, uncompacted; Phase 4 makes it
compact and polished.

Phase 3 also keeps proving the claim Phase 2 set out to prove: layout is
compositional, every subtree measured without knowing where it will end
up (`vision.md`, "Layout algebra"). The dotted connector is the first
line whose two ends lie in different subtrees, so it is the hardest test
of that claim yet.

## Decisions the owner made (2026-12-06)

1. **Scope: the whole list, the stress sentence's constructs first.**
   Phase 3 covers every construct in `vision.md`'s Phase 3 entry plus
   what Phase 2 deferred to it (compound sentences, indirect objects,
   understood elements, nominatives of address and interjections). The
   order puts relative clauses, verb + noun + infinitive, participles and
   complements first; gerunds, adverb clauses, noun clauses, compound
   sentences and independent elements follow.
2. **The CoNLL-U bridge learns Phase 3's constructs**, in a tranche after
   the drawing work (as P2-T06 and P2-T06b followed Phase 2's), mapping
   onto the grammar types the earlier tranches settle. Anything the
   dependency tree does not determine is refused by name or offered as
   alternatives, as in Phase 2 (Phase 2 design, decision 7).
3. **The stress sentence is drawn in Phase 3.** A reference analysis of
   the stand-in decodes, validates, and draws without collisions, however
   wide the drawing; the owner approves its preview. Phase 4's job
   becomes compactness and typography only.
4. **Verb + noun + infinitive defaults to reading A.** For "permit the
   Committee … to furnish …", the noun is an indirect object and the
   infinitive phrase is the direct object, on a pedestal: Reed and
   Kellogg's reading for "He commanded him to lower the bridge" (HL
   Lesson 41, footnote to sentence 14). The skill teaches A as the
   default; the grammar also expresses B (the infinitive with its own
   subject as one phrase object) and C (object plus infinitive objective
   complement, the reading R&K draw for "He commanded the bridge to be
   lowered", *Key* p. 64), and each fixture states its reading
   (notation reference, open question 8).
5. **The dotted connector is placed by ports** (approach 1 under
   Approaches): a measured subtree reports where its connecting word
   sits, relative to its own origin, and the parent that places it draws
   the connector.

Decided with the owner after the builder check (2026-12-06):

6. **The bridge emits readings A and C as alternatives** for a verb with
   an object and an infinitive `xcomp`, never one alone (option (a) of
   three; the others were A only, and A unless the infinitive is
   passive).
7. **The corpus is a sample of about 60 sentences**, one or two per
   coverage row, plus the stress sentence and a held-out set of about 15
   for the skill run.
8. **The supervising session's calls after the builder check are
   approved**: dependent clauses below the whole clause that contains
   the antecedent, with anchor ports and reserved strips; coordinated
   relative clauses in scope, one connector each; the two adverb-clause
   forms; the stress sentence's names analyzed with existing types; the
   plan only after approval, its first task pinning the corpus.

## Goals

- **Constructs**, each in the default notation of decision 0002 and
  checked against Reed and Kellogg's printed diagram (section numbers are
  the notation reference's, `docs/research/2026-11-30-notation-reference.md`):
  - subjective (attribute) complements (2.4) and objective complements
    (2.5, 2.18; drawn after the object, behind a backslash, decision
    0002), including a phrase or verbal as complement on a pedestal;
  - indirect objects and nouns used adverbially (2.15; HL Lesson 35):
    a horizontal under the verb reached by an empty slant ("no
    preposition is expressed or understood", HL Lesson 35);
  - participles (2.9): the broken line, slant then horizontal, the word
    bent around the corner; objects and complements of the participle on
    its horizontal; compound participles; a participle as complement on
    a pedestal;
  - gerunds (2.10): the stepped line; on a pedestal in a baseline slot,
    without one as the object of a preposition; possessive and other
    modifiers of the gerund;
  - infinitives (2.12): as a modifier, "to" on a slant like a
    preposition; as a noun, on a pedestal in a subject, object,
    complement or appositive slot or on a phrase's horizontal; with an
    assumed subject ("For us to know our faults is profitable"); the
    three readings of verb + noun + infinitive (decision 4); "to"
    omitted after verbs like "bid" and "let", drawn as an empty slant;
  - pedestals (2.11): a stem with an inverted-V foot, raising a phrase or
    clause above any baseline slot or phrase horizontal;
  - relative (adjective) clauses (2.19; HL Lessons 59 and 60): the
    clause on its own baseline below, the dotted connector from the
    antecedent down to the relative word wherever it sits (subject,
    object, object of a preposition, possessive "whose", conjunctive
    adverb "where"/"when" whose line is in two parts); an omitted
    relative as an understood word; an omitted antecedent;
  - adverb clauses (2.19; HL Lessons 63 to 65), joined
    where "Ports and anchors" says: a
    conjunctive adverb ("when") on a line in three parts, a mere
    conjunction ("because") on a line wholly dotted (HL 64.6); clauses of
    comparison with understood words ("Gold is heavier than iron");
    clauses that belong to an adverb ("so cold that the mercury froze");
  - noun clauses (HL Lessons 71 and 72): a clause on a pedestal in any
    noun slot, its introductory word ("that", "whether") on its own short
    line above, as printed;
  - compound sentences and compound clauses (HL Lessons 76 and 78): two or
    more clause baselines stacked and joined by a stepped dashed line
    with the conjunction on its level part, or an understood conjunction
    where none is written;
  - understood elements (2.20): any omitted word the analysis records,
    drawn as itself in parentheses ("(you)", "(do)", "(that)"), decision
    0002;
  - independent elements (2.16; HL Lesson 44): nominatives of address,
    interjections, the expletive "there", and absolute phrases, each on a
    line unconnected to the diagram, placed as the *Key* places them.
- **The format** grows to express every construct above (see "The
  analysis format").
- **The CoNLL-U bridge** maps the UD relations for these constructs (see
  "The parser bridge").
- **The skill, primer, gallery and examples gate** grow with each
  construct; the skill's decline list shrinks to what Phase 3 leaves
  out.
- **The acceptance corpus**: exercise sentences from *Higher Lessons*,
  Lessons 29 to 78, that use Phase 3's constructs, each with a reference
  analysis, its scan citation (lesson, sentence, scan page, and the *Key*
  page where the *Key* draws it), and its drawing; plus the stress
  sentence.
- **The stress sentence** drawn from a reference analysis (decision 3).
- **The skill run** over the Phase 3 corpus and a held-out set, as in
  P2-T08.

## Non-goals

- Compact packing, line breaking of very wide diagrams, and typographic
  polish (smart quotes, sentence-order copying): Phase 4 (the Phase 2
  plan's "Later").
- Reed and Kellogg's own notation policy ("x" for understood words, the
  complement before the object). Decision 0002 keeps it as a possible
  second policy; Phase 3 draws the default only.
- Lessons that teach composition, punctuation or word study without new
  diagram constructs.
- A new construct for analyzing proper names. The stress sentence's
  long names are analyzed with the types that already exist (attributive
  nouns and coordinated modifiers, as P2-T08 settled for "United
  States"), because `vision.md` requires "one continuous, zoomable
  diagram … not … opaque multiword labels" and lists "coordinated
  modifiers within compound nouns" among what the sentence tests. Short
  names elsewhere stay one label (2.21).
- Any parser shipped in or required by the base install (Phase 2,
  decision 3; P2-T07's recorded rejection).

## Anti-goals

- A drawing that is wrong but plausible: a connector ending at the wrong
  word, a clause hung from the wrong antecedent, a pedestal standing on
  the wrong slot, a word dropped, duplicated or invented. An understood
  word is always marked as understood and never counted as written.
- A connector or pedestal that crosses another stroke or label. The
  clearance oracle checks both like any other stroke.
- Layout that knows where a subtree will end up, or that places one part
  of a drawing by searching the finished drawing for another.
- A bridge mapping that guesses. Where the UD tree does not determine
  the analysis, it refuses by name or emits alternatives.

## Constraints

Unchanged from Phase 2: the architecture and gates in `AGENTS.md` (pure,
total core; failures as values; exact integer geometry; the clearance
oracle; no allowlists); spacing in em ratios with only stroke widths
absolute (owner design preferences); no new package without a
dependency-intake record; the editing sandbox has no network, so scan
checks and parser captures happen in the supervising session.

## Approaches

### Scope (owner chose 2)

1. Every construct in `vision.md`'s list plus Phase 2's deferrals, in any
   order.
2. **The same, with the stress sentence's constructs first.** Chosen: the
   stress sentence's needs are met early and nothing is dropped.
3. Only the stress sentence's constructs; the rest to a later phase.
   Fastest to Phase 4, but leaves gerunds, adverb and noun clauses and
   compound sentences undrawn.

### The bridge (owner chose 1)

1. **Extend the bridge in a late tranche.** Chosen: it tests the
   architecture (the owner's reason for the bridge) and maps onto settled
   types.
2. Keep it at Phase 2's coverage, refusing Phase 3 relations by name.

### The stress sentence (owner chose 1)

1. **Draw it at the end of Phase 3's stress constructs.** Chosen: gaps in
   the grammar surface while it is still cheap to change.
2. Leave it to Phase 4, as `vision.md` first placed it.

### The connector (owner chose 1)

1. **Ports.** Chosen. When a subtree is measured it also reports the
   points where a line from outside must meet it (its ports), relative to
   its own origin. Placing a subtree by an offset moves its ports by the
   same offset. The parent that attaches a relative or adverb clause
   reads the clause's port and draws the connector between its own
   anchor and that point. Every subtree is still measured on its own; the
   parent checks the connector's clearance as part of placing the clause.
   Cost: every fragment kind reports ports, and a relative word inside a
   nested phrase passes its port up through each enclosing fragment.
2. **A pass after layout.** Lay everything out as today, then find both
   words by identity in the finished drawing and join them. Simpler at
   first, but it breaks the compositional rule, the connector's clearance
   can only be checked after the fact, and the core needs word identities
   that survive layout.

### The grammar (my call, carried from Phase 2)

Approach A continues: grammatical functions as named slots, categories
as the values in them, recursion through phrases and now clauses
(Huddleston and Pullum keep the category "clause" apart from the
functions a clause can fill, *Cambridge Grammar*, ch. 11 to 14). No
alternative is worth reopening: B (a dependency-shaped AST) and C
(lex00/sentences' IR) were rejected in the Phase 2 design for reasons that
still hold.

## Provenance

| Component | Source | Fidelity |
|---|---|---|
| Clause as a category filling function slots (subject, object, complement, modifier) | Huddleston and Pullum, *The Cambridge Grammar of the English Language* (2002), ch. 11 to 14 | Adapted: Reed–Kellogg's functions only |
| Ports: a measured box reports attachment points relative to its origin; translation moves them | Spönemann, Fuhrmann, von Hanxleden and Mutzel, "Port Constraints in Hierarchical Layout of Data Flow Diagrams", *Graph Drawing 2009* (LNCS 5849); Schulze, Spönemann and von Hanxleden, "Drawing layered graphs with port constraints", *J. Visual Languages and Computing* 25(2), 2014 | Adapted: ports on measured subtrees in a tree layout instead of on graph nodes; one open port per connector, scoped by the grammar |
| Placing a dependent clause or compound sentence's later clause below another | Kennedy's `fit` on the transposed axis (existing `fitBelow`, P2-T04) | Adapted: over sheared columns, drops on the 4-unit lattice |
| Sheared coordinates, u = x − 3y/4, so every connector is vertical | Affine shear (any linear-algebra text); intersections are preserved under an invertible affine map | Faithful |
| Pedestal height: the least rise at which the raised content clears what is below it | Kennedy's `fit` on the transposed axis, upward | Adapted: the same fit, offset upward |
| The connector's strip reserved among the antecedent's attachments | Kennedy's `fit` and `merge` over extents (the strip is one more item with an extent) | Adapted (existing packing; a new item kind) |
| Text along a bent path (participles, gerunds) | SVG 1.1 / SVG 2 `textPath` (W3C) for output; per-glyph advances from the configured font's metrics | Faithful for output; the letters turn around the corner as the *Key* prints them (see "Bent and stepped text") |
| Rotated glyph boxes on a (3, 4) slant, checked exactly | Rotation by the rational matrix ((3, −4), (4, 3)) / 5 | Faithful (exact rational arithmetic) |
| UD → grammar mapping for Phase 3 relations | Top-down tree transduction (Engelfriet 1977), as in Phase 2; UD v2 relation definitions (`acl:relcl`, `xcomp`, `ccomp`, `csubj`, `advcl`, `iobj`, `cop`, `mark`, `obl:npmod`, `obl:tmod`, `vocative`, `discourse`, `expl`, `parataxis`; empty nodes) | Adapted: the rule set is ours, per relation |
| Word preservation with understood words | Multiset equality over written words (existing `validate`), understood words excluded | Faithful (existing) |

Nothing here is invented since the corrections of 2026-12-29. Each part is
adapted from a published source or from Phase 2's reviewed components. The
adapted components with new claims (ports and the connector, the
pedestal fit, bent text clearance, the bridge's new rules) go to
adversarial review before approval; its report is attached below.

## The grammar AST

A sketch for the builder, not final names. It extends Phase 2's types
(`src/Domain/Grammar.purs` and its submodules); Phase 2's distinctions
stay as they are.

```text
Sentence      = SimpleSentence Clause
              | CompoundSentence (Coordinated Clause)       -- HL 76, 78
Clause        = { subject : Nominal,                        -- may be Understood
                  predicate : Predicate,
                  independents : [Independent] }            -- HL 44

PredicatePart = { verb : Verb,
                  complement : Complement }
Complement    = None
              | Object { direct : Nominal,
                         indirect : Maybe Nominal,          -- empty slant, HL 35
                         objective : Maybe Attribute }      -- after the object, 0002
              | Subjective Attribute                        -- 2.4, after a slant divider
Attribute     = Nominal | AdjectivePhrase | Prepositional PrepPhrase

Head          = … Phase 2 … | Understood Word               -- drawn "(you)"
              | Relative Word                               -- who, which, that, what
              | Raised RaisedPhrase                         -- on a pedestal in a slot
RaisedPhrase  = Infinitive InfinitivePhrase
              | Gerund GerundPhrase
              | NounClause { introducer : Maybe Word, clause : Clause }
              | Participle ParticiplePhrase                 -- as complement

NounModifier  = … Phase 2 … | Participial ParticiplePhrase
              | InfinitiveModifier InfinitivePhrase         -- "to" on the slant
              | RelativeClause Clause                       -- one Relative inside
              | RelativePossessive Word                     -- "whose"
VerbModifier  = … Phase 2 … | AdverbialNoun Nominal         -- "three times", HL 35
              | InfinitiveModifier InfinitivePhrase
              | AdverbClause { connective : Connective, clause : Clause }
              | RelativeAdverb Word                         -- "where", "when"

InfinitivePhrase = { to : Maybe Word,                       -- absent after "bid"
                     subject : Maybe Nominal,               -- "for us to know"
                     verb : Verb, complement : Complement }
ParticiplePhrase = { verb : Verb, complement : Complement }
GerundPhrase     = { verb : Verb, complement : Complement,
                     modifiers : [NounModifier] }           -- "Your writing"
Connective       = ConjunctiveAdverb Word                   -- "when": three parts
                 | Conjunction Word                         -- "because": dotted
Independent      = Address Nominal | Interjection Word
                 | Expletive Word | Absolute AbsolutePhrase
```

Invariants, each structural or checked by a smart constructor with the
failure at its JSON path:

- **A relative clause holds exactly one relative word** (a `Relative`
  head, a `RelativePossessive` or a `RelativeAdverb`, written or
  understood) outside any clause nested in it, and relative words appear
  nowhere else. This is what makes a connector's port unique and scoped.
- **An indirect object only with a direct object** ("When the indirect
  object precedes the direct, no preposition is expressed or
  understood", HL Lesson 35); otherwise the analyst writes a
  prepositional phrase.
- **An objective complement only with a direct object.**
- **A noun clause's introducer and an adverb clause's connective are
  words of the sentence** (or understood, and marked so).
- Phase 2's invariants (one joiner per gap; shared parts only on a
  coordination) hold for coordinated clauses, participles and infinitive
  phrases as for any compound.

Worked distinctions the builder needs (abridged; each becomes a test with
its counterexample):

- *He commanded him to lower the bridge* (reading A): `complement =
  Object { indirect: him, direct: Raised (Infinitive { to, verb: lower,
  complement: Object { direct: bridge } }) }`. Contrast *He commanded the
  bridge to be lowered* (reading C, as the *Key* draws it): `complement =
  Object { direct: bridge, objective: Raised (Infinitive { to, verb: be
  lowered }) }`.
- *a trap to catch sunbeams*: `InfinitiveModifier` under "trap", drawn
  like a prepositional phrase. Contrast *To catch sunbeams is useless*: a
  `Raised (Infinitive …)` subject on a pedestal.
- *I found the place to which you referred*: the relative "which" is the
  object of "to" inside the clause's verb modifier; the connector runs
  from under "place" to "which" on the phrase's horizontal (HL 59.8,
  p. 103). Contrast *I found the place you referred to*: the relative is
  understood, `Relative (Understood "which")`, drawn "(which)".
- *We receive good by doing good*: a gerund as a phrase's object, no
  pedestal. Contrast *Doing good is our duty*: the gerund on a pedestal
  in the subject slot.

## The analysis format

The JSON keeps mirroring the AST (field names are the code's, unknown
fields refused, every failure at its path). The additions do not change
what any existing v2 file means, so the format stays `"format": 2` and
every existing analysis decodes unchanged (my call; a bump would force a
migration with nothing to migrate). The examples gate covers every new
construct.

## Layout

### Connectors in sheared coordinates

Two things are joined by a slanted dashed connector: a relative clause to
its antecedent (2.19), and an adverb clause to its principal verb, or to
the adverb or comparative adjective it belongs to (2.19). The clauses of a compound sentence are
joined by a stepped line instead ("Compound sentences and compound
clauses", below). Each connector has an **anchor** (in the fragment that
receives the clause), a **port** (in the clause), and, for adverb
clauses, a **label** ("because", "when").

- **Direction.** Every connector runs along the slant direction (3, 4),
  down and to the right, parallel to the modifier slants. On HL p. 103
  (scan viewed 2026-12-06) the connector runs from under "place" to the
  right end of the line holding "which", clear of "you referred".
- **Sheared coordinates.** All connector work (rays, the shelf, placing
  clauses) is done in sheared coordinates, u = x − 3y/4 with y downward,
  where every connector is vertical. A clause's horizontal offset in u is
  then fixed by its anchor and port, whatever its drop. Every drop from
  an anchor to its port is a multiple of 4 units, the lattice Phase 2's
  fork arms already use, so 3D/4 is whole and both ends lie exactly on
  integer points. Sheared extents need an exact type at a finer scale
  than tenths (the builder's choice). (Adversarial review, R2-3 and
  R2-6.)

### Ports and anchors

- **An adverb clause's port** is at the start of its verb, just right of
  the subject divider, or at the verb's end where the start does not fit.
  - Preferring the start is the owner's choice (2027-01-01), because the print
    uses it most. The print does not use the end only where the start is
    blocked. In three of its twelve clauses the start is free: p. 81 s. 19,
    p. 82 s. 7 and p. 96 s. 9. In two more only the frame of the page is in the
    way: p. 83 s. 15 and p. 84 s. 6. This rule may take the start in all five.
  - Where the connecting word modifies the clause's own complement, written or
    understood ("as good as he was great", "heavier than iron"), the port is at
    that complement instead (HL p. 112: "*Than* modifies *heavy*
    (understood)"). It stands just right of the slanted divider, or at the
    complement's end where that does not fit (owner, 2026-12-31). A clause
    with no complement keeps the verb: "faster than" (p. 95 s. 7), and "so cold
    as to freeze" (p. 81 s. 15), whose understood words are a verb, "would
    indicate or require" (HL p. 113).
  - An exception: in "The oftener I see it, the better I like it" (HL p. 113
    s. 20) the connector crosses the clause's line and ends at the adverb. Its
    lower part is the slant of "The", joined to "oftener" by a level leg. The
    corpus leaves the sentence out. P3-T08's task shows it to the owner.
  - The count, sentence by sentence (2026-12-31; L is a lesson where a page
    holds two):
    - start of the verb: p. 80 s. 2, 4, 5, 6, 7, 9; p. 81 s. 14, 17 and L64
      s. 1, 2; p. 82 s. 3, 4, 5, 8, 9, 10; p. 83 s. 11, 14 and L65 s. 1, 2;
      p. 84 s. 5, 7, 8; p. 85 s. 10 to 13; p. 86 s. 14; p. 94 s. 5, 6; p. 95
      s. 7 (twice), 8; p. 96 s. 10; p. 97 s. 11 (four times);
    - end of the verb: p. 80 s. 8; p. 81 s. 15, 19; p. 82 s. 7; p. 83 s. 12,
      13, 15; p. 84 s. 3, 4, 6; p. 85 s. 9; p. 96 s. 9;
    - complement, before its word: p. 80 s. 10, 11; p. 81 s. 16, 18; after it:
      p. 81 s. 13.
  - Seven more land at a complement on pages not counted in full: before its
    word, p. 98 s. 4, p. 102 s. 4 (twice), p. 104 s. 11 and 12, p. 106 s. 1;
    after it, p. 103 s. 10. Pages 87 to 93 and 98 to 113 hold other adverb
    clauses, which are not counted here.
  - The corpus rows beside their originals: D46 (HL p. 110), D47 (HL p. 114),
    D49 (p. 81 L64 s. 1) and D50 (p. 83 L65 s. 1) land at the start, and D48
    (HL p. 112) at the complement. D51 (p. 96 s. 9) lands at the end of
    "eats", one of the five above. P3-T08's task shows the owner the print and
    Pinnule's drawing side by side.
- The rest of this list describes relative clauses. Where their connectors
  land is corrected by task G5 (`2026-12-16-print-geometry-design.md`).
- **The port** is the right end of the line that holds the relative word,
  as on HL p. 103. Inside its own clause, that line is
  lengthened until the port's upward ray clears every stroke and label
  of the clause, which means a fit of the ray against the clause's own
  extent in u. For a subject relative ("They that touch pitch", HL 59.1)
  that moves the subject–predicate divider right. Tranche 2's scan check
  confirms that against the printed diagram (G3). (R2-1.)
- **The anchor** is a point on the antecedent's line under the
  antecedent's word, the leftmost one whose downward ray clears the
  slot's own strokes, the subject divider's drop included. If no such
  point exists, the slot's line is lengthened. (R2-21.)
- **A label** stands along its connector at a fixed distance below the
  anchor. Its box is part of the anchor's reserved region, which is as
  wide in u as the label needs. Tranche 8 (the first labeled connector)
  extends the oracle to labeled connectors before it lands. (R2-10.)
- **Uniqueness.** A relative clause has one relative word (the grammar
  invariant). An adverb clause's port is at its verb or complement, or on the merged
  segment when its predicate is compound (p. 82 s. 5). Where one
  connective governs two clauses, the connector goes to the first, and a
  stepped line joins the second to it (p. 96 s. 10). (R2-12.)
- **A clause that belongs to an adverb** ("so", "as", "more", "there") hangs
  from that adverb's slant: a level dashed leg runs left from the slant,
  and the connector goes down from the leg's end (p. 81 s. 14). A clause
  after a comparative adjective leaves the adjective's own line where it
  stands on one (p. 81 s. 13 and 18), and hangs from its slant by the same
  leg where it stands on a slant (p. 81 s. 16, "a higher degree").

### Rays, the shelf, and where pending clauses stop

- **Rays, not bands.** An anchor reserves a ray downward and a port a
  ray upward, without bound. A fragment carries its rays as their own
  member beside its extent, and they are never folded into the
  extent's bands. Kennedy's `fit`, `fitBelow`, and every Phase 2
  placement that is not a band fit compare rays as well as bands. The
  two rays of the connector being placed are exempt from each other. A
  ray is never cut off at the depth of the level that will consume it,
  since that depth is unknown while an inner subtree is measured (P4).
  (R2-5.)
- **Every placement learns rays and the shelf.** Some Phase 2 placements
  are not band fits:
  - the legs that put a slant's later dependents "below the lowest point
    of the dependents before it" (`Leg.purs`, `Hanging.purs`);
  - the bound for a coordination nested in a phrase's object
    (`Coordination.purs`);
  - junction steps;
  - fits of extents moved down whole bands (`fitMoved`,
    `CoordinationRow.purs`).

  Tranche 2's task file lists every such placement, gives each an
  explicit rule for rays and the shelf, and gives each a test. (R2-4.)
- **The shelf.** Each pending clause contributes an interval in u, from
  its anchor to the right edge the clause will have once hung there.
  Since the clause's u offset is fixed, that edge is known when the slot
  is measured. The shelf is one member of every fragment, separate from
  the bands. Moving a fragment down whole bands leaves it in place, and
  any vertical move of Δy shifts it by −3Δy/4 in u. Every horizontal
  placement keeps the shelf intervals of the two sides apart by the gap,
  so each pending clause ends before the next anchor to its right.
  (F-A, R2-3, R2-4.)
- **Where pending clauses stop.** A pending clause travels up with its
  anchor's ray and is placed at the nearest enclosing clause, raised
  fragment (pedestal), fork conjunct or independent element. An
  antecedent on a fork's merged segment is outside every conjunct. (F-B,
  F-C, R2-11.)
- **Placing the clauses.** A stopping level places its pending clauses
  in order of anchor u, left to right. Each clause's u offset is fixed.
  Its drop is the least multiple of 4 units at which `fitBelow`, over
  sheared columns, clears everything placed so far at that level: the
  level's own extent and rays, earlier clauses, and earlier connectors
  and labels. The connector then runs from the anchor to the port inside
  the two rays.
- **Compound sentences and compound clauses.** A dashed line goes down from
  the upper verb, runs level, and goes down to the lower verb. It steps to
  the right or to the left. The conjunction stands on the level part, "x"
  where it is understood; "Either" stands above "or" there, joined to it by
  a short dashed line (p. 92 s. 9). Each line is as heavy as the other,
  because the clauses are equal in rank (HL p. 134). A clause
  that only interrupts the sentence ("who can doubt it?") stands apart with
  no line (p. 92 s. 15). How far
  down the lower clause stands, and which way the line steps, need a
  procedure with its own oracle before P3-T10; the slanted connector's
  shelf and rays do not cover it.
- **Coordinated relative clauses** (p. 94 s. 3): one slanted connector from
  the antecedent to each clause, all parallel, with stepped lines between
  the clauses for the conjunctions.
- **An adverb clause with a compound sentence** hangs from the first clause
  alone (p. 94 s. 5).
- **Refused by name:** two relative clauses on one antecedent with no
  conjunction ("the man that I met who lives here"). *Key* pp. 58 to 98
  show none, and the oracle's same-anchor mode fails. (R2-9.)

*Claims* for the review:

- (a) every connector's ends lie exactly on its anchor and its port;
- (b) no connector or label crosses another stroke or label, and no two
  placed clauses overlap;
- (c) measuring a subtree never depends on its eventual position;
- (d) each clause sits at the least lattice drop the stated constraints
  allow;
- (e) withdrawn on 2026-12-29: a compound sentence's clauses are not
  pending clauses. P3-T10's procedure states its own claims.

No minimality beyond the stated constraints is claimed.

### Pedestals

- A pedestal raises a fragment above a slot on a baseline or on a
  phrase's horizontal: a vertical stem from a stem point under the raised
  fragment's line, with an inverted-V foot on the line below.
- **The stem's column is reserved first.** The raised fragment reserves
  a vertical ray downward from its stem point before its own modifiers
  and pending clauses are placed, so they pack around the stem. The stem
  point is as near the middle of the raised line as its modifiers allow,
  and moves left to stand clear of them: the median is 0.38 of the way
  along (n = 37; p. 63 s. 12 is an extreme case). Under a noun clause it
  stands below the clause's verb (pp. 86 to 90). (R2-7.)
- **Sizes, measured on the *Key*:** the foot is 2.8 T wide (n = 37) and
  about 1.3 T high (n = 64). The rise is seldom under 2.4 T for a phrase
  (median 2.8, n = 44) or 4.3 T for a clause (median 5.4, n = 25). A
  modifier that hangs past the end of the slot's line does not raise the
  phrase (p. 59 s. 9).
- **A prepositional phrase as subjective complement** stands on a pedestal
  after the slanted divider (p. 74 s. 10, "has hitherto proved beyond the
  power of science"). Its preposition's slant rises above the raised line,
  and the stem stands under the object, left of the object's modifiers. A
  phrase as objective complement stays refused until an original is found.
- **Joined phrases** share one pedestal: a dashed line joins the tops of
  their slants, and the stem stands under the lowest (p. 59 s. 14,
  p. 66 s. 14).
- **The rise** is the least upward offset at which the raised fragment's
  extent, with its stem ray, clears the slot's own content (its line and
  the foot) by the gap, and at least a minimum stem height (an em ratio
  set with previews). It does not depend on neighboring slots. The slot
  is packed by the raised fragment's actual extent, so neighbors fit
  around any overhang. (R2-13.)
- **On a phrase's horizontal** ("He spoke of what he had seen"), the
  phrase's slant lengthens until the raised fragment's top clears, by the
  gap, the line the phrase hangs from. The phrase computes that itself,
  as `Slant.purs` already lengthens a slant for its words. (R2-8.)
- *Claim*: no raised fragment or stem overlaps any other part of the
  drawing, and each stands at the least rise the stated constraints
  allow.

### Bent and stepped text

- **A participle's** word follows its broken line around the corner. The
  first letters stand along the slant, the last stand level, and those
  between turn one by one (p. 59 s. 5). P3-T04 measures the curve on the
  scans before its procedure is written: how many letters turn, and where
  the turn starts. This replaces the hard break and its corner gap (F-E,
  R2-14).
- **A gerund's** line steps down once, and its word breaks before "ing",
  with a hyphen at the end of the upper part ("injur-ing", p. 60 s. 7).
  A few in the print break elsewhere without one ("turning", p. 74
  s. 11); the owner chose the one rule on 2026-12-29. A possessive or an
  adjective hangs from the upper part. Adverbs, objects and the stem belong
  to the lower (p. 61 s. 8 and 9).
- A word in "ing" with an article and an "of" phrase is a plain noun with
  no step ("The cackling of geese", p. 61 s. 10).
- Glyph boxes on a (3, 4) slant are exact: the rotation ((3, −4), (4,
  3)) / 5 is rational. The renderer's own glyph placement is not exact,
  so the existing angle allowance (`TextBox.purs`) applies, as for every
  slanted label.

### Independent elements

- Each stands on its own light line, unconnected to the diagram:
  - an address, or an infinitive or participle phrase used independently,
    to the left of the subject and about level with it (p. 67 s. 1, 5 and
    9; p. 68 s. 13), or to the right when it ends the sentence (p. 65
    s. 2);
  - an interjection, "well", "now" or the expletive "there" above the main
    line (p. 67 s. 6 to 8; p. 69 s. 1 and 5);
  - an absolute phrase below the main line (p. 65 s. 9; p. 67 s. 4 and 10;
    p. 68 s. 11; p. 69 s. 2). One stands to the left (p. 61 s. 14).
- An independent element places its own pending clauses below its own line
  (R2-11).

## The parser bridge

- **New relations mapped:**
  - `cop`: re-heading onto the subjective complement;
  - `iobj`, `xcomp` and `ccomp`: complements and raised phrases;
  - `acl`: participles and infinitive modifiers;
  - `acl:relcl`: relative clauses, the relative word found by its
    `PronType=Rel` feature;
  - `advcl` with `mark`: adverb clauses, a `mark` word being a mere
    conjunction and a relative adverb a conjunctive adverb;
  - `csubj`: raised subjects;
  - `obl:unmarked` and `nmod:unmarked` (UD from release 2.15), and the
    older `obl:npmod` and `obl:tmod`: adverbial nouns (R2-20);
  - `vocative`, `discourse` and `expl`;
  - coordinated verbs each with its own subject: compound sentences.
- **`xcomp` under a verb with an `obj`** (decision 6, as R&K use it in HL
  41):
  - an infinitival `xcomp` (with "to", or bare as in "made me wait" and
    "saw the leaves stir", where the bridge leaves "to" absent)
    gives readings A and C, both, every time;
  - a participial one ("found him sleeping", `VerbForm=Part`) gives the
    participle as objective complement (HL 37), one reading;
  - an adjectival or nominal one ("made the wall white") gives the
    objective complement, one reading.

  HL 41.13 ("We found the report to be true") and 41.15 ("I saw the
  leaves stir") are drawn as objective complements, which is reading C,
  so the pair covers the *Key*'s practice. (R2-17.)
- **Refused by name**, because the parse does not determine the analysis
  (R2-15, R2-16, R2-18):
  - a free relative: an `acl:relcl` whose head is itself a wh-word ("I'll
    eat what you cook"), which HL 60 and 71 draw two ways;
  - an omitted relative ("the place you referred to"), since UD has no
    token for it and the word (which, that, whom) is not determined;
  - `parataxis`, which covers parentheticals and reported speech as well
    as compound sentences.
- **Understood words the parse does determine:**
  - an imperative (`Mood=Imp`) with no subject gets the understood
    "you";
  - an empty node becomes an understood word with its `FORM`, or its
    `CopyOf` in `MISC`. With neither it is refused. The copied form is
    drawn as given: "(eat)" where R&K would write "(eats)", a recorded
    limitation. (R2-19.)
- What else UD does not determine produces alternatives under the
  existing cap of four, or a named refusal.
- The test inputs are hand-written CoNLL-U and parser output captured
  outside the sandbox, with the parser and model version recorded, as in
  P2-T06.

## Testing

- Each construct: a test table pairing each fact with its counterexample
  (as in Phase 2's task files), the examples gate, the clearance oracle on
  every corpus drawing, and the SVG baseline for every drawing.
- Ports: the translation law, and a property test that every connector's
  ends equal the anchor and the port after any composition.
- The skill run (P2-T08's tooling, `npm run skill-report`): the Phase 3
  corpus plus a held-out set drawn from the same lessons, reported in-skill
  and held-out separately, since Phase 2 found most corpus sentences
  verbatim in the skill.

## Tranches (a sketch for the plan)

1. **Complements** (HL 29 to 31): subjective and objective complements,
   adjective, noun and phrase attributes; no pedestals yet.
2. **Relative clauses and ports** (HL 59, 60): clause recursion, the port
   mechanism, the connector, understood relatives, "whose",
   "where"/"when", an omitted antecedent.
3. **Pedestals, infinitives and indirect objects** (HL 35, 40 to 42):
   indirect objects and adverbial nouns, infinitives as modifiers and on
   pedestals, assumed subjects, readings A, B and C; a prepositional
   phrase as subjective complement.
4. **Participles** (HL 37 to 39): bent text, participle phrases,
   compound participles, participles as complements.
5. **The stress sentence**: its reference analysis, the rulings it needs
   ("and/or" as a joiner word on the dotted line; "&" inside a name; the
   quoted short name in parentheses as an appositive; "except" as a
   preposition; long names analyzed with attributive nouns and
   coordinated modifiers, see Non-goals), its drawing and the owner's
   preview. (Placed right after
   the constructs it needs, not at the end of the phase: my call, since
   it depends on nothing later and an early drawing finds gaps sooner.)
6. **Gerunds** (HL 38): the stepped line, with and without pedestals.
7. **Understood and independent elements, sentence kinds** (HL 44, 46,
   52 to 57): understood words everywhere, imperatives, interrogatives in
   usual order, nominatives of address, interjections, expletives,
   absolute phrases.
8. **Adverb clauses** (HL 63 to 65), including clauses of comparison with
   understood words.
9. **Noun clauses** (HL 71, 72).
10. **Compound sentences and compound clauses** (HL 76, 78).
11. **The bridge** for Phase 3 (possibly split in two, as P2-T06 was).
12. **The skill run.**

Each construct tranche adds its corpus sentences with scan citations, its
gallery entries and the skill's coverage.

## Calls the supervising session made (open to the owner's correction)

- **The plan follows approval.** The plan is written only after the
  owner approves this design with its adversarial review attached; its
  first task, before any tranche, pins the corpus (as Phase 2's "Before
  P2-T01" did).
- **The corpus is pinned before the first tranche**: `docs/corpus/phase-3.md`
  with each sentence, its lesson, sentence number, scan page and *Key*
  page, and a coverage table with a row per promised construct; named
  supplemental fixtures where the lessons have none. The owner approves
  the file; each tranche takes its rows from it.
- **The format stays at version 2**, additions only.
- **Absolute phrases are in scope** (they are in HL Lesson 44), with the
  *Key*'s inconsistency settled by a scan-checked ruling in tranche 7.
- **Adverbial nouns** ("three times", "four miles") come with indirect
  objects in tranche 3: R&K draw both the same way (HL Lesson 35).
- **The stress sentence comes after tranche 4**, not at the end.
- **The skill's examples avoid corpus sentences** where a construct
  allows, to reduce the contamination P2-T08 measured.

## Left to the builder

- Final type, field and JSON names.
- Layout constants (minimum stem height, foot width, connector gap, the
  bent-text corner) as em ratios, shown to the owner as previews.
- Whether bent text is one `textPath` or one `text` element per part.
- The order of ports in a fragment's record and how they are named.

## Adversarial review

Two passes on 2026-12-06: the supervising session's (findings F-A to
F-E), then an independent reviewer's (R2-1 to R2-21, in "Second pass"
below). The design text above already carries every fix; each fix is
tagged with its finding. A fix counts as closed only once the test or
oracle named for it exists.

### Claims ledger

| # | Claim | Backing |
|---|---|---|
| P1 | Ports, rays and the shelf translate with their fragment (the shelf by −3Δy/4 under a vertical move) | Law; exact-equality property test (tranche 2) |
| P2 | Every connector's ends lie on its anchor and its port | Property test over composed fragments (tranche 2) |
| P3 | No connector or label crosses a stroke or label, and no two placed clauses overlap | Bounded oracles (below) for unlabeled connectors with anchors at any depth; labeled connectors, rays held as fragment members, and dividers or labels next to a port are argument, not yet checked (oracle extension before tranche 2 lands, labels before tranche 8); then the clearance oracle on every corpus drawing |
| P4 | Measuring a subtree never depends on where it ends up | Structural: ports, rays, the shelf and pending clauses are relative; rays are never cut off at a consuming level's depth (R2-5) |
| P5 | Each clause sits at the least lattice drop the stated constraints allow | Argument, not yet checked. Kennedy's `fit` is minimal per column (existing tests). Nothing is claimed about the order of placement, and the shelf trades width for safety |
| P6 | No raised fragment or stem overlaps anything, and each stands at the least rise allowed | Argument, not yet checked: the stem's ray is reserved first (R2-7), the rise is against the slot's own content (R2-13); property test and oracle in tranche 3 |
| P7 | Bent text's measured boxes are exact, and the clearance oracle checks them with the existing angle allowance | Withdrawn on 2026-12-29 for letters that turn around the corner. P3-T04's procedure states and checks its own claim |
| P8 | Compound-sentence clauses never overlap | Withdrawn on 2026-12-29: the stepped line needs its own procedure, claim and oracle (P3-T10) |
| B1 | The bridge places every token exactly once or refuses | Existing alignment check plus new fixtures (tranche 11) |
| B2 | The bridge never emits an analysis `validate` rejects | Existing: `validate` runs on every bridge output |
| B3 | An `obj` + infinitival `xcomp` (with or without "to") gives exactly readings A and C; a participial, adjectival or nominal one gives one objective-complement reading | Fixtures (tranche 11), HL 41.12 to 41.15 among them |
| B4 | A free relative, an omitted relative and `parataxis` are refused by name; `Mood=Imp` without a subject gives "(you)" | Fixtures (tranche 11) |

### Restrictions

| Restriction | Why believed harmless | Challenge example |
|---|---|---|
| A connector has one fixed direction | R&K draw it parallel to the slants (HL p. 103) | A relative word far to the left of its antecedent: the clause sits far left, under earlier words, and reserves width there. Accepted: correct, if wide |
| The shelf spaces antecedents by whole clause widths | Safety needs it (oracle); R&K's printed examples rarely have two dependent clauses in one clause | The stress sentence has one relative clause; HL 78.9 ("because it eats the frogs and worms that would injure …") nests rather than sits side by side. Wide drawings are Phase 4's to compact |
| Extents are one interval per band (Kennedy), so a strip widens the hull | The hull is conservative, which means wider but never unsafe | Two attachments either side of a strip in one band are kept apart by the strip's width, which is intended |
| Rays are held beside the extent, not in its bands | Folding them into bands makes fits undefined and bounding them breaks P4 (R2-5) | Every placement must compare rays; tranche 2 lists the placements that are not band fits (R2-4) |
| Drops are multiples of 4 units | Keeps both connector ends on integer points (R2-6) | A clause sits up to 3 units lower than the least real drop |
| Pending clauses stop at pedestals and fork conjuncts | Otherwise a strip crosses the pedestal's baseline or a lower conjunct (F-B, F-C) | A relative clause on a word inside a raised infinitive phrase hangs under that phrase, above the pedestal's foot, so the pedestal rises higher |
| Two relative clauses on one antecedent with no conjunction are refused; the other three forms once refused here are printed, and P3-T10 draws them (2026-12-29) | No original for the first | "the man that I met who lives here" |
| The bridge refuses free relatives, omitted relatives and `parataxis` | The parse does not determine the analysis (R2-15, 16, 18) | "I'll eat what you cook" from a parser is refused; the skill can still analyze it |

### Soundness pass (inputs that should be refused or drawn safely)

- Two relative clauses in one principal clause, the left one wide (F-A):
  under the draft, the left clause covered the right anchor's column and
  the right clause's connector crossed it. Fixed by the shelf; the
  oracle's must-fail variant reproduces the crossing.
- A relative clause on a word inside a raised phrase (F-B): under the
  draft, the strip crossed the pedestal's baseline. Fixed by stopping
  pending clauses at pedestals.
- A relative clause on an upper conjunct of a compound subject, "the man
  who knows and the woman" (F-C): under the draft, the strip crossed the
  lower conjunct. Fixed by stopping pending clauses at fork conjuncts.
- A relative word on a phrase's horizontal under the clause verb, HL 59.8
  (F-D): the connector could cross the dependent clause's own lines.
  Fixed by the port's upward strip.
- A relative clause with two relative words, or a relative word outside
  any relative clause: refused by the grammar invariant (tranche 2
  fixtures).

### Completeness pass (valid constructions that must be drawn)

- HL 59.1 (subject relative), 59.8 (object of a preposition, p. 103), 60
  ("whose", "where", an omitted relative, an omitted antecedent): all
  expressible, and each placed by the rules above. Tranche 2's corpus
  rows.
- The stress sentence's relative clause, on a coordinated indirect object
  that it modifies as a whole: the anchor is on the merged segment, so
  the clause goes up to the main clause.
- A relative clause inside a relative clause ("the man that owns the
  dog that bit me"): the inner clause is placed below the outer one by
  the same rule.
- Coordinated relative clauses, HL 78.3: refused by name until P3-T10
  draws them as p. 94 s. 3 does.

### Distinguishing examples

- P3 against "fit below the principal only": two side-by-side clauses
  with the left one wide (oracle's first failure: anchors at columns 0
  and 1, the left clause two cells wide).
- F-B against "pending clauses go to the clause": "To find the man who
  did it is hard." The relative clause hangs under the raised phrase.
- F-C against "pending clauses go to the clause": "The man who knows and
  the woman agreed."
- B3 against "every `xcomp` with an `obj` gives A and C": "They made the
  wall white" gives the objective complement alone.

### Oracle

`connectors.py` (kept in the supervising session's state directory with
the Phase 2 oracles) is a grid model, y growing downward, with vertical
connectors (general by the shear argument).

- **Grammar:**
  - a principal clause of N columns by P rows, with anchor cells on row
    0 and its other cells any subset outside the anchors' strips;
  - k pending clauses, each any cell set in a W × H box, with a port
    whose column is clear above it.
- **Procedure:** the design's (ordering, shelf precondition, fixed
  horizontal offset, column-wise fit below everything placed).
- **Check, independent of the procedure:** no two bodies share a cell,
  and no connector cell lies in any body.

| Bounds (N, P, W, H, k ≤) | With shelf | Without shelf (must fail) |
|---|---|---|
| 4, 2, 2, 2, 2 | 51,072 configurations, 0 violations | 61,440, 10,368 violations |
| 5, 2, 3, 2, 2 | 9,474,048, 0 | 13,455,360, 3,649,536 |
| 6, 2, 2, 2, 3 | 13,639,680, 0 | 20,054,016, 6,414,336 |

`depths.py` (the reviewer's extension, kept beside it) changes the
grammar: anchors on any row, a sheared grid with slope 1, and a check
that connectors do not overlap each other. Results reproduced by the
supervising session:

| Bounds (N, P, W, H), k = 2 | Shelf in sheared u | Shelf in real x | Both clauses on one anchor |
|---|---|---|---|
| 4, 2, 2, 2 | 404,352, 0 | 376,704, 20,736 | 442,368, 442,368 |
| 4, 3, 2, 2 (reviewer's run) | 8,805,888, 0 | 8,068,608, 746,496 | not run |

These results are exhaustive within each grammar and bounded, not a
proof. Neither oracle models labels, rays held as fragment members,
dividers or labels beside a port, or pedestal stems; those are the
extensions named in P3 and P6.

`ports.py` (supervising session, 2026-12-09, before P3-T02a) adds two
of those extensions:
- slots packed left to right with rays held as members, the lower rows
  reaching past the line's end as slants lean under later words (R2-4);
- clauses whose port has a label above it and a divider beside it, the
  port moved right by the port rule (R2-1).

It is a random sample with a fixed seed (20261209), not exhaustive.
Result: 200,000 cases, 0 violations. Must-fail variants: with no port
rule, 94,724 violations; with packing that ignores rays, 31,332. A
first version whose slots did not lean right missed the ray failure
entirely (0 violations, 20,000 cases); its grammar was widened before
the run above. Pedestal stems and labeled connectors remain for
P3-T03 and P3-T08.

### Second pass (independent reviewer, 2026-12-06)

The reviewer was told to find false statements. Each finding was checked
against the sources or the code before it was accepted; the scan and
text checks are named.

| # | Finding | Severity | Disposition |
|---|---|---|---|
| R2-1 | A port "under the word" cannot have a clear upward ray: the ray crosses the word's label or the divider beside it | major | Accepted (p. 103 shows the port at the line's right end). Port moved to the line's right end, the line lengthened until the ray clears; G3 checks subject relatives |
| R2-2 | A compound sentence's verb-to-verb connector crosses a relative clause of the upper clause; fork stacking cannot place connected clauses | major | Accepted. A lower clause is a pending attachment of the clause above; P8 folds into P3 |
| R2-3 | The shelf in real x fails with anchors at different depths | major | Accepted; reproduced (`depths.py`: 20,736 violations at 4,2,2,2 in real x, 0 in sheared u). Shelf and placement moved to sheared u |
| R2-4 | Band-keyed shelves misalign, and some Phase 2 placements are not band fits | major | Accepted. Shelf a separate member; tranche 2 lists every non-band placement with its rule and test |
| R2-5 | Strips inside extents make fits undefined; bounding them breaks P4 | major | Accepted. Rays held beside the extent, connector's own pair exempt, never bounded |
| R2-6 | Placement written in real coordinates; 3D/4 not whole | major | Accepted. Sheared columns, drops multiples of 4 |
| R2-7 | The pedestal stem crosses the raised fragment's own slants and hung clauses | major | Accepted. Stem ray reserved before the raised fragment's dependents |
| R2-8 | No rule lowers a phrase whose horizontal carries a pedestal | missing case | Accepted. The phrase's slant lengthens, computed inside the phrase |
| R2-9 | Two relative clauses on one antecedent cannot be drawn | major | Accepted; reproduced (same-anchor mode, all 442,368 fail). Refused until G1 |
| R2-10 | Labels on connectors not modeled | missing case | Accepted. Label at a fixed distance below the anchor, inside the reserved region; oracle extension before tranche 8 |
| R2-11 | An anchor inside an independent element has no stopping point | missing case | Accepted. Independent elements are stopping points |
| R2-12 | An adverb clause's port is not unique for compound verbs or clauses | missing case | Accepted. Merged segment for a compound predicate; compound clause refused until G1 |
| R2-13 | The pedestal rise depends on neighbors; slot width is not its extent | minor | Accepted. Rise against the slot's own content; packed by actual extent |
| R2-14 | The bent-text rule is undefined or unsafe at the edges | minor | Accepted. Graphemes, start offset counted, L grows for the first grapheme, one-grapheme words on the horizontal, corner-gap floor, gerunds covered, angle allowance kept |
| R2-15 | Free relatives are mislabeled as relative clauses | major (anti-goal) | Accepted. Refused by name |
| R2-16 | No bridge rule for omitted relatives, imperative "you" or bare "to" | missing case | Accepted. Omitted relatives refused; "(you)" from `Mood=Imp`; "(to)" for a bare `xcomp`. Changed on 2026-12-29: a bare `xcomp` leaves its slant empty |
| R2-17 | B3 misses participial and bare `xcomp`; "believe him to be" may be reading B | missing case | Partly accepted. Participial and bare forms added. The B worry is not borne out: HL 41.13 ("found the report to be true") and 41.15 ("saw the leaves stir") are objective complements, reading C (HL text checked) |
| R2-18 | `parataxis` mislabels parentheticals | minor | Accepted. Refused by name |
| R2-19 | Empty nodes carry their form in FORM or `CopyOf`, not the enhanced graph | minor | Accepted. FORM or `CopyOf`, else refused; inflection limitation recorded |
| R2-20 | UD English now uses `obl:unmarked` | minor | Confirmed (UD `obl:unmarked` page: it merges `obl:npmod` and `obl:tmod`, from release 2.15). All three mapped, and `nmod:unmarked` |
| R2-21 | The subject divider's drop may cross an anchor's ray | minor | Accepted. The anchor is the leftmost point whose ray clears the slot's own strokes |

Claims the reviewer tried and could not break: P1 for ports, B1, B2,
the hull argument with a single sheared shelf, the fork-conjunct and
appositive cases, and column-wise placement with the shelf in sheared
coordinates at any anchor depth.

### Open items

- **G1:** placing coordinated relative clauses. The print answers how they
  look (parallel connectors, p. 94 s. 3); the placing procedure is still
  to be written, with its own oracle (tranche 10).
- **G2:** the ray member and its comparison in every placement
  (tranche 2 designs it, with the list of non-band placements, R2-4 and
  R2-5).
- **Oracle extensions:** rays as fragment members and dividers or labels
  beside a port (before tranche 2 lands); pedestal stems (tranche 3);
  labeled connectors (before tranche 8).
- **G3:** whether R&K's subject and possessive connectors (HL 59.1, 60)
  end where p. 103's does (tranche 2's scan check).
- **P5 and P6:** minimality arguments, not yet checked.

### Decision

Approve with fixes. F-A to F-E and R2-1 to R2-21 are made in the text
above. The open items are each assigned to a tranche, and each is closed
by its test or oracle there, not by this document.

## Later

Carried from Phase 2's "Later", unchanged. Added: Reed and Kellogg's
notation policy ("x" for understood words, the complement before the
object), if the owner wants a faithful mode for golden comparisons.
