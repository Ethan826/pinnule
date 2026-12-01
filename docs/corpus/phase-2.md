# Phase 2 acceptance corpus

Status: approved by the owner, 2026-12-01. Owner decision 5 of
`docs/plans/2026-12-01-phase-2-design.md`: a sample of about 25 to 40
sentences from Reed and Kellogg's *Higher Lessons in English* (1896,
public domain), Lessons 14 to 33, with named supplemental fixtures where
those lessons have no sentence for a construct. The owner approves this
file; each tranche takes its rows from it.

Wording below is from Project Gutenberg eBook #7188 (the 1896 revised
edition), except where the scan shows otherwise: the transcription writes
the printed em dash as "--", which `validate` would not split, so C23
uses the em dash as printed. Sources are cited as *lesson.sentence*, e.g. 17.8 is Lesson 17,
sentence 8. Scan pages follow the notation reference's mapping (HL scan
`higherlessonsine00alonrich`, page N = printed page + 15).

**Scan check.** Before each tranche's task file, the supervising session
checks each of that tranche's sentences against the scan: the wording,
and Reed and Kellogg's printed diagram where one exists (in the lesson
or in the 1889 *Key*), against the reference analysis (owner decision
6a). Every row below is "pending" until then; the task file records the
result and the page.

Scan checks done:

- C01 to C04 (2026-12-01): HL p. 28 (scan n43). Wording matches all four.
  C01 has a printed diagram: "very" on a parallel slant hanging from a
  short leg that leaves "quietly"'s slant to the left; Key p. 68,
  sentence 15 ("extremely well", scan n77), draws the same. This
  corrects notation reference 2.7, which said the offset was to the
  right. C02 to C04 have no printed diagram in HL; the reference
  analyses follow C01's construct.
- C05 to C09 (2026-12-01): HL p. 32 (scan n47) for C05, p. 33 (scan n48)
  for C06 to C09. Wording matches all five. Printed diagrams:
  - C05: each phrase hangs on a slant carrying the preposition, from the
    word it modifies ("of" under "pitch", "upon" under "depends"); the
    object stands on a horizontal leaving the slant's foot to the right;
    the slant runs on a little below that horizontal; the object's own
    modifiers and phrases hang under the horizontal ("of vibration" under
    "rapidity"), so phrases nest.
  - C07 ("only in the atmosphere", printed beside sentence 8): "only",
    modifying the whole phrase, hangs below the junction of the
    preposition's slant and the phrase's horizontal, on a slant parallel
    to the preposition's, joined to the horizontal by a short leg.
  - C08 ("just below the Falls"): "just", modifying the preposition
    alone, hangs from the preposition's slant exactly as a modifier of a
    modifier does (2.7: parallel slant, leg to the left).
  - C08's "Suspension Bridge" and "Niagara river" have no printed
    diagram; the reference analysis treats "Suspension" and "Niagara" as
    attributive nouns (as HL Lesson 12 treats "November"), since names
    as one label arrive in P2-T05.

## Sentences

| ID | Source | Sentence | Constructs | Tranche |
|---|---|---|---|---|
| C01 | HL 14.1 | The leaves fall very quietly. | adverb modifying an adverb | P2-T02 |
| C02 | HL 14.8 | A highly enjoyable entertainment was provided. | adverb modifying an adjective | P2-T02 |
| C03 | HL 14.12 | We now travel still more rapidly. | three levels: "still" on "more" on "rapidly" | P2-T02 |
| C04 | HL 14.6 | The timely suggestion was very kindly received. | modified adverb inside a multiword verb | P2-T02 |
| C05 | HL 17.1 | The pitch of the musical note depends upon the rapidity of vibration. | phrases on a noun and on the verb; nested phrase | P2-T03 |
| C06 | HL 17.5 | The breezy morning died into silent noon. | a phrase on the verb | P2-T03 |
| C07 | HL 17.8 | Genius can breathe freely only in the atmosphere of freedom. | "only" modifying the whole phrase; nested phrase | P2-T03 |
| C08 | HL 17.9 | The Suspension Bridge is stretched across the Niagara river just below the Falls. | "just" modifying the preposition; two phrases on the verb | P2-T03 |
| C09 | HL 17.12 | The first astronomical observatory in Europe was erected at Seville by the Saracens. | phrase on the subject; two phrases on the verb | P2-T03 |
| C10 | HL 17.14 | The body of the great Napoleon was carried back from St. Helena to France. | adverb and two phrases on the verb; name as an object ("St. Helena", so with names) | P2-T05 |
| C11 | HL 20.16 | Both friend and foe applauded. | correlative; compound subject | P2-T04 |
| C12 | HL 20.3 | The mental, moral, and muscular powers are improved by use. | coordinated adjectives with an understood joiner; shared article | P2-T04 |
| C13 | HL 20.13 | Some men sin deliberately and presumptuously. | coordinated adverbs | P2-T04 |
| C14 | HL 20.4 | The hero of the Book of Job came from a strange land and of a strange parentage. | coordinated phrases (dotted line between slants) | P2-T04 |
| C15 | HL 20.12 | A sort of gunpowder was used at an early period in China and in other parts of Asia. | coordinated phrases; nested phrase | P2-T04 |
| C16 | HL 20.7 | All forms of the lever and all the principal kinds of hinges are found in the body. | compound subject, each conjunct with its own modifiers | P2-T04 |
| C17 | HL 28.15 | James and John study and recite grammar and arithmetic. | compound subject, predicate and object; shared object (rejoin) | P2-T04 |
| C18 | HL 28.9 | The moon revolves, and keeps the same side toward us. | compound predicate, one part with its own object (no rejoin) | P2-T04 |
| C19 | HL 28.12 | Every stalk, bud, flower, and seed displays a figure, a proportion, a harmony, beyond the reach of art. | shared modifier on a compound subject; compound object with understood joiners | P2-T04 |
| C20 | HL 33.1 | Elizabeth's favorite, Raleigh, was beheaded by James I. | possessive; appositive; name | P2-T05 |
| C21 | HL 33.3 | St. Paul, the apostle, was beheaded in the reign of Nero. | appositive with its own modifier; names | P2-T05 |
| C22 | HL 33.14 | John, the beloved disciple, lay on his Master's breast. | appositive; nested possessive ("his" on "Master's") | P2-T05 |
| C23 | HL 33.10 | The lamp of a man's life has three wicks—brain, blood, and breath. | compound appositive; possessive inside a phrase | P2-T05 |
| C24 | HL 33.4 | A fool's bolt is soon shot. | nested possessive ("A" on "fool's") | P2-T05 |
| C25 | HL 33.2 | The best features of King James's translation of the Bible are derived from Tyndale's version. | possessive name; nested phrases | P2-T05 |
| C26 | HL 14.2 | The old, historic Charter Oak was blown down. | name as subject; two adjectives | P2-T05 |

