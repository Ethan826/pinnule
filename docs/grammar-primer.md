# A grammar primer for Pinnule's developers

Pinnule's code names the parts of traditional grammar: subjects,
predicates, modifiers and the rest. This primer explains each term the
code uses, for a reader who never learned it at school. Each term has its
meaning in plain words, an example sentence, the sentence's analysis in
Pinnule's JSON format (format 2, in which each word sits under its
category: `{ "noun": "Love" }`), and Pinnule's drawing of it, taken from
the [gallery](gallery/README.md), on a paper panel so that it reads in
dark mode too.

## How to read a diagram

A Reed–Kellogg diagram puts the core of a sentence on one horizontal line,
the baseline. A short vertical line that crosses the baseline separates
the subject, on the left, from the predicate, on the right. A shorter
vertical line that stands on the baseline without crossing it comes before
a direct object. Words that describe another word hang below it on
slanted lines; a word that describes one of those hangs on a parallel
slant below and to its left, joined to it by a short level leg. A
prepositional phrase hangs on a slant like any modifier. A simple object
stands centered on its own horizontal, with its modifiers grouped under
it. The slant runs a short distance below the horizontal. An adverb of
the whole phrase hangs from two strokes that meet below its corner. The
heavy lines are the baseline and its
dividers; the light lines are the slants, legs and horizontals.

## Sentence

A sentence is a group of words that makes a complete statement, question
or command. In Pinnule, a sentence is the text an analysis is about, and
each alternative analysis of it is one simple sentence: one clause.

"Love conquers." is a sentence of two words.

<!-- example: sentence -->
```json
{
  "format": 2,
  "sentence": "Love conquers.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "Love" } },
      "predicate": { "verb": { "words": ["conquers"] } }
    }
  ]
}
```

![Love and conquers on one baseline, divided by a vertical line](gallery/noun-subject-panel.svg)

## Clause

