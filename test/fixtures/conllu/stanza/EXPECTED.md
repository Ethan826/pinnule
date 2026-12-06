# Expected outcomes of the captured parses (P2-T06, P2-T06b)

Each `expected/<id>.json` is either a JSON v2 analysis document or
`{ "refusal": { "code", "culprit", "says" } }` (tests compare the code and
the culprit). The supervising session derived them before implementation
from the mapping rules in the task files, by a converter of its own outside
the repository, and checked each analysis against the corpus reference.
The outcomes without coordination were fixed for P2-T06 (2026-12-04); the
coordination outcomes for P2-T06b (2026-12-05), under the owner's rulings
of that day. The owner approved them with the task files; changing one is
a ruling change. Readings are in the task file's order.

| File | Outcome | Why it differs, or what it shows |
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
| C11 | the reference analysis | "Both", tagged det by Stanza, is the correlative (owner, 2026-12-05). |
| C12 | the reference analysis |  |
| C13 | the reference analysis |  |
| C14 | the reference analysis |  |
| C15 | a parse-faithful alternate | Stanza makes "in other parts" a conjunct of "period" with its own preposition: two coordinated phrases on "used"; the reference coordinates the two "in" phrases. |
| C16 | 2 readings, the reference is reading 1 | Two readings: "of hinges" is "kinds"' own or shared; the reference is the first. |
| C17 | 2 readings, the reference is reading 2 | Two readings: "grammar and arithmetic" is "recite"'s own or the shared object; the reference is the second. |
| C18 | 4 readings, the reference is reading 1 | Four readings: "the same side" and "toward us" each "keeps"' own or shared; the reference is the first. |
| C19 | 2 readings, parse-faithful | Two readings: "beyond the reach of art" is "figure"'s own or shared; "Every" stays with "stalk" (a determiner stays with the conjunct it precedes), where the reference shares it. |
| C20 | the reference analysis |  |
| C21 | the reference analysis |  |
| C22 | the reference analysis |  |
| C23 | 2 readings, parse-faithful | Stanza coordinates "brain, blood, and breath" with "wicks" (no appositive); two readings, "three" own or shared. |
| C24 | the reference analysis |  |
| C25 | the reference analysis |  |
| C26 | the reference analysis |  |
| N01 | 1 reading (no reference) | A title (nmod:desc) joins the name; the label keeps its period. |
| N02 | 1 reading (no reference) | Split at the dash; Stanza makes "a daring feat" an appositive of "Mount Blanc" (R&K read it as an appositive to the sentence, HL 33.8, not drawn). |
| N03 | 1 reading (no reference) | Nested possessives from range rows; Stanza attaches the second "'s" to "Mary", which the range absorbs. |
| N04 | 2 readings (no reference) | Two readings: "old" is "men"'s own or shared; "The" stays with "men". |
| N05 | 1 reading (no reference) | "in" lifts to one phrase over "park and garden". |
| N06 | refused: compound-sentence at 7 | A compound sentence (each verb with its own subject), Phase 3. |
| N07 | 1 reading (no reference) | One possessive word from a range row. |
| N08 | 2 readings (no reference) | Two readings: "grammar" is "recite"'s own or the shared object (plan pin). |
| N09 | 1 reading (no reference) | One reading: "grammar" lies between the conjuncts, so it is "studies"' own. |
| N10 | refused: fused-clitic at 3-4 | "doesn't" joins "does" (aux) and "n't" (advmod), a fused clitic. |
| S01 | 2 readings, the reference is reading 2 | Two readings: "Anxious" is "wives"' own or shared; the reference is the second. |
| S02 | a parse-faithful alternate | Stanza tags "United" as a verb with amod, so it is an adjective; the reference has the name "United States" (revised 2026-12-06, after the skill run). |
| S03 | 2 readings, the reference is reading 2 | Two readings: "On Sundays" is "rested"'s own or shared; the reference is the second. |
| S04 | the reference analysis |  |
| S05 | refused: too-many-readings at 18 | Four ambiguous dependents ("king's", "brave", "ancient", "of the realm") make 16 readings, past the cap of four. E03 is the same sentence with enhanced edges. |
