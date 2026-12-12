---
name: pinnule-analysis
description: Encode an English sentence as a Pinnule analysis, the JSON from which Pinnule draws a Reed-Kellogg sentence diagram. Use when asked to analyze, encode or diagram a sentence for Pinnule, or to write, check or fix a Pinnule analysis file.
---

# Encoding a sentence for Pinnule

Pinnule draws Reed–Kellogg sentence diagrams. It does not parse English.
You do the grammar: you write the sentence's analysis as JSON, and Pinnule
checks that the analysis is complete and draws it.

This skill covers what Pinnule can draw today: a simple sentence with a
subject, a verb of one or more words, an optional direct object, the
words that modify the subject, the verb or the object, adverbs that
modify an adjective or another adverb (*very quietly*, *highly
enjoyable*, *still more rapidly*), prepositional phrases, nested and
modified (*of the musical note*, *upon the rapidity of vibration*, *only
in the atmosphere*, *just below the Falls*), and compound parts: a
compound subject, predicate or object, or a phrase with a compound object
(*James and John study and recite grammar and arithmetic*, *in Egypt and
India*), with written or understood conjunctions, a correlative (*both …
and*) and modifiers the whole compound shares; and modifiers joined side
by side (*the mental, moral, and muscular powers*, *deliberately and
presumptuously*, *from a strange land and of a strange parentage*); names
of several words (*St. Paul*), possessives (*his Master's breast*),
appositives (*John, the beloved disciple,*), and relative clauses whose
relative pronoun is written or understood (*the boy who found the key*,
*the cake she baked*), or that *whose*, *where* or *when* introduces
(*the woman whose dog barked*, *the house where we lived*).

- [format.md](format.md) gives the JSON format field by field and each
  category in plain words.
- [examples.md](examples.md) works through one example of each construct.

## First, decide whether Pinnule can draw the sentence

Pinnule can draw a sentence only if every word in it is one of these:

- the subject's main word, a noun or a pronoun, or a name of several
  words (*St. Paul*, *Charter Oak*), written as one head;
- a word of the verb, including helping verbs such as *is*, *has*, *will*
  and *can*;
- the direct object's main word, a noun, a pronoun or a name;
- a complement: after a verb that links the subject to a word describing
  or renaming it (*is*, *seems*, *becomes*, *looks*, *grew*), that word, a
  noun phrase or an adjective (*calm* in *The lake is calm*, *a doctor*
  in *became a doctor*), the subjective complement; after a direct
  object, a word that completes the verb and describes or renames the
  object (*captain* in *made him captain*, *green* in *painted the door
  green*), the objective complement; either may be several joined by
  conjunctions (*long and dusty*), and two joined verbs may share one
  (*looked and smelled fresh*);
- an article (*a*, *an*, *the*), an adjective or a noun that describes the
  subject's or the object's main word, including each word of a name
  that describes it (*Hudson* and *River* in *the Hudson River
  steamers*, written as two such nouns);
- a possessive (*Elizabeth's*, *his*, *King James's*) that describes a
  noun, and the articles, adjectives, nouns and possessives that describe
  the possessive in turn (*A* in *A fool's bolt*, *his* in *his Master's
  breast*);
- an appositive: a noun phrase set off by commas that names the noun
  before it again (*the beloved disciple* in *John, the beloved disciple,
  lay*), with its own modifiers, after a subject, an object, a phrase's
  object or one part of a compound; or several such noun phrases joined
  by conjunctions (*three wicks—brain, blood, and breath*), after a
  subject, an object or a phrase's object;
- an adverb that describes the verb;
- an adverb that describes one of those adjectives or adverbs, or another
  such adverb, to any depth: *very* in *very quietly*, *still* in *still
  more rapidly*;
- a prepositional phrase that describes the subject's or the object's
  main word, or the verb: the preposition (*of*, *in*, *upon*), its
  object, a noun or a pronoun, and the words that describe that object,
  which may be phrases in turn (*of vibration* in *upon the rapidity of
  vibration*);
- an adverb that describes a whole phrase (*only* in *only in the
  atmosphere*) or its preposition alone (*just* in *just below the
  Falls*);
- a conjunction that joins the parts of a compound subject, predicate or
  object, or of a phrase's compound object (*and* in *cats and dogs*,
  *sing and dance*, *in Egypt and India*), and the first word of a
  correlative pair (*Both* in *Both friend and foe*). Each such part may
  have its own modifiers, and modifiers may describe the whole compound
  (*Anxious* in *Anxious wives, sisters, and mothers*);