A clause is a group of words with its own subject and its own verb. A
simple sentence is one clause. Sentences with two or more clauses ("I
stayed because it rained") come in a later phase.

"Dogs chase cats." is one clause: the subject *Dogs* and the verb *chase*.

<!-- example: clause -->
```json
{
  "format": 2,
  "sentence": "Dogs chase cats.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "Dogs" } },
      "predicate": {
        "verb": { "words": ["chase"] },
        "directObject": { "head": { "noun": "cats" } }
      }
    }
  ]
}
```

![Dogs, chase and cats on one baseline, cats behind a short divider](gallery/direct-object-panel.svg)

## Subject

The subject is who or what the sentence is about. Find it by asking "who
or what" before the verb. It is a noun phrase: a main word, the head, and
the words that describe it.

In "Tall trees sway.", what sways? *Tall trees*, whose head is *trees*.
The subject is drawn left of the divider that crosses the baseline.

<!-- example: subject -->
```json
{
  "format": 2,
  "sentence": "Tall trees sway.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "trees" },
        "modifiers": [{ "adjective": "Tall" }]
      },
      "predicate": { "verb": { "words": ["sway"] } }
    }
  ]
}
```

![trees and sway on the baseline, Tall on a slant under trees](gallery/adjective-panel.svg)

## Predicate

The predicate is what the sentence says about the subject: the verb, with
its object and the words that modify it. It is drawn right of the
divider that crosses the baseline.

In "The leaves fall quietly.", the predicate is *fall quietly*.

<!-- example: predicate -->
```json
{
  "format": 2,
  "sentence": "The leaves fall quietly.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "leaves" },
        "modifiers": [{ "article": "The" }]
      },
      "predicate": {
        "verb": {
          "words": ["fall"],
          "modifiers": [{ "adverb": "quietly" }]
        }
      }
    }
  ]
}
```

![leaves and fall on the baseline, The under leaves, quietly under fall](gallery/adverb-panel.svg)

## Verb

The verb states an action or a state of being, and changes with tense
(*sings*, *sang*, *is singing*). It can be one word or several: helping
verbs such as *is*, *has*, *will* and *can* belong to it. In Pinnule's
format, the verb's `words` is a list, written in the sentence's order and
drawn together on the baseline.

In "Birds are singing.", the verb is *are singing*.

<!-- example: verb-phrase -->
```json
{
  "format": 2,
  "sentence": "Birds are singing.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "Birds" } },
      "predicate": { "verb": { "words": ["are", "singing"] } }
    }
  ]
}
```

![Birds, then are singing as one label after the divider](gallery/verb-phrase-panel.svg)

## Direct object

The direct object receives the verb's action. Find it by asking "whom or
what" after the verb. It is a noun phrase, like the subject, and it is
drawn on the baseline after a short vertical line that stands on the
baseline without crossing it.

In "Dogs chase cats.", dogs chase what? *Cats*.

<!-- example: direct-object -->
```json
{
  "format": 2,
  "sentence": "Dogs chase cats.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "Dogs" } },
      "predicate": {
        "verb": { "words": ["chase"] },
        "directObject": { "head": { "noun": "cats" } }
      }
    }
  ]
}
```

![Dogs, chase and cats on one baseline, cats behind a short divider](gallery/direct-object-panel.svg)

## Complement

A complement completes the verb. Some verbs say little on their own: *is*,
*seems*, *looks*, *becomes*. They link the subject to a word that
describes or renames it, and that word is the subjective complement. It
stands on the baseline after the verb, behind a short line that stands on
the baseline and slants back toward the subject, to show that the
complement belongs to the subject (Reed and Kellogg, *Higher Lessons in
English*, Lesson 29). It is an adjective or a noun phrase, never a
direct object: in "The little garden looks very lovely.", the garden does
nothing to *lovely*; *lovely* says what the garden is. Its own adverb,
*very*, hangs from it as an adverb hangs from a verb.

<!-- example: subjective-complement -->
```json
{
  "format": 2,
  "sentence": "The little garden looks very lovely.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "garden" },
        "modifiers": [{ "article": "The" }, { "adjective": "little" }]
      },
      "predicate": {
        "verb": { "words": ["looks"] },
        "subjectiveComplement": {
          "adjective": {
            "word": "lovely",
            "modifiers": [{ "adverb": "very" }]
          }
        }
      }
    }
  ]
}
```

![garden, looks, then lovely behind a short line slanting back toward the subject, very on a slant under lovely](gallery/subjective-complement-panel.svg)

### Compound complement

Two or more complements joined by a conjunction form a compound
complement, drawn as a fork that opens after the slanting line, as a
compound object opens after its divider. In "The road was long and
dusty.", the road was *long* and *dusty*.

<!-- example: compound-complement -->
```json
{
  "format": 2,
  "sentence": "The road was long and dusty.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "road" },
        "modifiers": [{ "article": "The" }]
      },
      "predicate": {
        "verb": { "words": ["was"] },
        "subjectiveComplement": {
          "conjuncts": [{ "adjective": "long" }, { "adjective": "dusty" }],
          "joiners": [{ "conjunction": "and" }]
        }
      }
    }
  ]
}
```

![road, was, then a fork of long and dusty opening after the slanting line, and on its dashed line](gallery/compound-complement-panel.svg)

### Shared complement

Two joined verbs may share one complement. The fork of the verbs closes
again before the slanting line, and the complement follows it once, as a
shared object follows a compound predicate. In "The bread looked and
smelled fresh.", the bread both looked and smelled *fresh*.

<!-- example: shared-complement -->
```json
{
  "format": 2,
  "sentence": "The bread looked and smelled fresh.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "bread" },
        "modifiers": [{ "article": "The" }]
      },
      "predicate": {
        "conjuncts": [
          { "verb": { "words": ["looked"] } },
          { "verb": { "words": ["smelled"] } }
        ],
        "joiners": [{ "conjunction": "and" }],
        "sharedComplement": { "adjective": "fresh" }
      }
    }
  ]
}
```

![bread, then a fork of looked and smelled that closes again, then fresh behind the slanting line](gallery/shared-complement-panel.svg)

### Objective complement

Some verbs take a direct object and a second word that completes them by
saying what the object is made, named or found to be: the objective
complement. In "The members elected Mary captain.", *Mary* is the object,
and *captain* says what the members made her. Reed and Kellogg draw the
objective complement before the object; Pinnule draws it after the
object, behind the same slanting line, which here leans back toward the
object it belongs to.

<!-- example: objective-complement -->
```json
{
  "format": 2,
  "sentence": "The members elected Mary captain.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "members" },
        "modifiers": [{ "article": "The" }]
      },
      "predicate": {
        "verb": { "words": ["elected"] },
        "directObject": { "head": { "noun": "Mary" } },
        "objectiveComplement": { "head": { "noun": "captain" } }
      }
    }
  ]
}
```

![members, elected, Mary behind the object divider, then captain behind a line slanting back toward Mary](gallery/objective-complement-panel.svg)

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
  "format": 2,
  "sentence": "Clear thinking makes clear writing.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "thinking" },
        "modifiers": [{ "adjective": "Clear" }]
      },
      "predicate": {
        "verb": { "words": ["makes"] },
        "directObject": {
          "head": { "noun": "writing" },
          "modifiers": [{ "adjective": "clear" }]
        }
      }
    }
  ]
}
```

![thinking, makes and writing on the baseline, a slant under thinking and one under writing](gallery/object-modifiers-panel.svg)

## Noun

A noun names a person, place, thing or idea: *Mary*, *Paris*, *rain*,
*love*. In Pinnule, a noun can be the head of a subject or an object, or
a modifier (see attributive noun below).

In "Love conquers.", *Love* is a noun, the head of the subject.

<!-- example: noun-subject -->
```json
{
  "format": 2,
  "sentence": "Love conquers.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "Love" } },
      "predicate": { "verb": { "words": ["conquers"] } }
    }
  ]
}
```

![Love and conquers on one baseline, divided by a vertical line](gallery/noun-subject-panel.svg)

## Pronoun

A pronoun stands in for a noun: *I*, *you*, *she*, *it*, *we*, *they*. It
can head a subject or an object, and is drawn where a noun would be.

In "She sings.", *She* is a pronoun.

<!-- example: pronoun-subject -->
```json
{
  "format": 2,
  "sentence": "She sings.",
  "alternatives": [
    {
      "subject": { "head": { "pronoun": "She" } },
      "predicate": { "verb": { "words": ["sings"] } }
    }
  ]
}
```

![She and sings on one baseline, divided by a vertical line](gallery/pronoun-subject-panel.svg)

## Article

The articles are *a*, *an* and *the*. They point out a noun, and are drawn
on a slant under it.

In "The bell rang.", *The* is an article modifying *bell*.

<!-- example: article -->
```json
{
  "format": 2,
  "sentence": "The bell rang.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "bell" },
        "modifiers": [{ "article": "The" }]
      },
      "predicate": { "verb": { "words": ["rang"] } }
    }
  ]
}
```

![bell and rang on the baseline, The on a slant under bell](gallery/article-panel.svg)

## Adjective

An adjective describes or limits a noun or pronoun: *tall*, *cold*,
*clear*, and in traditional grammar also limiting words such as *this*,
*some* and *two*. It is drawn on a slant under its noun.

In "Tall trees sway.", *Tall* is an adjective modifying *trees*.

<!-- example: adjective -->
```json
{
  "format": 2,
  "sentence": "Tall trees sway.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "trees" },
        "modifiers": [{ "adjective": "Tall" }]
      },
      "predicate": { "verb": { "words": ["sway"] } }
    }
  ]
}
```

![trees and sway on the baseline, Tall on a slant under trees](gallery/adjective-panel.svg)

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
  "format": 2,
  "sentence": "The cold November rain is falling.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "rain" },
        "modifiers": [
          { "article": "The" },
          { "adjective": "cold" },
          { "noun": "November" }
        ]
      },
      "predicate": { "verb": { "words": ["is", "falling"] } }
    }
  ]
}
```

![rain and is falling on the baseline, The, cold and November on slants under rain](gallery/attributive-noun-panel.svg)

## Adverb

An adverb tells how, when, where or how often: *quietly*, *now*, *here*,
*often*. An adverb that modifies the verb is drawn on a slant under it;
one that modifies an adjective or another adverb is a modifier of a
modifier (below).

In "The leaves fall quietly.", *quietly* is an adverb modifying *fall*.

<!-- example: adverb -->
```json
{
  "format": 2,
  "sentence": "The leaves fall quietly.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "leaves" },
        "modifiers": [{ "article": "The" }]
      },
      "predicate": {
        "verb": {
          "words": ["fall"],
          "modifiers": [{ "adverb": "quietly" }]
        }
      }
    }
  ]
}
```

![leaves and fall on the baseline, The under leaves, quietly under fall](gallery/adverb-panel.svg)

## Modifier of a modifier

