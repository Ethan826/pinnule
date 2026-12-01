# A grammar primer for Pinnule's developers

Pinnule's code names the parts of traditional grammar: subjects,
predicates, modifiers and the rest. This primer explains each term the
code uses, for a reader who never learned it at school. Each term has its
meaning in plain words, an example sentence, the sentence's analysis in
Pinnule's JSON format, and Pinnule's drawing of it, taken from the
[gallery](gallery/README.md).

## How to read a diagram

A Reed–Kellogg diagram puts the core of a sentence on one horizontal line,
the baseline. A short vertical line that crosses the baseline separates
the subject, on the left, from the predicate, on the right. A shorter
vertical line that stands on the baseline without crossing it comes before
a direct object. Words that describe another word hang below it on
slanted lines. The heavy lines are the baseline and its dividers; the
light lines are the slants.

## Sentence

A sentence is a group of words that makes a complete statement, question
or command. In Pinnule, a sentence is the text an analysis is about, and
each alternative analysis of it is one simple sentence: one clause.

"Love conquers." is a sentence of two words.

<!-- example: sentence -->
```json
{
  "sentence": "Love conquers.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "Love", "category": "noun" },
        "modifiers": []
      },
      "predicate": {
        "verb": ["conquers"],
        "modifiers": [],
        "directObject": null
      }
    }
  ]
}
```

![Love and conquers on one baseline, divided by a vertical line](gallery/noun-subject.svg)

## Clause