## Supplemental fixtures

Each fills a coverage row the lessons leave empty in a Phase 2 form, and
says where it comes from.

| ID | Sentence | Fills | Source |
|---|---|---|---|
| S01 | Anxious wives, sisters, and mothers wait for the news. | shared modifier on a compound subject with an understood joiner | HL 20.1 without its interjection "Ah!" (Phase 3) |
| S02 | Cotton grows in Egypt, India, and the United States. | compound object of a preposition | phrase from *Graded Lessons* Lesson 46 ("in Egypt, India, and the United States"); sentence invented |
| S03 | On Sundays the villagers rested and prayed. | modifier shared by a compound predicate | invented; HL 20.2 has the construction but also a shared auxiliary ("may"), which the AST does not represent |
| S04 | James studies grammar and recites poems. | compound predicate, each part with its own object (contrast with C17) | the design's worked example |

## Coverage

| Construct (design) | Rows |
|---|---|
| Adverb modifying an adjective | C02 |
| Adverb modifying an adverb, two and three levels | C01, C03 |
| Modified adverb inside a multiword verb | C04 |
| Phrase on a noun | C05, C09 |
| Phrase on a verb | C05, C06, C08, C09, C10 |
| Nested phrase | C05, C07, C15, C25 |
| Adverb modifying the whole phrase | C07 |
| Adverb modifying the preposition | C08 |
| Compound subject | C11, C16, C17, C19, S01 |
| Compound predicate with a shared object (rejoin) | C17 |
| Compound predicate with own objects (no rejoin) | C18, S04 |
| Compound direct object | C17, C19 |
| Compound object of a preposition | S02 |
| Coordinated adjectives | C12 |
| Coordinated adverbs | C13 |
| Coordinated phrases | C14, C15 |
| Shared modifier on a compound subject | C19, S01 |
| Shared modifier on a compound predicate | S03 |
| Correlative | C11 |
| Understood joiner, drawn "(and)" | C12, C19, S01, S02 |
| Appositive, simple | C20, C21, C22 |
| Appositive, compound | C23 |
| Possessive, simple | C20, C23, C25 |
| Possessive, nested | C22, C24 |
| Name (one label) | C10, C20, C21, C25, C26 |
| All of Phase 2 in one sentence (Review Focus 1) | C19, and a mixed golden case built in P2-T05 |

## Considered and left out

From the same lessons, with the reason, so later phases can pick them
up:

- Interjections and the nominative of address: 20.1 ("Ah!"), 20.9,
  20.11 (Phase 3).
- Subjective and objective complements: Lessons 29 to 32, 33.5, 33.6
  (Phase 3).
- A shared auxiliary across a compound predicate: 20.2 ("may advise,
  exhort, ..."), 20.14 ("did not and could not exist").
- A compound whose conjuncts are themselves compounds: 28.10 ("bread and
  butter, beef and bacon, pies and puddings"); the AST's conjuncts are
  not compounds.
- A modifier shared across the objects of different predicate parts:
  28.14 ("... and banished the confessor, of the king").
- Introductory words for appositives ("or", "namely", "as"): 33.7, 33.12,
  33.13 (notation reference 2.17; not in the design).
- An appositive to a whole sentence: 33.8.
- Inverted order and expletives with complex verbs: 20.6, 20.8, 20.10;
  possible later, but each needs a scan check of R&K's reading first.

## Open items

- **A second correlative diagram** (notation reference, open question 4).
  The only correlative with a diagram in *Higher Lessons* is 20.16; the
  others in the book (Lesson 90 and later) are usage exercises without
  diagrams. Search the *Key* scans before P2-T04; if none is found,
  P2-T04's task file records that the geometry rests on one scan.
- **C19's last phrase.** "beyond the reach of art" may modify "displays"
  or the compound object; the scan check takes Reed and Kellogg's reading
  from the *Key* if it has this sentence, else the corpus records both as
  alternatives.