- a conjunction that joins two or more modifiers of one word: adjectives,
  attributive nouns or phrases of a noun, adverbs or phrases of the verb
  (*and* in *the mental, moral, and muscular powers*, *deliberately and
  presumptuously*, *from a strange land and of a strange parentage*). An
  article is never one of the joined words, and joined modifiers have no
  correlative (*both … and*) and are not joined again inside;
- a relative clause: a clause with its own subject and verb that
  describes a noun of the sentence, or a noun inside another relative
  clause (*who found the key* after *boy*), written as a modifier of
  that noun, with exactly one relative pronoun of its own (*who*,
  *whom*, *which*, *that*, *what*) as its subject, its object or a
  phrase's object; the pronoun may be left out and understood (*the cake
  she baked*), and so may the noun it describes (*what was offered*:
  *(thing)* what was offered). Instead of a relative pronoun, the clause
  may hold *whose* describing its own subject (*the woman whose dog
  barked*), or *where* or *when* describing its own verb (*the house where
  we lived*, *the year when it rained*).

If the sentence needs anything else, say so and write no analysis. Name
each construct the sentence needs that Pinnule lacks, and stop. Pinnule
lacks:

- joined modifiers with a correlative (*both quickly and quietly*), or
  joined modifiers that are themselves joined;
- clauses other than relative clauses: a second subject and verb joined
  to the first (*it rains, and the river rises*); a clause brought in by
  *when* as a conjunction (*when it rains, we stay in*) or by *where* as
  one (*we camp where the river bends*); a clause that is itself a noun's
  place, as a free relative (*where we sat was cold*) or as an indirect
  question (*I know where he lives*);
- *whose* anywhere but on its clause's own subject (*the man whose car
  I borrowed*); *whose*, *where* or *when* on a compound predicate (*the
  town where we met and married*); a relative adverb left out and
  understood (*the day we met*); two relative clauses on one noun;
  relative clauses joined by a conjunction; a relative clause on an
  appositive, or on joined nouns as a whole (*the cats and dogs
  that bark*); a relative pronoun inside an appositive or a possessive;
  a relative pronoun inside joined modifiers (*the friend to whom and
  with whom I wrote*); a relative pronoun anywhere inside one of the
  joined words of a compound part, as that word or in a phrase on it
  (*the guests Ann and whom we invited*, *the guests friends of whom and
  Ann invited*);
- a prepositional phrase as a complement (*is in the garden*, *seemed
  out of breath*), an adjective complement described by a phrase (*full
  of courage*), and a complement introduced by *as* (*chose him as
  leader*);
- an objective complement on an object that two joined verbs share;
- verbals: participles, gerunds and infinitives (*to swim*, *swimming*);
- an appositive of an appositive, an appositive of a possessive, a
  compound appositive on one part of a compound (*Russia, Austria, and
  Prussia* after each of two joined nouns), and a correlative in a
  compound appositive;
