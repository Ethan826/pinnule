# Pinnule: A Functional Sentence-Diagramming Engine

## Vision

Build a functional, compositional layout engine for generating traditional Reed–Kellogg sentence diagrams from a structured grammatical representation.

The central insight is that sentence diagramming is a recursive geometric problem. A grammatical structure can be transformed into a diagrammatic structure, which can in turn be folded into a measured, positioned collection of drawing primitives. The entire transformation should be pure.

The eventual result should be capable of rendering arbitrarily complex English sentences as faithful, legible, scalable Reed–Kellogg diagrams without manual positioning.

This is primarily a functional programming project, secondarily a grammar project, and potentially a useful educational tool.

## Scope

The core problem is **rendering grammatical structures, not parsing natural language**.

For the initial implementation, grammatical analyses will be supplied manually as structured data. Eventually, an LLM or conventional parser could produce that representation, subject to structural validation and human review.

The layout engine must not depend on an LLM, natural-language parser, browser, or particular rendering backend.

## Architectural principles

- Pure functions and immutable data throughout the core.
- Algebraic data types rather than loosely structured objects or class hierarchies.
- Make illegal states unrepresentable where practicable.
- Exhaustive pattern matching.
- Explicit error handling at system boundaries.
- Compositional abstractions with well-defined semantics and laws where applicable.
- Effects confined to the application boundary.
- Separate grammatical semantics from diagrammatic semantics, geometry, and serialization.
- No sentence-specific coordinates, rendering exceptions, or other ad hoc layout adjustments.
- Prefer established functional abstractions where they genuinely simplify the implementation, rather than introducing them for their own sake.

PureScript is a particularly attractive candidate for the implementation language. TypeScript with an appropriate functional ecosystem is also viable. Evaluate the choice against the actual needs of the project.

## Conceptual pipeline

```text
English sentence
      │
      │  Human or machine grammatical analysis
      ▼
Grammatical AST
      │
      │  Reed–Kellogg notation rules
      ▼
Diagram AST
      │
      │  Recursive measurement and layout
      ▼
Positioned drawing primitives
      │
      │  Serialization
      ▼
SVG / TikZ / other rendering targets
```

Each stage should have a distinct, well-defined representation. The geometry engine should not need to understand English grammar; the grammar model should not need to understand coordinates.

### 1. Grammatical AST

Develop a recursive, strongly typed representation of traditional English grammar suitable for Reed–Kellogg diagramming.

Distinguish grammatical categories from grammatical functions. A noun, infinitive, or subordinate clause may occupy a grammatical role normally occupied by another category.

The representation should accommodate, eventually:

- Independent and dependent clauses.
- Subjects and predicates.
- Transitive, intransitive, linking, ditransitive, and complex-transitive constructions.
- Direct and indirect objects.
- Subjective and objective complements.
- Adjectival and adverbial modifiers.
- Articles and determiners.
- Prepositional phrases.
- Coordinated structures at arbitrary levels.
- Appositives.
- Relative clauses.
- Infinitives, gerunds, and participles, including their own predicates, objects, complements, and modifiers.
- Interjections and nominatives of direct address.
- Ellipsis and understood grammatical elements.
- Internally structured compound nouns and proper names.
- Correlative conjunctions.

Avoid modeling grammatical categories as mutually exclusive when traditional grammar permits meaningful overlap.

The representation should preserve the original lexical material and, where useful, its source order and punctuation. Diagramming necessarily rearranges words spatially, but it should not silently omit or rewrite them.

Represent structural ambiguity by permitting alternative analyses, rather than forcing the renderer to resolve linguistic questions.

### 2. Diagram AST

Translate the grammatical AST into an abstract representation of Reed–Kellogg notation.

This intermediate language should express diagrammatic constructs such as:

- Horizontal baselines.
- Subject–predicate dividers.
- Object dividers.
- Complement dividers.
- Diagonal modifier branches.
- Nested modifiers.
- Prepositional branches and their horizontal continuations.
- Participial constructions.
- Pedestals supporting verbal phrases.
- Forked and joined baselines.
- Dotted conjunction lines.
- Relative-clause connections.
- Appositional annotations.

Diagram nodes should express structural relationships without absolute coordinates.

Treat Reed–Kellogg notation as a small graphical language in its own right, with reusable constructors and compositional semantics.

Research the actual historical and pedagogical conventions before formalizing the representation. Do not assume that an ordinary syntactic tree with diagonal edges constitutes a Reed–Kellogg diagram.

Where recognized conventions differ, document the chosen convention and consider whether alternatives belong in a configurable notation policy.

### 3. Layout algebra

The layout engine is the intellectual center of the project.

A recursively measured diagram fragment might expose:

```typescript
type Layout = {
  readonly bounds: Bounds
  readonly anchors: Anchors
  readonly primitives: readonly Primitive[]
}
```

This is illustrative, not a prescribed interface.

Anchors represent meaningful connection points, such as the entry and exit of a baseline, the origin of a modifier branch, or the attachment point of a pedestal.