A modifier may itself be modified. An adverb can describe an adjective,
telling how much or in what way: in *highly enjoyable*, *highly* says how
enjoyable. An adverb can also describe another adverb: in *very
quietly*, *very* says how quietly. Such an adverb is the dependent and
the word it modifies is its principal; a dependent can be a principal in
turn, as *more* is in *still more rapidly*. Reed and Kellogg draw the
dependent on a slant parallel to its principal's, below it and to the
left, joined to it by a short level line, the leg. In Pinnule's format
the principal is written as an object, its word and its own `modifiers`.

In "A highly enjoyable entertainment was provided.", *highly* modifies
the adjective *enjoyable*.

<!-- example: adverb-of-adjective -->
```json
{
  "format": 2,
  "sentence": "A highly enjoyable entertainment was provided.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "entertainment" },
        "modifiers": [
          { "article": "A" },
          {
            "adjective": {
              "word": "enjoyable",
              "modifiers": [{ "adverb": "highly" }]
            }
          }
        ]
      },
      "predicate": { "verb": { "words": ["was", "provided"] } }
    }
  ]
}
```

![entertainment and was provided on the baseline, A and enjoyable on slants under entertainment, highly on a parallel slant joined to enjoyable's by a short leg to the left](gallery/adverb-of-adjective-panel.svg)

In "The leaves fall very quietly.", *very* modifies the adverb *quietly*.

<!-- example: adverb-of-adverb -->
```json
{
  "format": 2,
  "sentence": "The leaves fall very quietly.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "leaves" },
        "modifiers": [{ "article": "The" }]
      },
      "predicate": {
        "verb": {
          "words": ["fall"],
          "modifiers": [
            {
              "adverb": {
                "word": "quietly",
                "modifiers": [{ "adverb": "very" }]
              }
            }
          ]
        }
      }
    }
  ]
}
```

![leaves and fall on the baseline, The under leaves, quietly under fall, very on a parallel slant joined to quietly's by a short leg to the left](gallery/adverb-of-adverb-panel.svg)

## Prepositional phrase

A preposition is a word such as *of*, *in*, *upon*, *into*, *at* or *by*
that relates a noun or pronoun, its object, to another word of the
sentence. The preposition, its object and the object's own modifiers make
a prepositional phrase, which works as one modifier: it describes a noun,
as an adjective does (*the pitch of the note*: which pitch?), or the verb,
as an adverb does (*died into silent noon*: died where?). Reed and Kellogg
write the preposition on a slant under the word the phrase modifies, and
the object on a horizontal line that leaves the slant near its foot and
runs right. The slant runs on a little below that line. An adverb of the
whole phrase hangs from two strokes that meet below the junction. The
print draws one such adverb per phrase. The slant is long enough to carry
the whole preposition first. The point where the horizontal leaves it is
the junction. A simple object's words stand centered on its horizontal,
with its modifiers grouped under it, including when the phrase has an
adverb. In Pinnule's format a phrase is written among the modifiers of the
word it describes, as `{ "phrase": { "preposition", "object" } }`.

In "The first astronomical observatory in Europe was erected at Seville by
the Saracens.", *in Europe* describes the noun *observatory*.

<!-- example: phrase-on-noun -->
```json
{
  "format": 2,
  "sentence": "The first astronomical observatory in Europe was erected at Seville by the Saracens.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "observatory" },
        "modifiers": [
          { "article": "The" },
          { "adjective": "first" },
          { "adjective": "astronomical" },
          {
            "phrase": {
              "preposition": "in",
              "object": { "head": { "noun": "Europe" } }
            }
          }
        ]
      },
      "predicate": {
        "verb": {
          "words": ["was", "erected"],
          "modifiers": [
            {
              "phrase": {
                "preposition": "at",
                "object": { "head": { "noun": "Seville" } }
              }
            },
            {
              "phrase": {
                "preposition": "by",
                "object": {
                  "head": { "noun": "Saracens" },
                  "modifiers": [{ "article": "the" }]
                }
              }
            }
          ]
        }
      }
    }
  ]
}
```

![observatory and was erected on the baseline; The, first, astronomical and the slant of in under observatory, Europe on in's horizontal; at and by under the verb with Seville and Saracens on their horizontals](gallery/phrase-on-noun-panel.svg)

In "The breezy morning died into silent noon.", *into silent noon*
modifies the verb *died*; its object *noon* has its own adjective.

<!-- example: phrase-on-verb -->
```json
{
  "format": 2,
  "sentence": "The breezy morning died into silent noon.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "morning" },
        "modifiers": [{ "article": "The" }, { "adjective": "breezy" }]
      },
      "predicate": {
        "verb": {
          "words": ["died"],
          "modifiers": [
            {
              "phrase": {
                "preposition": "into",
                "object": {
                  "head": { "noun": "noon" },
                  "modifiers": [{ "adjective": "silent" }]
                }
              }
            }
          ]
        }
      }
    }
  ]
}
```

![morning and died on the baseline; into on a slant under died, noon on its horizontal, silent under noon](gallery/phrase-on-verb-panel.svg)

A phrase may describe the object of another phrase. Phrases then nest: in
"The pitch of the musical note depends upon the rapidity of vibration.",
*of vibration* describes *rapidity*, the object of *upon*, and hangs from
*rapidity*'s horizontal.

<!-- example: nested-phrase -->
```json
{
  "format": 2,
  "sentence": "The pitch of the musical note depends upon the rapidity of vibration.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "pitch" },
        "modifiers": [
          { "article": "The" },
          {
            "phrase": {
              "preposition": "of",
              "object": {
                "head": { "noun": "note" },
                "modifiers": [{ "article": "the" }, { "adjective": "musical" }]
              }
            }
          }
        ]
      },
      "predicate": {
        "verb": {
          "words": ["depends"],
          "modifiers": [
            {
              "phrase": {
                "preposition": "upon",
                "object": {
                  "head": { "noun": "rapidity" },
                  "modifiers": [
                    { "article": "the" },
                    {
                      "phrase": {
                        "preposition": "of",
                        "object": { "head": { "noun": "vibration" } }
                      }
                    }
                  ]
                }
              }
            }
          ]
        }
      }
    }
  ]
}
```

![pitch and depends on the baseline; of under pitch with note on its horizontal; upon under depends with rapidity on its horizontal, and of under rapidity with vibration on a lower horizontal](gallery/nested-phrase-panel.svg)

An adverb may modify a whole phrase. In "Genius can breathe freely only
in the atmosphere of freedom.", *only* limits *in the atmosphere of
freedom*. It is written in the phrase's own `modifiers`. An upright
stroke from the preposition's slant and a rising stroke to the object's
horizontal meet below the corner, where *only*'s slant begins. Its own
modifiers hang from that slant. The print draws one adverb of a whole
phrase and no more.

<!-- example: adverb-of-phrase -->
```json
{
  "format": 2,
  "sentence": "Genius can breathe freely only in the atmosphere of freedom.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "Genius" } },
      "predicate": {
        "verb": {
          "words": ["can", "breathe"],
          "modifiers": [
            { "adverb": "freely" },
            {
              "phrase": {
                "preposition": "in",
                "object": {
                  "head": { "noun": "atmosphere" },
                  "modifiers": [
                    { "article": "the" },
                    {
                      "phrase": {
                        "preposition": "of",
                        "object": { "head": { "noun": "freedom" } }
                      }
                    }
                  ]
                },
                "modifiers": [{ "adverb": "only" }]
              }
            }
          ]
        }
      }
    }
  ]
}
```

![Genius and can breathe on the baseline; freely and in under the verb; atmosphere centered on its horizontal; only hanging from the meeting of two strokes below in's corner](gallery/adverb-of-phrase-panel.svg)

An adverb may instead modify the preposition alone. In "The Suspension
Bridge is stretched across the Niagara river just below the Falls.",
*just* says how far below. The preposition is then written as a word
object with its own `modifiers`, and *just* hangs from the preposition's
slant as a modifier of a modifier does.

<!-- example: adverb-of-preposition -->
```json
{
  "format": 2,
  "sentence": "The Suspension Bridge is stretched across the Niagara river just below the Falls.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "Bridge" },
        "modifiers": [{ "article": "The" }, { "noun": "Suspension" }]
      },
      "predicate": {
        "verb": {
          "words": ["is", "stretched"],
          "modifiers": [
            {
              "phrase": {
                "preposition": "across",
                "object": {
                  "head": { "noun": "river" },
                  "modifiers": [{ "article": "the" }, { "noun": "Niagara" }]
                }
              }
            },
            {
              "phrase": {
                "preposition": {
                  "word": "below",
                  "modifiers": [{ "adverb": "just" }]
                },
                "object": {
                  "head": { "noun": "Falls" },
                  "modifiers": [{ "article": "the" }]
                }
              }
            }
          ]
        }
      }
    }
  ]
}
```

![Bridge and is stretched on the baseline; across and below under the verb with river and Falls on their horizontals; just on a parallel slant joined to below's slant by a short leg to the left](gallery/adverb-of-preposition-panel.svg)

## Compound parts

A part of a sentence is compound when it is two or more words or groups
joined by a conjunction such as *and* or *or*: a compound subject
(*James and John*), a compound predicate (*study and recite*), a compound
object (*grammar and arithmetic*). Each joined item is a conjunct. The
diagram draws a compound as a fork: each conjunct on its own line,
stacked top to bottom, the outer lines joined by arms to the point where
the fork meets the line it stands for. The conjunction sits between the
apex and the dashed line. It reads upward where the fork opens and
downward where the fork only closes.

In the JSON, a compound is written with `conjuncts`, the items in order,
and `joiners`, one conjunction for each gap between them.

### Compound subject

"All forms of the lever and all the principal kinds of hinges are found
in the body." The subject is *forms* and *kinds*; each carries its own
modifiers and its own phrase. A compound subject's fork closes into the
divider.

<!-- example: compound-subject -->
```json
{
  "format": 2,
  "sentence": "All forms of the lever and all the principal kinds of hinges are found in the body.",
  "alternatives": [
    {
      "subject": {
        "conjuncts": [
          {
            "head": { "noun": "forms" },
            "modifiers": [
              { "adjective": "All" },
              {
                "phrase": {
                  "preposition": "of",
                  "object": {
                    "head": { "noun": "lever" },
                    "modifiers": [{ "article": "the" }]
                  }
                }
              }
            ]
          },
          {
            "head": { "noun": "kinds" },
            "modifiers": [
              { "adjective": "all" },
              { "article": "the" },
              { "adjective": "principal" },
              {
                "phrase": {
                  "preposition": "of",
                  "object": { "head": { "noun": "hinges" } }
                }
              }
            ]
          }
        ],
        "joiners": [{ "conjunction": "and" }]
      },
      "predicate": {
        "verb": {
          "words": ["are", "found"],
          "modifiers": [
            {
              "phrase": {
                "preposition": "in",
                "object": {
                  "head": { "noun": "body" },
                  "modifiers": [{ "article": "the" }]
                }
              }
            }
          ]
        }
      }
    }
  ]
}
```

![forms above kinds, each with its modifiers and phrase below it, closing into the baseline before the divider; and written down a dashed line between them](gallery/compound-subject-panel.svg)

### Compound predicate

"James studies grammar and recites poems." The predicate has two parts,
each a verb with its own object. Each part is written `{ "verb": …,
"directObject": … }`, as a simple predicate is. A compound predicate's
fork opens after the divider.

<!-- example: compound-predicate -->
```json
{
  "format": 2,
  "sentence": "James studies grammar and recites poems.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "James" } },
      "predicate": {
        "conjuncts": [
          {
            "verb": { "words": ["studies"] },
            "directObject": { "head": { "noun": "grammar" } }
          },
          {
            "verb": { "words": ["recites"] },
            "directObject": { "head": { "noun": "poems" } }
          }
        ],
        "joiners": [{ "conjunction": "and" }]
      }
    }
  ]
}
```

![James, then a fork opening after the divider into studies grammar above and recites poems below](gallery/compound-predicate-panel.svg)

### Shared object

"James and John study and recite grammar and arithmetic." Both verbs take
the same object, so it is written once, as `sharedObject`, and the
predicate's fork closes again before it.

<!-- example: shared-object -->
```json
{
  "format": 2,
  "sentence": "James and John study and recite grammar and arithmetic.",
  "alternatives": [
    {
      "subject": {
        "conjuncts": [
          { "head": { "noun": "James" } },
          { "head": { "noun": "John" } }
        ],
        "joiners": [{ "conjunction": "and" }]
      },
      "predicate": {
        "conjuncts": [
          { "verb": { "words": ["study"] } },
          { "verb": { "words": ["recite"] } }
        ],
        "joiners": [{ "conjunction": "and" }],
        "sharedObject": {
          "conjuncts": [
            { "head": { "noun": "grammar" } },
            { "head": { "noun": "arithmetic" } }
          ],
          "joiners": [{ "conjunction": "and" }]
        }
      }
    }
  ]
}
```

![three forks on one baseline: James and John closing into the divider, study and recite opening and closing again, grammar and arithmetic opening after the object divider](gallery/shared-object-panel.svg)

### Compound object

"Every stalk, bud, flower, and seed displays a figure, a proportion, a
harmony, beyond the reach of art." The direct object has three
conjuncts, each with its own article. Only the first and last lines
have arms; the middle one ends at the dashed line.

<!-- example: compound-object -->
```json
{
  "format": 2,
  "sentence": "Every stalk, bud, flower, and seed displays a figure, a proportion, a harmony, beyond the reach of art.",
  "alternatives": [
    {
      "subject": {
        "conjuncts": [
          { "head": { "noun": "stalk" } },
          { "head": { "noun": "bud" } },
          { "head": { "noun": "flower" } },
          { "head": { "noun": "seed" } }
        ],
        "joiners": [
          { "understood": "and" },
          { "understood": "and" },
          { "conjunction": "and" }
        ],
        "shared": [{ "adjective": "Every" }]
      },
      "predicate": {
        "verb": { "words": ["displays"] },
        "directObject": {
          "conjuncts": [
            {
              "head": { "noun": "figure" },
              "modifiers": [{ "article": "a" }]
            },
            {
              "head": { "noun": "proportion" },
              "modifiers": [{ "article": "a" }]
            },
            {
              "head": { "noun": "harmony" },
              "modifiers": [{ "article": "a" }]
            }
          ],
          "joiners": [{ "understood": "and" }, { "understood": "and" }],
          "shared": [
            {
              "phrase": {
                "preposition": "beyond",
                "object": {
                  "head": { "noun": "reach" },
                  "modifiers": [
                    { "article": "the" },
                    {
                      "phrase": {
                        "preposition": "of",
                        "object": { "head": { "noun": "art" } }
                      }
                    }
                  ]
                }
              }
            }
          ]
        }
      }
    }
  ]
}
```

![a fork of four subjects closing into the divider, then displays, then a fork of figure, proportion and harmony opening after the object divider, the phrase beyond the reach of art hanging before it opens](gallery/compound-object-panel.svg)

### Compound object of a preposition

"Cotton grows in Egypt, India, and the United States." The object of
*in* has three conjuncts; the fork opens from the phrase's horizontal.

<!-- example: compound-phrase-object -->
```json
{
  "format": 2,
  "sentence": "Cotton grows in Egypt, India, and the United States.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "Cotton" } },
      "predicate": {
        "verb": {
          "words": ["grows"],
          "modifiers": [
            {
              "phrase": {
                "preposition": "in",
                "object": {
                  "conjuncts": [
                    { "head": { "noun": "Egypt" } },
                    { "head": { "noun": "India" } },
                    {
                      "head": { "noun": "States" },
                      "modifiers": [
                        { "article": "the" },
                        { "noun": "United" }
                      ]
                    }
                  ],
                  "joiners": [{ "understood": "and" }, { "conjunction": "and" }]
                }
              }
            }
          ]
        }
      }
    }
  ]
}
```

![Cotton and grows on the baseline; in on a slant under grows, its horizontal opening into a fork of Egypt, India and States](gallery/compound-phrase-object-panel.svg)

### Shared modifier

"On Sundays the villagers rested and prayed." *On Sundays* modifies
both verbs, so it is written once, in the compound's `shared` list, and
hangs from the stretch of line that stands for the whole predicate.

<!-- example: shared-modifier -->
```json
{
  "format": 2,
  "sentence": "On Sundays the villagers rested and prayed.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "villagers" },
        "modifiers": [{ "article": "the" }]
      },
      "predicate": {
        "conjuncts": [
          { "verb": { "words": ["rested"] } },
          { "verb": { "words": ["prayed"] } }
        ],
        "joiners": [{ "conjunction": "and" }],
        "shared": [
          {
            "phrase": {
              "preposition": "On",
              "object": { "head": { "noun": "Sundays" } }
            }
          }
        ]
      }
    }
  ]
}
```

![villagers on the baseline; after the divider, On Sundays hanging before the fork that opens into rested and prayed](gallery/shared-modifier-panel.svg)

### Understood conjunction

"Anxious wives, sisters, and mothers wait for the news." No conjunction
is written between *wives* and *sisters*, but *and* is understood there.
The analysis names it with `understood`. The diagram marks it with an
*x* on a fork, as Reed and Kellogg do here, and the same *x* on a
compound complement and on joined modifiers. The check skips the
understood word when it compares the analysis with the sentence.

<!-- example: understood-joiner -->
```json
{
  "format": 2,
  "sentence": "Anxious wives, sisters, and mothers wait for the news.",
  "alternatives": [
    {
      "subject": {
        "conjuncts": [
          { "head": { "noun": "wives" } },
          { "head": { "noun": "sisters" } },
          { "head": { "noun": "mothers" } }
        ],
        "joiners": [{ "understood": "and" }, { "conjunction": "and" }],
        "shared": [{ "adjective": "Anxious" }]
      },
      "predicate": {
        "verb": {
          "words": ["wait"],
          "modifiers": [
            {
              "phrase": {
                "preposition": "for",
                "object": {
                  "head": { "noun": "news" },
                  "modifiers": [{ "article": "the" }]
                }
              }
            }
          ]
        }
      }
    }
  ]
}
```

![wives, sisters and mothers closing into the divider, x and and written down the dashed line, Anxious under the stretch before the divider](gallery/understood-joiner-panel.svg)

### Correlative

A correlative conjunction is a pair whose first word comes before the
first conjunct: *both … and*, *either … or*. "Both friend and foe
applauded." *Both* is written beside *and*, joined to it by a short
dashed line.

<!-- example: correlative -->
```json
{
  "format": 2,
  "sentence": "Both friend and foe applauded.",
  "alternatives": [
    {
      "subject": {
        "conjuncts": [
          { "head": { "noun": "friend" } },
          { "head": { "noun": "foe" } }
        ],
        "joiners": [{ "conjunction": "and" }],
        "correlative": "Both"
      },
      "predicate": { "verb": { "words": ["applauded"] } }
    }
  ]
}
```

![friend above foe closing into the divider, and written down the dashed line, Both beside it joined by a short dashed line](gallery/correlative-panel.svg)

## Coordinated modifiers

Modifiers of one word may themselves be joined by conjunctions, as the
parts of a compound are: several adjectives, adverbs or phrases that
describe the word together. Pinnule calls them coordinated modifiers and
writes them as one modifier, `coordinated`, holding the joined
modifiers as its `conjuncts` and a joiner for each gap. The diagram
hangs each on its own slant from the word, side by side. One dashed line
crosses the slants about one and a half tall letters below the word's
line, and each gap's conjunction stands on it, *x* for an understood
one. The last modifier's word starts where it would if it hung alone;
the others start below the dashed line. If the last modifier's own word
has a modifier, as *very* in "young and very old", or an adverb on the
preposition of a last phrase, it starts below the dashed line as the
others do; no printed diagram shows one. A modifier of a whole phrase
hangs below the phrase's horizontal line and does not count. A modifier
that describes the word on its own hangs outside the dashed line.

### Coordinated adjectives

"The mental, moral, and muscular powers are improved by use." *mental*,
*moral* and *muscular* describe *powers* together; *The* describes it on
its own.

<!-- example: coordinated-adjectives -->
```json
{
  "format": 2,
  "sentence": "The mental, moral, and muscular powers are improved by use.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "powers" },
        "modifiers": [
          { "article": "The" },
          {
            "coordinated": {
              "conjuncts": [
                { "adjective": "mental" },
                { "adjective": "moral" },
                { "adjective": "muscular" }
              ],
              "joiners": [{ "understood": "and" }, { "conjunction": "and" }]
            }
          }
        ]
      },
      "predicate": {
        "verb": {
          "words": ["are", "improved"],
          "modifiers": [
            {
              "phrase": {
                "preposition": "by",
                "object": { "head": { "noun": "use" } }
              }
            }
          ]
        }
      }
    }
  ]
}
```

![The on a slant under powers, then mental, moral and muscular on three slants side by side, a dashed line crossing them with x and and standing on it](gallery/coordinated-adjectives-panel.svg)

### Coordinated adverbs

"Some men sin deliberately and presumptuously." Two adverbs, joined by
*and*, tell how they sin.

<!-- example: coordinated-adverbs -->
```json
{
  "format": 2,
  "sentence": "Some men sin deliberately and presumptuously.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "men" },
        "modifiers": [{ "adjective": "Some" }]
      },
      "predicate": {
        "verb": {
          "words": ["sin"],
          "modifiers": [
            {
              "coordinated": {
                "conjuncts": [
                  { "adverb": "deliberately" },
                  { "adverb": "presumptuously" }
                ],
                "joiners": [{ "conjunction": "and" }]
              }
            }
          ]
        }
      }
    }
  ]
}
```

![deliberately and presumptuously on two slants side by side under sin, a dashed line crossing them with and standing on it](gallery/coordinated-adverbs-panel.svg)

### Coordinated phrases

"The hero of the Book of Job came from a strange land and of a strange
parentage." Two whole phrases, each with its own preposition, are joined
by *and*. The first phrase's object hangs below the foot of the second
phrase's slant, so the two never cross.

<!-- example: coordinated-phrases -->
```json
{
  "format": 2,
  "sentence": "The hero of the Book of Job came from a strange land and of a strange parentage.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "hero" },
        "modifiers": [
          { "article": "The" },
          {
            "phrase": {
              "preposition": "of",
              "object": {
                "head": { "noun": "Book" },
                "modifiers": [
                  { "article": "the" },
                  {
                    "phrase": {
                      "preposition": "of",
                      "object": { "head": { "noun": "Job" } }
                    }
                  }
                ]
              }
            }
          }
        ]
      },
      "predicate": {
        "verb": {
          "words": ["came"],
          "modifiers": [
            {
              "coordinated": {
                "conjuncts": [
                  {
                    "phrase": {
                      "preposition": "from",
                      "object": {
                        "head": { "noun": "land" },
                        "modifiers": [
                          { "article": "a" },
                          { "adjective": "strange" }
                        ]
                      }
                    }
                  },
                  {
                    "phrase": {
                      "preposition": "of",
                      "object": {
                        "head": { "noun": "parentage" },
                        "modifiers": [
                          { "article": "a" },
                          { "adjective": "strange" }
                        ]
                      }
                    }
                  }
                ],
                "joiners": [{ "conjunction": "and" }]
              }
            }
          ]
        }
      }
    }
  ]
}
```

![from and of on slants side by side under came, a dashed line crossing them with and standing on it; parentage on of's horizontal, land on from's horizontal below it](gallery/coordinated-phrases-panel.svg)

## Name

A name of several words, such as *St. Paul*, *James I* or *Charter Oak*,
names one person, place or thing. Reed–Kellogg diagrams do not take a name
apart: it is written as one label, its words separated by spaces, where a
one-word noun would stand. An abbreviation keeps its period, as Reed and
Kellogg print it: *St. Paul*.

In "The old, historic Charter Oak was blown down.", *Charter Oak* is a
name, the head of the subject; *The*, *old* and *historic* describe it.

<!-- example: name -->
```json
{
  "format": 2,
  "sentence": "The old, historic Charter Oak was blown down.",
  "alternatives": [
    {
      "subject": {
        "head": { "name": ["Charter", "Oak"] },
        "modifiers": [
          { "article": "The" },
          { "adjective": "old" },
          { "adjective": "historic" }
        ]
      },
      "predicate": {
        "verb": { "words": ["was", "blown"], "modifiers": [{ "adverb": "down" }] }
      }
    }
  ]
}
```

![Charter Oak and was blown on the baseline; The, old and historic on slants under Charter Oak, down under was blown](gallery/name-panel.svg)

## Possessive

A possessive tells whose: *Elizabeth's* in *Elizabeth's favorite*, *his*
in *his book*. It describes a noun, as an adjective does, and is drawn the
same way, on a slant under the noun.

In "Elizabeth's favorite sailed.", *Elizabeth's* tells whose favorite.

<!-- example: possessive -->
```json
{
  "format": 2,
  "sentence": "Elizabeth's favorite sailed.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "favorite" },
        "modifiers": [{ "possessive": { "head": { "noun": "Elizabeth's" } } }]
      },
      "predicate": { "verb": { "words": ["sailed"] } }
    }
  ]
}
```

![favorite and sailed on the baseline, Elizabeth's on a slant under favorite](gallery/possessive-panel.svg)

A possessive may have words of its own that describe it: in *his Master's
breast*, *his* tells whose Master, so it describes *Master's*, not
*breast*. Such a word hangs from the possessive's slant, on a parallel
slant joined to it by a short leg, as a modifier of a modifier does.

In "John lay on his Master's breast.", *Master's* describes *breast*, and
*his* describes *Master's*.

<!-- example: nested-possessive -->
```json
{
  "format": 2,
  "sentence": "John lay on his Master's breast.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "John" } },
      "predicate": {
        "verb": {
          "words": ["lay"],
          "modifiers": [
            {
              "phrase": {
                "preposition": "on",
                "object": {
                  "head": { "noun": "breast" },
                  "modifiers": [
                    {
                      "possessive": {
                        "head": { "noun": "Master's" },
                        "modifiers": [
                          { "possessive": { "head": { "pronoun": "his" } } }
                        ]
                      }
                    }
                  ]
                }
              }
            }
          ]
        }
      }
    }
  ]
}
```

![on hangs from lay with breast on its horizontal; Master's on a slant under breast, his on a slant joined to Master's by a short leg](gallery/nested-possessive-panel.svg)

## Appositive

An appositive is a noun phrase set beside a noun to name the same person
or thing again, set off by commas: *the beloved disciple* in *John, the
beloved disciple, lay*. Reed–Kellogg diagrams write it after its noun on
the same line, in parentheses, with its own modifiers hanging under it;
the noun's modifiers stay under the noun.

In "John, the beloved disciple, lay on his Master's breast.", *disciple*
is the appositive of *John*, and *the* and *beloved* describe *disciple*.

<!-- example: appositive -->
```json
{
  "format": 2,
  "sentence": "John, the beloved disciple, lay on his Master's breast.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "John" },
        "appositive": {
          "head": { "noun": "disciple" },
          "modifiers": [{ "article": "the" }, { "adjective": "beloved" }]
        }
      },
      "predicate": {
        "verb": {
          "words": ["lay"],
          "modifiers": [
            {
              "phrase": {
                "preposition": "on",
                "object": {
                  "head": { "noun": "breast" },
                  "modifiers": [
                    {
                      "possessive": {
                        "head": { "noun": "Master's" },
                        "modifiers": [
                          { "possessive": { "head": { "pronoun": "his" } } }
                        ]
                      }
                    }
                  ]
                }
              }
            }
          ]
        }
      }
    }
  ]
}
```

![John, then ( disciple ) on the same baseline before lay; the and beloved on slants under disciple](gallery/appositive-panel.svg)

## Compound appositive

An appositive can itself be compound: two or more noun phrases joined by
a conjunction that together name the noun again, as *brain, blood, and
breath* name the *three wicks* in "The lamp of a man's life has three
wicks—brain, blood, and breath." Reed–Kellogg diagrams draw it as a fork
after the noun, inside a large pair of parentheses: the line runs from
the noun through "(" to the fork's point, each noun phrase stands on a
line of its own, and a dashed line between them carries the
conjunctions, "x" for one the sentence leaves out. Modifiers the
noun phrases share hang from the line between "(" and the point. On a
subject, the fork closes again and the line runs on through ")" to the
verb's divider.

<!-- example: compound-appositive -->
```json
{
  "format": 2,
  "sentence": "The lamp of a man's life has three wicks—brain, blood, and breath.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "lamp" },
        "modifiers": [
          { "article": "The" },
          {
            "phrase": {
              "preposition": "of",
              "object": {
                "head": { "noun": "life" },
                "modifiers": [
                  {
                    "possessive": {
                      "head": { "noun": "man's" },
                      "modifiers": [{ "article": "a" }]
                    }
                  }
                ]
              }
            }
          }
        ]
      },
      "predicate": {
        "verb": { "words": ["has"] },
        "directObject": {
          "head": { "noun": "wicks" },
          "modifiers": [{ "adjective": "three" }],
          "appositive": {
            "conjuncts": [
              { "head": { "noun": "brain" } },
              { "head": { "noun": "blood" } },
              { "head": { "noun": "breath" } }
            ],
            "joiners": [{ "understood": "and" }, { "conjunction": "and" }]
          }
        }
      }
    }
  ]
}
```

![Wicks follows has on the baseline, with three on a slant under it. Large parentheses surround the fork of brain, blood and breath, with x and and beside its dash.](gallery/compound-appositive-panel.svg)

## Relative clause

A relative clause is a clause, with its own subject and verb, that
describes a noun: *who painted the fence* in "The girl who painted the
fence smiled." The noun it describes is its antecedent, *girl*. Its
relative pronoun (*who*, *whom*, *which*, *that*, *what*) stands for the
antecedent inside the clause and does a job there: subject, object, or
object of a preposition. The diagram draws the clause on its own
baseline below, in the lighter line of a modifier, and joins it to its
antecedent by a dashed line that runs down the slant to the end of the
line holding the relative pronoun.

In the analysis, the clause is a modifier of the antecedent,
`{ "relativeClause": { "subject": …, "predicate": … } }`, written as a
sentence's clause is, and the relative pronoun is a head,
`{ "relative": "who" }`, in whatever slot it fills in the clause. A
relative clause holds exactly one relative word of its own: a relative
pronoun, or *whose*, *where* or *when* (below).

<!-- example: relative-clause -->
```json
{
  "format": 2,
  "sentence": "The girl who painted the fence smiled.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "girl" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": { "head": { "relative": "who" } },
              "predicate": {
                "verb": { "words": ["painted"] },
                "directObject": {
                  "head": { "noun": "fence" },
                  "modifiers": [{ "article": "the" }]
                }
              }
            }
          }
        ]
      },
      "predicate": { "verb": { "words": ["smiled"] } }
    }
  ]
}
```

![girl on the baseline before smiled, The on a slant under it; below, who | painted | fence on a lighter baseline, a dashed line running down from under girl to the end of who's stretch](gallery/relative-clause-panel.svg)

The relative pronoun may be the clause's object: in "The kite that Tom
flew soared.", *that* is what Tom flew.

<!-- example: relative-object -->
```json
{
  "format": 2,
  "sentence": "The kite that Tom flew soared.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "kite" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": { "head": { "name": ["Tom"] } },
              "predicate": {
                "verb": { "words": ["flew"] },
                "directObject": { "head": { "relative": "that" } }
              }
            }
          }
        ]
      },
      "predicate": { "verb": { "words": ["soared"] } }
    }
  ]
}
```

![kite before soared; below, Tom | flew | that, the dashed line running from under kite to the end of that's stretch](gallery/relative-object-panel.svg)

Or the object of a preposition inside the clause: in "The bench on which
we sat creaked.", *which* is the object of *on*, and the dashed line
meets the end of the phrase's line.

<!-- example: relative-phrase-object -->
```json
{
  "format": 2,
  "sentence": "The bench on which we sat creaked.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "bench" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": { "head": { "pronoun": "we" } },
              "predicate": {
                "verb": {
                  "words": ["sat"],
                  "modifiers": [
                    {
                      "phrase": {
                        "preposition": "on",
                        "object": { "head": { "relative": "which" } }
                      }
                    }
                  ]
                }
              }
            }
          }
        ]
      },
      "predicate": { "verb": { "words": ["creaked"] } }
    }
  ]
}
```

![bench before creaked; below, we | sat, on on a slant under sat and which on its line, the dashed line running from under bench to the end of which's line](gallery/relative-phrase-object-panel.svg)

A relative pronoun the sentence leaves out is understood: in "The song
we heard pleased everyone.", the clause *we heard* means *we heard
(that)*. Write the pronoun the clause understands, wrapped as
`{ "understood": { "relative": "that" } }`; it is drawn in parentheses
and is not a word of the sentence. An antecedent the sentence leaves out
is written the same way, `{ "understood": { "noun": "thing" } }`, on a
noun phrase that holds the relative clause.

<!-- example: understood-relative -->
```json
{
  "format": 2,
  "sentence": "The song we heard pleased everyone.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "song" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": { "head": { "pronoun": "we" } },
              "predicate": {
                "verb": { "words": ["heard"] },
                "directObject": {
                  "head": { "understood": { "relative": "that" } }
                }
              }
            }
          }
        ]
      },
      "predicate": {
        "verb": { "words": ["pleased"] },
        "directObject": { "head": { "pronoun": "everyone" } }
      }
    }
  ]
}
```

![song before pleased | everyone; below, we | heard | (that), the dashed line running from under song to the end of (that)'s stretch](gallery/understood-relative-panel.svg)

### Relative possessive

*Whose* is the relative possessive: it joins its clause to the
antecedent and, inside the clause, tells whose. In "The boy whose kite
soared laughed.", *whose kite soared* describes *boy*, and *whose*
describes *kite*, the clause's subject. In the analysis it is
`{ "relative": "whose" }` among the clause's subject's `modifiers`. The
diagram hangs it on a slant under *kite*; the dashed line from under
*boy* ends left of the clause, and a dashed leg runs on from there to
the middle of *whose*'s slant. Pinnule draws *whose* only on its
clause's own subject so far.

<!-- example: relative-possessive -->
```json
{
  "format": 2,
  "sentence": "The boy whose kite soared laughed.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "boy" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": {
                "head": { "noun": "kite" },
                "modifiers": [{ "relative": "whose" }]
              },
              "predicate": { "verb": { "words": ["soared"] } }
            }
          }
        ]
      },
      "predicate": { "verb": { "words": ["laughed"] } }
    }
  ]
}
```

![boy before laughed; below, kite | soared, whose on a slant under kite, the dashed line from under boy ending left of the clause and a dashed leg running on to the middle of whose's slant](gallery/relative-possessive-panel.svg)

### Relative adverb

*Where* and *when* can be relative adverbs: they join their clause to
the antecedent and, inside the clause, tell where or when of its verb.
In "The field where we played flooded.", *where we played* describes
*field*, and *where* describes *played*. In the analysis it is
`{ "relative": "where" }` among the clause's verb's `modifiers`; *when*
is written the same way. The diagram stands *where* on a slant above the
clause's line, before *played*, and the dashed line continues that slant
straight up to *field*. Pinnule draws it only on its clause's own verb,
not on a compound predicate.

<!-- example: relative-adverb -->
```json
{
  "format": 2,
  "sentence": "The field where we played flooded.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "field" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": { "head": { "pronoun": "we" } },
              "predicate": {
                "verb": {
                  "words": ["played"],
                  "modifiers": [{ "relative": "where" }]
                }
              }
            }
          }
        ]
      },
      "predicate": { "verb": { "words": ["flooded"] } }
    }
  ]
}
```

![field before flooded; below, we | played, where on a slant standing above the line before played, the dashed line from under field continuing that slant](gallery/relative-adverb-panel.svg)

## Alternative analysis

Some sentences can be read in more than one way, and nothing in the
sentence settles which. An analysis then holds several alternatives, each
a complete analysis of the same sentence, and Pinnule draws each one.

In "French teachers protest.", *French* can be an adjective (the teachers
are French) or an attributive noun (they teach French).

<!-- example: alternatives -->
```json
{
  "format": 2,
  "sentence": "French teachers protest.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "teachers" },
        "modifiers": [{ "adjective": "French" }]
      },
      "predicate": { "verb": { "words": ["protest"] } }
    },
    {
      "subject": {
        "head": { "noun": "teachers" },
        "modifiers": [{ "noun": "French" }]
      },
      "predicate": { "verb": { "words": ["protest"] } }
    }
  ]
}
```

![First reading, French as an adjective: French on a slant under teachers](gallery/alternatives/1-panel.svg)

![Second reading, French as an attributive noun: the same drawing](gallery/alternatives/2-panel.svg)

Both readings put *French* on a slant under *teachers*, so the two
drawings are identical. The analyses still differ, in the category of
*French*; Reed–Kellogg notation draws an adjective and an attributive noun
the same way.

## What Pinnule cannot draw yet

The current phase draws only the constructs above. These come later:

- joined modifiers with a correlative (*both quickly and quietly*);
- clauses other than relative clauses: a second subject and verb joined
  to the first (*it rains, and the river rises*), a clause brought in by
  *when* as a conjunction (*when it rains, we stay in*) or by *where* as
  one (*we camp where the river bends*), and a clause in a noun's place,
  a free relative (*where we sat was cold*) or an indirect question (*I
  know where he lives*); *whose*
  anywhere but on its clause's own subject (*the man whose car I
  borrowed*); *whose*, *where* or *when* on a compound predicate (*the
  town where we met and married*); a relative adverb left out and
  understood (*the day we met*); two relative clauses on one
  noun, joined relative clauses, and a relative clause on an appositive
  or shared by joined nouns; a relative pronoun inside joined modifiers
  (*to whom and with whom*) or anywhere inside one of the joined words
  of a compound part (*Ann and whom*, *friends of whom and Ann*);
- a phrase as a complement (*is in the garden*), an adjective complement
  described by a phrase (*full of courage*), a complement introduced by
  *as*, and a phrase or a verbal raised on a pedestal as a complement;
- verbals: participles, gerunds and infinitives (*to swim*);
- an appositive of an appositive, a compound appositive on one part of
  a compound, or a correlative in a compound appositive, and a compound
  possessor (*John and Mary's house*);
- understood elements other than a relative pronoun or its antecedent,
  such as the *you* of a command;
- indirect objects (*gave her a book*).

As each phase adds constructs, this primer adds a section for each term
they bring.