- a possessive described by a phrase or by joined words, a compound
  possessor (*John and Mary's house*), or a possessive among joined
  modifiers (*his and her books*);
- understood elements other than a relative pronoun or the noun it
  describes, such as the *you* of a command (*Close the door.*);
- indirect objects (*gave her a book*).

Interjections and words of direct address are not drawable either, since
they fill none of the slots listed above.
Nor is a word that modifies an article or an attributive noun: only an
adjective or an adverb can carry modifiers.

Never approximate. Do not drop a word, and do not put a word in a category
it does not have so that the analysis passes the check. A wrong diagram
that passes the check is worse than no diagram.

For example, decline these:

```text
She spoke both quickly and quietly.
    needs joined modifiers with a correlative (both ... and)
It rains, and the river rises.
    needs two clauses (it rains; the river rises)
We camp where the river bends.
    needs a clause brought in by where as a conjunction (where the river
    bends)
Where we sat was cold.
    needs a free relative as the subject (where we sat)
Give me the book.
    needs an understood subject (you) and an indirect object (me)
```

## The analysis procedure

Work as traditional grammar does: find the verb, then its subject, then
its object, then the modifiers, working outward from the core.

1. Find the finite verb: the word or words that state the action or
   being and change with tense (*falls*, *is falling*, *has been sold*).
   Include every helping verb. If there are two finite verbs with one
   subject, joined by a conjunction (*rested and prayed*), the predicate
   is compound: write each verb, with its own object if it has one, as a
   part ([examples.md](examples.md), "A compound predicate"). If each verb
   has a subject of its own, the sentence has two clauses. When one of
   them describes a noun of the other and is introduced by a relative
   pronoun (*who*, *whom*, *which*, *that*, *what*), or by one left out
   (*the cake she baked*), or by *whose* describing its subject or
   *where* or *when* describing its verb (*the house where we lived*), it
   is a relative clause: analyze the main clause by these steps, then
   write the relative clause among the modifiers of the noun it
   describes, its relative word in the place it fills inside that
   clause ([format.md](format.md), "A relative clause"). Decline any
   other second clause, and a relative clause listed above as lacking.
2. Find the subject: ask "who or what" before the verb (*Who is
   falling? The rain.*). Its main word, the head, is a noun or a pronoun,
   or a name of several words, written as one `name` head. The other
   words of the subject describe the head. A noun phrase after the head,
   set off by commas, that names it again is its `appositive`
   ([format.md](format.md), "An appositive").
3. Find the direct object, if there is one: ask "whom or what" after the
   verb (*Thinking makes what? Writing.*). A word that renames or
   describes the subject after *is*, *seems*, *becomes* or *looks* is a
   complement, not an object: the part's `subjectiveComplement`, and
   such a verb has no object ([format.md](format.md), "A complement").
   After an object, ask whether a further noun or adjective completes
   the verb by saying what the object is made, named or found to be
   (*named Ruth mayor*: Ruth became mayor); it is the part's
   `objectiveComplement`, never a second object.
4. Attach each remaining word to the word it modifies: articles,
   adjectives, attributive nouns and possessives to a noun or pronoun
   head; adverbs to the verb. A word that tells whose is a possessive,
   and a word that describes the possessive goes among its own modifiers
   (*his* in *his Master's breast*; [format.md](format.md), "A
   possessive"). An adverb may instead modify an adjective or another adverb:
   ask what it describes. In "We now travel still more rapidly.", *more*
   tells how rapidly, so it modifies *rapidly*, and *still* tells how much
   more, so it modifies *more*; *now* tells when we travel, so it
   modifies the verb. Write such an adverb among the modifiers of the
   word it modifies ([format.md](format.md), "A word with modifiers").
   A preposition with its object and the object's own modifiers is one
   phrase: find the word the whole phrase describes and write the phrase
   among that word's modifiers. In "The pitch of the musical note
   depends upon the rapidity of vibration.", *of the musical note* tells
   which pitch, so it modifies *pitch*; *upon the rapidity* tells what it
   depends upon, so it modifies *depends*; *of vibration* tells which
   rapidity, so it modifies *rapidity*, inside the phrase. An adverb
   before a phrase may limit the whole phrase (*only in the atmosphere*)
   or the preposition alone (*just below*, how far below); ask which
   ([format.md](format.md), "A prepositional phrase").
5. Where two or more words or groups fill one place, joined by a
   conjunction, write them as a compound ([format.md](format.md),
   "Compound parts"). Ask of each modifier whether it describes one
   conjunct, and goes among that conjunct's modifiers, or the whole
   compound, and goes in its `shared` list: in *On Sundays the villagers
   rested and prayed*, *On Sundays* tells when they did both. An object
   two verbs share is the predicate's `sharedObject`, and a subjective
   complement they share, its `sharedComplement` (*looked and smelled
   fresh*). A phrase after a
   shared object describes the object only when it tells which or what
   kind of thing the object is (*shoes of fine leather*); when it tells
   how, where, when, for whom or in whose company the action is done,
   it describes the verbs and goes in the predicate's `shared` list
   (*made and sold shoes for the whole town*: for whom they made and
   sold them). A conjunction the
   sentence leaves out, where a comma stands for *and*, is written
   `understood`; it is not a word of the sentence. Where two or more
   modifiers of one word are joined (*the mental, moral, and muscular
   powers*, *from a strange land and of a strange parentage*), write them
   as one `coordinated` modifier of that word ([format.md](format.md),
   "Coordinated modifiers"); a modifier that describes the word on its
   own, as *The* does there, stays outside it.
6. Check that every word of the sentence has a place, then write the JSON
   ([format.md](format.md)).

## Ambiguity: when to write several alternatives

Some sentences have more than one correct analysis. In "French teachers
protest.", *French* may describe the teachers (they are French) or name
what they teach (they teach French). Nothing in the sentence settles it.

- Write several alternatives when the sentence, read on its own, supports
  each reading, and a careful reader could not say which the writer
  meant.
- Choose one analysis when the context you were given, or ordinary
  sense, settles the reading. Do not add alternatives to cover your own
  doubt about grammar; work the doubt out.
- A phrase after a noun near the end of the sentence can often be read,
  by grammar alone, as describing that noun or the verb. In "The ships
  were built in a short time at Bristol.", *at Bristol* tells where they
  were built, not which time is meant. Read such a phrase with the verb
  when it tells where, when or how the action happened, unless the noun
  cannot be understood without it, and do not add the noun's reading as
  a second alternative only because the grammar allows it.
- Each alternative is a complete analysis of the same sentence. Give them
  in order of likelihood, most likely first.

The two analyses may draw the same diagram, as in the example above, where
an adjective and an attributive noun both hang on a slant under the noun.
They are still different analyses; keep both.

## Starting from a parser

Pinnule also reads one sentence of CoNLL-U, as Stanza or UDPipe writes
it: pipe the parse into `node bin/pinnule.mjs render - --from conllu`, or
give it a `.conllu` file. It maps a clause with one subject, its verb,
auxiliaries, object, adverbs and phrases, and nouns with articles,
adjectives, possessives, names and an appositive, any of them
coordinated. A word beside a coordination may belong to every conjunct or
to one: without enhanced edges it gives alternative readings, at most
four. Enhanced edges in the DEPS column settle it when they show sharing,
an edge from a word to two or more conjuncts or from a later conjunct to
the first's head; a graph of basic edges only leaves the alternative
readings. Anything else is
refused by name, with the word's ID: compound sentences, coordinations
nested in coordinations, contractions, copula clauses, understood words,
spaCy's ClearNLP labels and any relation it does not read. This JSON
stays the primary path. Use a parse as a first draft at most, and write
the JSON when the parser is wrong or the sentence is refused; when it
gives several readings, keep the one you mean.

## Checking an encoding

From a checkout of Pinnule, with the analysis saved as `sentence.json`:

```sh
npm run build
node bin/pinnule.mjs check sentence.json
node bin/pinnule.mjs render sentence.json > sentence.svg
node bin/pinnule.mjs render sentence.json --out-dir drawings
```

`npm run build` compiles Pinnule once. `check` decodes and validates the
analysis and prints nothing if it is well formed. Use the first `render`
when the analysis has one alternative: it writes one SVG to standard
output, which you redirect to a file. Use the second when it has several:
`--out-dir` writes `drawings/1.svg`, `drawings/2.svg` and so on, one per
alternative, in order. Without `--out-dir`, an analysis of several
alternatives makes `render` exit with status 2 and write nothing.

Exit statuses:

- 0: success.
- 1: the analysis is wrong. It does not decode, a word is missing from
  the tree or is not in the sentence, or the font lacks a character.
- 2: a usage or font problem: an unknown command, flag or font, a missing
  argument, a file that cannot be read or written, several alternatives
  without `--out-dir`, or a configured font that cannot be used.

Failures go to standard error, and what they name depends on their kind.

- A wrong analysis (status 1) is reported one failure per line, and each
  names where it is in the JSON, as `alternatives[0].subject.head:
  expected one key: "noun" or "pronoun", found the key "verb"` or
  `alternatives[1]: missing from the tree "quietly"`. Alternatives count
  from 0 in these paths. A file without `"format": 2` fails once, at
  `document`: format 1 is no longer read. All
  such failures are reported, not only the first. A character the font
  lacks is reported this way too, naming its alternative, the character
  and the font.
- A usage problem (status 2) has no JSON path. An unknown command or flag,
  a missing argument, or several alternatives without `--out-dir` prints
  one line saying what is wrong, followed by the usage summary, which
  takes several lines. A file that cannot be read or written is named by
  its path.
- A font problem (status 2) names the font, and the file when one is at
  fault, but no place in the JSON.

The check has a limit. It proves that the analysis is well formed and
complete: every field is known, every category stands where the grammar
allows it, and the tree
uses each word of the sentence exactly as often as the sentence does. It
cannot tell whether the analysis is grammatically right. An analysis that
calls *quietly* a noun modifier of the subject, or swaps the subject and
the object, passes the check and draws a wrong diagram. Read your
analysis against the procedure above before you trust it.