Develop a small algebra of layout operations, potentially including:

- Translation.
- Horizontal composition.
- Vertical composition.
- Baseline alignment.
- Branch attachment.
- Pedestal construction.
- Forking and joining coordinated structures.
- Padding.
- Measurement.
- Bounding-region union.

Investigate which operations admit lawful `Semigroup` or `Monoid` instances. Do not assert associativity or identity laws merely because an operation resembles composition.

A bottom-up fold over the diagram AST should calculate the size and geometry of each subtree. A subsequent top-down placement pass may be appropriate, particularly if inherited constraints affect positioning.

Consider recursion schemes, annotated fixed points, or attribute grammars if they improve clarity.

The essential invariant is that any valid subtree should be independently measurable and composable into a larger diagram without knowledge of its eventual absolute position.

### 4. Collision avoidance and packing

Begin with conservative rectangular bounding boxes.

A straightforward implementation may produce substantial whitespace, particularly for deeply nested modifiers and coordinated phrases. That is acceptable initially.

Subsequent refinements might include:

- Per-interval upper and lower contours.
- Polygonal occupied regions.
- Compact packing of adjacent diagonal branches.
- Constraints on minimum distances between text and unrelated lines.
- Baseline extension based on the extent of attached subtrees.
- Alternative placement strategies for unusually wide or deep structures.

Prefer deterministic, compositional layout over a global force-directed or heuristic graph-layout engine.

A constraint solver may eventually be useful, but it should not be the starting point.

Distinguish intentional geometric intersections, such as grammatical junctions, from unintended overlaps.

### 5. Drawing primitives and rendering

The final geometric representation should consist of backend-independent primitives, for example:

- Line segments.
- Polylines.
- Dashed lines.
- Positioned and rotated text.
- Groups and transformations.

SVG should be the first rendering target because it is scalable, portable, inspectable, and easy to embed in a web interface.

TikZ would be a valuable second target for publication-quality diagrams and LaTeX integration.

Text measurement should be explicit. Either supply a pure measurement function as a dependency or measure text at the effectful boundary and pass the resulting metrics into the layout engine.

Use deterministic font metrics in tests. Avoid introducing a browser dependency into the core solely to measure text.

## Illustrative examples

The engine should progress through increasingly complex constructions.

```text
Birds fly.

The little birds fly swiftly.

John threw the ball.

John gave Mary the book.

John is a doctor.

They elected John president.

I authorized him to disclose the information.

The man who lives next door gave me a book.

I want to read and understand the book that
Mary gave me.
```

These examples should become fixtures representing grammatical analyses and expected diagrams.

A phrase such as:

```text
my private family papers pertaining to my ancestry
```

should not be rendered as an indivisible label. The renderer should express the grammatical relationships among its individual words, including modifiers of modifiers.

Similarly:

```text
Disputed Northern Boundary Survey
```

should retain its internal grammatical structure under the supplied analysis rather than being automatically treated as an opaque proper name.

## Stress-test sentence

The following exceptionally unwieldy records-release authorization, a stylized stand-in for the real document that inspired this project, keeps that document's grammatical structure. It should eventually serve as an integration test:

> I, Edmund Whitaker, permit The Royal and Imperial Maritime Historical Society Special Collections Committee (“Committee”), archivist, research librarian, other historical records custodian, or museum collections specialist, that holds any of my donated materials to furnish to Royal & Imperial, any of its subsidiaries, or delegates, without qualification, any extracts from my private family papers pertaining to my ancestry, or correspondence concerning any domestic, or foreign expedition, except personal diary entries, or correspondence concerning ship or cargo salvage, or the Disputed Northern Boundary Survey (DNBS), DNBS-Related Litigation (DRL) and/or inventories of artifacts from the DNBS Flagship (Halcyon).

This sentence contains only two finite verbs, despite its length. Its complexity arises largely from coordination, recursive modification, verbal phrases, apposition, and a relative clause.

It is an excellent test of:

- Arbitrarily deep modifier nesting.
- Large compound grammatical constituents.
- Infinitival constructions.
- Appositives attached to pronouns and proper names.
- Relative clauses attached to compound constituents.
- Coordinated modifiers within compound nouns.
- Prepositional phrases whose objects have substantial internal structure.
- The interaction of multiple large subtrees in a single diagram.

The sentence is poorly punctuated and admits multiple defensible analyses, particularly in its final exception clause. Do not treat any one analysis as unambiguously correct. Explicitly document the analysis encoded in the fixture.

A successful rendering should be one continuous, zoomable diagram accounting for the entire sentence, not a collection of disconnected diagrams or opaque multiword labels.

## Testing strategy

Use several complementary forms of testing.

### Unit tests

Test geometric operations, notation constructors, grammatical transformations, and individual layout combinators.

### Property-based tests

Test properties such as:

