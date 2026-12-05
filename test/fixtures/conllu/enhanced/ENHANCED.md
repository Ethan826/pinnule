# Hand-written enhanced edges (P2-T06b)

Each file copies a Stanza capture and writes its DEPS column by hand (each
word's basic edge, plus the enhanced edges named here); `expected/` holds
each outcome, derived before implementation as the captures' were.

| File | From | Enhanced edges | Outcome |
|---|---|---|---|
| E01 | N04 | "old" to "men" and "women" | one reading, "old" shared; "The" stays with "men" |
| E02 | N08 | "grammar" to "study" and "recite" | one reading, the shared object |
| E03 | S05 | "king's", "brave", "ancient" and "of the realm" to both conjuncts | one reading: the S05 reference except that "the" stays with "port" (determiners are never read from enhanced edges) |
| E04 | S01 | "Anxious" to "wives" and "sisters" only | refused: partial-sharing at 1 |
| E05 | N08 | a complete graph: "Students" to both verbs, "grammar" to "recite" only | one reading, "grammar" is "recite"'s own |
| E06 | N04 | "old" with the malformed entry `3:amod\|x` | refused: malformed-deps at 2 |
| E07 | N04 | edges on every row but "waited", which has `_` | refused: incomplete-enhanced at 6 |