A clause is a group of words with its own subject and its own verb. A
simple sentence is one clause. Sentences with two or more clauses ("I
stayed because it rained") come in a later phase.

"Dogs chase cats." is one clause: the subject *Dogs* and the verb *chase*.

<!-- example: clause -->
```json
{
  "sentence": "Dogs chase cats.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "Dogs", "category": "noun" },
        "modifiers": []
      },
      "predicate": {
        "verb": ["chase"],
        "modifiers": [],
        "directObject": {
          "head": { "word": "cats", "category": "noun" },
          "modifiers": []
        }
      }
    }
  ]
}
```

![Dogs, chase and cats on one baseline, cats behind a short divider](gallery/direct-object.svg)

## Subject

The subject is who or what the sentence is about. Find it by asking "who
or what" before the verb. It is a noun phrase: a main word, the head, and
the words that describe it.

In "Tall trees sway.", what sways? *Tall trees*, whose head is *trees*.
The subject is drawn left of the divider that crosses the baseline.

<!-- example: subject -->
```json
{
  "sentence": "Tall trees sway.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "trees", "category": "noun" },
        "modifiers": [
          { "word": "Tall", "category": "adjective" }
        ]
      },
      "predicate": {
        "verb": ["sway"],
        "modifiers": [],
        "directObject": null
      }
    }
  ]
}
```

![trees and sway on the baseline, Tall on a slant under trees](gallery/adjective.svg)

## Predicate

The predicate is what the sentence says about the subject: the verb, with
its object and the words that modify it. It is drawn right of the
divider that crosses the baseline.

In "The leaves fall quietly.", the predicate is *fall quietly*.

<!-- example: predicate -->
```json
{
  "sentence": "The leaves fall quietly.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "leaves", "category": "noun" },
        "modifiers": [
          { "word": "The", "category": "article" }
        ]
      },
      "predicate": {
        "verb": ["fall"],
        "modifiers": [
          { "word": "quietly", "category": "adverb" }
        ],
        "directObject": null
      }
    }
  ]
}
```

![leaves and fall on the baseline, The under leaves, quietly under fall](gallery/adverb.svg)

## Verb

The verb states an action or a state of being, and changes with tense
(*sings*, *sang*, *is singing*). It can be one word or several: helping
verbs such as *is*, *has*, *will* and *can* belong to it. In Pinnule's
format, `verb` is a list of words, written in the sentence's order and
drawn together on the baseline.

In "Birds are singing.", the verb is *are singing*.

<!-- example: verb-phrase -->
```json
{
  "sentence": "Birds are singing.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "Birds", "category": "noun" },
        "modifiers": []
      },
      "predicate": {
        "verb": ["are", "singing"],
        "modifiers": [],
        "directObject": null
      }
    }
  ]
}
```

![Birds, then are singing as one label after the divider](gallery/verb-phrase.svg)

## Direct object

The direct object receives the verb's action. Find it by asking "whom or
what" after the verb. It is a noun phrase, like the subject, and it is
drawn on the baseline after a short vertical line that stands on the
baseline without crossing it.

In "Dogs chase cats.", dogs chase what? *Cats*.

<!-- example: direct-object -->
```json
{
  "sentence": "Dogs chase cats.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "Dogs", "category": "noun" },
        "modifiers": []
      },
      "predicate": {
        "verb": ["chase"],
        "modifiers": [],
        "directObject": {
          "head": { "word": "cats", "category": "noun" },
          "modifiers": []
        }
      }
    }
  ]
}
```

![Dogs, chase and cats on one baseline, cats behind a short divider](gallery/direct-object.svg)

## Modifier

A modifier is a word that describes or limits another word. Articles,
adjectives and attributive nouns modify nouns and pronouns; adverbs modify
verbs. Each is drawn on a slanted line under the word it modifies. In
Pinnule's format a modifier is a word in a `modifiers` list, and the list
it is in says which word it modifies.

In "Clear thinking makes clear writing.", *Clear* modifies *thinking*,
and *clear* modifies *writing*.

<!-- example: object-modifiers -->
```json
{
  "sentence": "Clear thinking makes clear writing.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "thinking", "category": "noun" },
        "modifiers": [
          { "word": "Clear", "category": "adjective" }
        ]
      },
      "predicate": {
        "verb": ["makes"],
        "modifiers": [],
        "directObject": {
          "head": { "word": "writing", "category": "noun" },
          "modifiers": [
            { "word": "clear", "category": "adjective" }
          ]
        }
      }
    }
  ]
}
```

![thinking, makes and writing on the baseline, a slant under thinking and one under writing](gallery/object-modifiers.svg)

## Noun

A noun names a person, place, thing or idea: *Mary*, *Paris*, *rain*,
*love*. In Pinnule, a noun can be the head of a subject or an object, or
a modifier (see attributive noun below).

In "Love conquers.", *Love* is a noun, the head of the subject.

<!-- example: noun-subject -->
```json
{
  "sentence": "Love conquers.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "Love", "category": "noun" },
        "modifiers": []
      },
      "predicate": {
        "verb": ["conquers"],
        "modifiers": [],
        "directObject": null
      }
    }
  ]
}
```

![Love and conquers on one baseline, divided by a vertical line](gallery/noun-subject.svg)

## Pronoun

A pronoun stands in for a noun: *I*, *you*, *she*, *it*, *we*, *they*. It
can head a subject or an object, and is drawn where a noun would be.

In "She sings.", *She* is a pronoun.

<!-- example: pronoun-subject -->
```json
{
  "sentence": "She sings.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "She", "category": "pronoun" },
        "modifiers": []
      },
      "predicate": {
        "verb": ["sings"],
        "modifiers": [],
        "directObject": null
      }
    }
  ]
}
```

![She and sings on one baseline, divided by a vertical line](gallery/pronoun-subject.svg)

## Article

The articles are *a*, *an* and *the*. They point out a noun, and are drawn
on a slant under it.

In "The bell rang.", *The* is an article modifying *bell*.

<!-- example: article -->
```json
{
  "sentence": "The bell rang.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "bell", "category": "noun" },
        "modifiers": [
          { "word": "The", "category": "article" }
        ]
      },
      "predicate": {
        "verb": ["rang"],
        "modifiers": [],
        "directObject": null
      }
    }
  ]
}
```

![bell and rang on the baseline, The on a slant under bell](gallery/article.svg)

## Adjective

An adjective describes or limits a noun or pronoun: *tall*, *cold*,
*clear*, and in traditional grammar also limiting words such as *this*,
*some* and *two*. It is drawn on a slant under its noun.

In "Tall trees sway.", *Tall* is an adjective modifying *trees*.

<!-- example: adjective -->
```json
{
  "sentence": "Tall trees sway.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "trees", "category": "noun" },
        "modifiers": [
          { "word": "Tall", "category": "adjective" }
        ]
      },
      "predicate": {
        "verb": ["sway"],
        "modifiers": [],
        "directObject": null
      }
    }
  ]
}
```

![trees and sway on the baseline, Tall on a slant under trees](gallery/adjective.svg)

## Attributive noun

An attributive noun is a noun used to describe another noun, as an
adjective would: *November* in *November rain*, *stone* in *stone wall*.
Its category stays `noun`; being in a `modifiers` list makes it a
modifier. It is drawn on a slant under the noun it describes.

In "The cold November rain is falling.", *November* is an attributive
noun.

<!-- example: attributive-noun -->
```json
{
  "sentence": "The cold November rain is falling.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "rain", "category": "noun" },
        "modifiers": [
          { "word": "The", "category": "article" },
          { "word": "cold", "category": "adjective" },
          { "word": "November", "category": "noun" }
        ]
      },
      "predicate": {
        "verb": ["is", "falling"],
        "modifiers": [],
        "directObject": null
      }
    }
  ]
}
```

![rain and is falling on the baseline, The, cold and November on slants under rain](gallery/attributive-noun.svg)

## Adverb

An adverb tells how, when, where or how often: *quietly*, *now*, *here*,
*often*. In Pinnule's current slice an adverb modifies the verb, and is
drawn on a slant under it.

In "The leaves fall quietly.", *quietly* is an adverb modifying *fall*.

<!-- example: adverb -->
```json
{
  "sentence": "The leaves fall quietly.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "leaves", "category": "noun" },
        "modifiers": [
          { "word": "The", "category": "article" }
        ]
      },
      "predicate": {
        "verb": ["fall"],
        "modifiers": [
          { "word": "quietly", "category": "adverb" }
        ],
        "directObject": null
      }
    }
  ]
}
```

![leaves and fall on the baseline, The under leaves, quietly under fall](gallery/adverb.svg)

## Alternative analysis

Some sentences can be read in more than one way, and nothing in the
sentence settles which. An analysis then holds several alternatives, each
a complete analysis of the same sentence, and Pinnule draws each one.

In "French teachers protest.", *French* can be an adjective (the teachers
are French) or an attributive noun (they teach French).

<!-- example: alternatives -->
```json
{
  "sentence": "French teachers protest.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "teachers", "category": "noun" },
        "modifiers": [
          { "word": "French", "category": "adjective" }
        ]
      },
      "predicate": {
        "verb": ["protest"],
        "modifiers": [],
        "directObject": null
      }
    },
    {
      "subject": {
        "head": { "word": "teachers", "category": "noun" },
        "modifiers": [
          { "word": "French", "category": "noun" }
        ]
      },
      "predicate": {
        "verb": ["protest"],
        "modifiers": [],
        "directObject": null
      }
    }
  ]
}
```

![First reading, French as an adjective: French on a slant under teachers](gallery/alternatives/1.svg)

![Second reading, French as an attributive noun: the same drawing](gallery/alternatives/2.svg)

Both readings put *French* on a slant under *teachers*, so the two
drawings are identical. The analyses still differ, in the category of
*French*; Reed–Kellogg notation draws an adjective and an attributive noun
the same way.

## What Pinnule cannot draw yet

The current phase draws only the constructs above. These come later:

- prepositional phrases (*over the hill*);
- compound parts (*cats and dogs*, *sing and dance*);
- clauses, joined or embedded (*when it rains*, *the man who called*);
- complements (*is happy*, *made him captain*);
- verbals: participles, gerunds and infinitives (*to swim*);
- appositives (*my brother, the pilot,*);
- understood elements, such as the *you* of a command;
- indirect objects (*gave her a book*);
- modifiers of modifiers (*very quietly*).

As each phase adds constructs, this primer adds a section for each term
they bring.
