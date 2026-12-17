# 0002: Default notation for objective complements and understood words

Date: 2026-11-30. Status: accepted by the owner.

## Context

The notation reference (`docs/research/2026-11-30-notation-reference.md`,
sections 2.5 and 2.20) found two places where Reed and Kellogg's own
diagrams differ from later practice, and left the default to the owner.

- **Objective complement.** Reed and Kellogg put the complement before the
  object, behind a slant that rests on the baseline and leans toward the
  object: `They | made / queen | Victoria` (Higher Lessons, Lesson 31).
  Moutoux records "a newer manner of diagramming" that puts the object
  first and the complement after it, behind a backslash leaning back
  toward the object: `They | made | Victoria \ queen`.
- **Understood words.** Reed and Kellogg write "x" where an understood
  word stands (`x | Suffer`). Moutoux allows "x" or the word in
  parentheses, `(you) | Suffer`.

## Decision

The default notation uses the newer form for both:

- The objective complement follows the direct object, behind a backslash.
  G2b sets its rise at 0.84 tall letters from the line’s upper edge. The
  tick follows the exact slope (48, 55, 73) and ends at the nearest whole
  step. See [print proportions](../research/2026-12-16-print-proportions.md).
- An understood word is written as itself in parentheses, such as `(you)`
  or `(do)`, for every understood element, not only the imperative
  subject.

## Consequences

- The grammatical AST records each understood word itself, so either
  rendering can be produced from the same analysis.
- Both objective-complement forms come from one diagram construct. Only
  the order on the baseline and the slant of the divider differ.
- Reed and Kellogg's forms are a second notation policy, not removed. The
  golden corpus is drawn from Reed and Kellogg's books and their 1889 Key,
  so a golden test that reproduces one of their diagrams renders under
  that policy and names it. Tests of the default use diagrams drawn to the
  newer conventions, and those diagrams need a source of their own
  (Moutoux, or another documented one), not output of this engine.
- The analysis skill teaches the default notation's conventions.
