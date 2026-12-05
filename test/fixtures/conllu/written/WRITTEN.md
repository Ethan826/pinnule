# Hand-written CoNLL-U fixtures (P2-T06 ruling 5, P2-T06b)

Each `<id>.conllu` has its expected outcome beside it in `<id>.json`,
written before the code: a JSON v2 analysis document; a refusal
(`{ "refusal": { "code", "culprit", "says" } }`, where the test requires
the code and culprit to match and the message to contain `says`); the
decoder's failures in line order (`{ "undecodable": [ { "line", "field" }
] }`); or `{ "decodesAs": "normal-clean" }`, a normalization that must
decode exactly as the clean file does.

| Fixture | What it covers |
|---|---|
| empty-node-blank, empty-node-form | an empty node with FORM `_`, and one with a FORM |
| range-clitic | a two-member range row that is not a possessive ("She's") |
| clearnlp | spaCy-style ClearNLP labels (`dobj`, `ROOT`) |
| two-sentences | a blank line followed by more word lines |
| text-mismatch | a `# text` the FORMs do not reproduce |
| normal-clean, normal-bom, normal-trailing | the clean file, a byte-order mark, trailing blank lines |
| fail-id-order, fail-range-place, fail-range-missing, fail-range-reversed, fail-empty-field, fail-head-not-id, fail-self-head, fail-cycle, fail-unreachable, fail-no-root, fail-columns, fail-no-text, fail-two-texts | each decoder failure of ruling 1 |
| det-poss, flat-name | `det:poss` and `flat:name`, which Stanza did not emit |
| obl-tmod | an unknown subtype, refused by name, not read as `obl` |
| repeated, mr-twice, inner-apostrophe | repeated words, "Mr" and "Mr." in one sentence, and "O'Brien's", aligned by position |
| several-roots, copula, punctuation, split-word | refusals the captures do not show |
| two-faults | an unread relation (`xcomp`, word 3) before a compound sentence (word 6): the compound sentence is reported, as P2-T06b ruling 3 orders it first (rewritten for P2-T06b, whose ruling 3 drops P2-T06's `coordination` refusal, the fault this fixture held before) |
| conj-nested, conj-phrase-mixed, conj-role, conj-possessive, conj-appositive, conj-correlative, conj-second-cc | each refusal of P2-T06b ruling 1, at its word: a coordination nested in a later conjunct, a later phrase conjunct with no preposition beside one with its own, a later conjunct that cannot take the first's role, a coordination inside a possessive, a compound appositive on a conjunct, a correlative on coordinated modifiers, and a second `cc` on one conjunct (P2-T06b) |
| conj-verb-subject, conj-verb-adjective | a later conjunct tagged `VERB` among subjects and among adjectives: a verb there would be a clause (Phase 3), so it cannot take the first conjunct's role and is refused at itself (P2-T06b review 1 F3) |
| fail-tab-row | a last row of nine tabs: a row, each field refused at its line, not a blank line (review F1) |
| normal-leading, trailing-comment | blank lines before the sentence, and a comment after a blank line after it, both ignored (review F1, F6) |
| punct-untagged, punct-object | punctuation is the relation `punct`, not the tag `PUNCT`: a period tagged `_` is dropped, and one tagged `PUNCT` as an object is read as a word (review F3) |
| punctuation-across | punctuation across a dash ("—-") that keeps a hyphen, refused as punctuation at that token (review F5) |

The fixture `fail-tab-row` was written with `printf`, since the editor
that wrote the others drops a line of tabs alone.

Windows line endings, alone and together with a byte-order mark and
trailing blank lines, are built from `normal-clean.conllu` by the test
(`Test.Features.FromDependencies`), since a carriage return could not be
written into a file in the session that wrote these.
