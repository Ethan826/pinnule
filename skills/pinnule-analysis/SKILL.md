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
enjoyable*, *still more rapidly*), and prepositional phrases, nested and
modified (*of the musical note*, *upon the rapidity of vibration*, *only
in the atmosphere*, *just below the Falls*).

- [format.md](format.md) gives the JSON format field by field and each
  category in plain words.
- [examples.md](examples.md) works through one example of each construct.

## First, decide whether Pinnule can draw the sentence

Pinnule can draw a sentence only if every word in it is one of these:

- the subject's main word, a noun or a pronoun;
- a word of the verb, including helping verbs such as *is*, *has*, *will*
  and *can*;
- the direct object's main word, a noun or a pronoun;
- an article (*a*, *an*, *the*), an adjective or a noun that describes the
  subject's or the object's main word;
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
  Falls*).

If the sentence needs anything else, say so and write no analysis. Name
each construct the sentence needs that Pinnule lacks, and stop. Pinnule
lacks:

- compound parts (*cats and dogs*, *sing and dance*), a phrase with a
  compound object (*in Egypt and India*) and joined phrases (*of a
  strange land and of a strange parentage*);
- clauses: a second subject and verb, joined or embedded (*when it
  rains*, *the man who called*);
- complements: a word after a linking verb that renames or describes the
  subject (*is happy*, *became a doctor*), and objective complements
  (*made him captain*);
- verbals: participles, gerunds and infinitives (*to swim*, *swimming*);
- appositives (*my brother, the pilot,*);
- understood elements, such as the *you* of a command (*Close the door.*);
- indirect objects (*gave her a book*).

Possessives (*my*, *Mary's*), interjections and words of direct address
are not drawable either, since they fill none of the slots listed above.
Nor is a word that modifies an article or an attributive noun: only an
adjective or an adverb can carry modifiers.

Never approximate. Do not drop a word, and do not put a word in a category
it does not have so that the analysis passes the check. A wrong diagram
that passes the check is worse than no diagram.

For example, decline these:

```text
The cat sat on the mat and the rug.
    needs a compound object of a preposition (the mat and the rug)
Cats and dogs play.
    needs a compound subject (cats and dogs)
Give me the book.
    needs an understood subject (you) and an indirect object (me)
```

## The analysis procedure

Work as traditional grammar does: find the verb, then its subject, then
its object, then the modifiers, working outward from the core.

1. Find the finite verb: the word or words that state the action or
   being and change with tense (*falls*, *is falling*, *has been sold*).
   Include every helping verb. If there are two finite verbs, the
   sentence has two clauses or a compound verb; decline it.
2. Find the subject: ask "who or what" before the verb (*Who is
   falling? The rain.*). Its main word, the head, is a noun or a pronoun.
   The other words of the subject describe the head.
3. Find the direct object, if there is one: ask "whom or what" after the
   verb (*Thinking makes what? Writing.*). A word that renames or
   describes the subject after *is*, *seems* or *becomes* is a
   complement, not an object; decline it.
4. Attach each remaining word to the word it modifies: articles,
   adjectives and attributive nouns to a noun or pronoun head; adverbs to
   the verb. An adverb may instead modify an adjective or another adverb:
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
5. Check that every word of the sentence has a place, then write the JSON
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
- Each alternative is a complete analysis of the same sentence. Give them
  in order of likelihood, most likely first.

The two analyses may draw the same diagram, as in the example above, where
an adjective and an attributive noun both hang on a slant under the noun.
They are still different analyses; keep both.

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