- Translation preserves dimensions and relative geometry.
- Translating by the zero vector is the identity.
- Successive translations compose by vector addition.
- Reported bounds contain all drawing primitives.
- Attachment points coincide after composition.
- Layout is deterministic.
- Composition preserves the primitives of its constituents, except for explicitly defined transformations.
- Unrelated occupied regions do not overlap.
- Every lexical item is accounted for in the final diagram.
- Valid generated ASTs render without failure.
- Any claimed algebraic instances satisfy their laws.

Generate recursive grammatical and diagrammatic structures with controlled depth.

### Golden tests

Maintain a corpus of canonical Reed–Kellogg diagrams covering the supported notation.

Compare normalized SVG, geometric representations, or rendered images as appropriate.

The corpus should be based on authoritative examples rather than solely on diagrams generated by the implementation itself. Otherwise, golden tests will merely preserve mistakes.

## Development sequence

### Phase 0: Research and design

- Establish a reliable reference corpus for Reed–Kellogg notation.
- Identify the fundamental graphical constructs.
- Explore the grammatical and diagrammatic ADTs.
- Evaluate implementation language and libraries.
- Identify geometric invariants and likely compositional abstractions.
- Document significant architectural decisions.

### Phase 1: Minimal vertical slice

Implement enough of the complete pipeline to render simple subject–predicate sentences, direct objects, and elementary modifiers to SVG.

Include tests from the beginning.

Do not attempt comprehensive grammar coverage before validating the layout architecture.

### Phase 2: Recursive composition

Support nested modifiers, prepositional phrases, compound structures, appositives, and increasingly complex nominal phrases.

Establish that layout remains compositional across arbitrary nesting.

### Phase 3: Clauses and verbals

Support subordinate clauses, relative clauses, complements, infinitives, participles, gerunds, and their associated notation.

### Phase 4: Robustness and typography

Improve collision avoidance, packing, font measurement, spacing, and visual fidelity.

Render the records-release authorization stress test.

### Phase 5: Optional application layer

Once the core is mature, consider:

- A browser-based editor and viewer.
- A human-readable grammatical DSL.
- JSON interchange and runtime validation.
- LLM-assisted grammatical analysis.
- Interactive correction of ambiguous analyses.
- Alternative grammatical parses of the same sentence.
- SVG and TikZ export.
- Educational exercises and annotated diagrams.

These are extensions, not prerequisites.

## LLM integration

A particularly promising application is to let an LLM handle the linguistic analysis while a deterministic functional engine handles the rendering.

```text
Natural-language sentence
          │
          ▼
LLM-generated grammatical representation
          │
          ▼
Structural decoding and validation
          │
          ▼
Pure diagramming engine
          │
          ▼
Reed–Kellogg diagram
```

The LLM must not generate coordinates or drawing instructions.

Structural validation cannot establish the linguistic correctness of an analysis. Preserve the distinction between a well-formed representation and a correct grammatical interpretation.

The grammatical representation should be sufficiently expressive and readable that a human can inspect and correct it.

### The analysis skill

Pinnule ships an agent skill that teaches a language model to encode an English sentence in Pinnule's grammatical representation. It covers:

- The analysis procedure of traditional grammar: find the finite verbs and their clauses, then subjects, predicates, objects and complements, then modifiers, working outward.
- The representation itself, construct by construct, using the project's documented conventions.
- How to mark understood elements, ellipsis and genuine ambiguity, and when to supply alternative analyses instead of choosing one.
- How to check an encoding with Pinnule's own decoder and validator, and the limit of that check: a well-formed analysis is not necessarily a correct one.
- Worked examples, from simple sentences to the stress test.

Every example in the skill must decode, validate and render, and a gate checks this, so the skill cannot drift from the format. The first version ships with Phase 1, covering that slice's constructs, and the skill grows with each phase, covering exactly the constructs the engine supports. It comes from the same design work as the representation: a format a language model can write reliably is a requirement on the grammatical AST, not something added afterwards.

## Non-goals

- Building a general-purpose English parser in the initial implementation.
- Replacing traditional grammar with modern dependency or constituency grammar.
- Producing generic syntactic trees instead of Reed–Kellogg diagrams.
- Using an LLM as a layout engine.
- Building application infrastructure before establishing the core abstractions.
- Supporting every obscure grammatical construction in the first release.
- Introducing frameworks or dependencies without a demonstrated need.

## Instructions for the implementing agent

Treat this document as a statement of intent, not an exhaustive specification.

Research the notation, inspect the repository and available project skills, and develop a principled implementation plan before committing to architectural details.

The ADTs, layout interfaces, language choices, and development phases above are provisional. Challenge them where a better functional abstraction or more faithful interpretation of Reed–Kellogg notation warrants doing so.

Favor small, testable vertical slices over speculative infrastructure. The architecture should emerge from the need to compose real diagrams.

The project's defining technical achievement should be a **pure, recursive, compositional layout engine for a historically established graphical grammar**, not merely a tool that happens to draw sentences.

The ultimate acceptance test is that the engine can render the records-release authorization sentence without special-casing it, manually positioning any of its components, or compromising the grammatical structure encoded in its AST.