# Expected outcomes of the captured parses (P2-T06)

Each `expected/<id>.json` is either a JSON v2 analysis document (one
alternative) or `{ "refusal": { "code", "culprit", "says" } }`. The
supervising session derived them on 2026-12-04, before implementation,
from the mapping rules in the P2-T06 task file, by a converter of its own
outside the repository, and checked each analysis against the corpus
reference. The owner approved them with the task file. Changing one is a
ruling change.

| File | Outcome | Why it differs or what it shows |
|---|---|---|
| C01 | the reference analysis |  |
| C02 | the reference analysis |  |
| C03 | a parse-faithful alternate | Stanza attaches "still" to the verb; the reference has it on "more". |
| C04 | the reference analysis |  |
| C05 | the reference analysis |  |
| C06 | the reference analysis |  |
| C07 | the reference analysis |  |
| C08 | a parse-faithful alternate | Proper-noun compound "Suspension Bridge" is one name, and UD cannot tell an adverb on a preposition from one on a phrase, so "just" modifies the phrase; the reference has an attributive noun and "just" on "below". |
| C09 | the reference analysis |  |
| C10 | the reference analysis |  |
| C11 | refused: coordination at 3 |  |
| C12 | refused: coordination at 4 |  |
| C13 | refused: coordination at 5 |  |
| C14 | refused: coordination at 13 |  |
| C15 | refused: coordination at 13 |  |
| C16 | refused: coordination at 6 |  |
| C17 | refused: coordination at 2 |  |
| C18 | refused: coordination at 5 |  |
| C19 | refused: coordination at 4 |  |
| C20 | the reference analysis |  |
| C21 | the reference analysis |  |
| C22 | the reference analysis |  |
| C23 | refused: coordination at 12 |  |
| C24 | the reference analysis |  |
| C25 | the reference analysis |  |
| C26 | the reference analysis |  |
| N01 | an analysis (no reference) | A title (nmod:desc) joins the name; the label keeps its period. |
| N02 | an analysis (no reference) | Split at the dash; Stanza makes "a daring feat" an appositive of "Mount Blanc" (R&K read it as an appositive to the sentence, HL 33.8, not drawn). |
| N03 | an analysis (no reference) | Nested possessives from range rows; Stanza attaches the second "'s" to "Mary", which the range absorbs. |
| N04 | refused: coordination at 4 |  |
| N05 | refused: coordination at 6 |  |
| N06 | refused: coordination at 4 |  |
| N07 | an analysis (no reference) | One possessive word from a range row. |
| N08 | refused: coordination at 3 |  |
| N09 | refused: coordination at 4 |  |
| N10 | refused: fused-clitic at 3-4 | "doesn't" joins "does" (aux) and "n't" (advmod), a fused clitic. |
| S01 | refused: coordination at 4 |  |
| S02 | refused: coordination at 6 |  |
| S03 | refused: coordination at 6 |  |
| S04 | refused: coordination at 4 |  |
| S05 | refused: coordination at 6 |  |
