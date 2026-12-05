# Captured Stanza parses (P2-T06)

Real parser output for the bridge's tests, captured once by the
supervising session on 2026-12-04, outside the repository and the
sandbox (review record: `docs/dependency-intake.md`, "Tooling: Stanza
1.15.1").

- Parser: Stanza 1.15.1 (`pip install stanza==1.15.1`, Python 3.12),
  resources 1.15.0, English default package (`combined` models:
  tokenize, mwt, pos, lemma, depparse). Each file's first comment line
  names the version and the first 16 hex digits of the dependency
  parser model's SHA-256.
- Inputs: the `sentence` of every analysis in `docs/corpus/phase-2/`
  (C01 to C26, S01 to S05; files named by row), and ten named cases
  from the Phase 2 design, "The parser bridge" (N01 to N10):

| File | Sentence | What it exercises |
|---|---|---|
| N01 | Mr. Smith arrived. | a title (`nmod:desc`) and an abbreviation period |
| N02 | They scaled Mount Blanc—a daring feat. | a dash as a word separator; `flat`; `appos` |
| N03 | Mary's brother's car stopped. | nested possessives as range rows |
| N04 | The old men and women waited. | a determiner and an adjective on the first conjunct |
| N05 | We walked in the park and garden. | `case` before a coordination |
| N06 | The sun rose and the birds sang. | a compound sentence (two subjects), refused |
| N07 | Marie's cat slept. | a possessive split by a range row |
| N08 | Students study and recite grammar. | an object after coordinated verbs |
| N09 | She studies grammar and recites poems. | each verb with its own object |
| N10 | The bird doesn't sing. | a fused clitic (`does` + `n't`), refused |

- What was changed after capture: Stanza's own `# sent_id = 0` line was
  removed from each file, and the first two comment lines (generator and
  `sent_id`) were added. The word lines are as Stanza wrote them.
- Recapturing is a deliberate step: rerun with the same versions, or
  record new ones here and review every changed parse.
