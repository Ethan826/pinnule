# Worked examples

Each example follows the procedure in [SKILL.md](SKILL.md): the verb, then
the subject, then the object, then the modifiers. Each analysis is
complete and passes `check` and `render`.

## A noun as subject

"Love conquers." The verb is *conquers*. Who or what conquers? *Love*, a
noun, which is the subject's head. Nothing receives the action, so there
is no direct object, and no word modifies anything: `modifiers` and
`directObject` are left out.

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

## A pronoun as subject

"She sings." The verb is *sings*. Who sings? *She*, a pronoun: it stands
in for a person's name.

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

## A verb of several words

"Birds are singing." The verb is *are singing*: the helping verb *are*
and the main verb *singing* together. Both go in the verb's `words`, in
the order the sentence has them.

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

## An article

"The bell rang." The verb is *rang*; what rang is the *bell*. *The* points
out which bell: it is an article and modifies *bell*. It keeps its
capital letter.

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

## An adjective

"Tall trees sway." The verb is *sway*; what sways is *trees*. *Tall*
describes the trees: an adjective modifying *trees*.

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

## An attributive noun

"The cold November rain is falling." The verb is *is falling*. What is
falling? The *rain*. Three words describe it: the article *The*, the
adjective *cold*, and *November*, a noun used to describe another noun.
*November* stays a `noun`; it is the slot, a modifier, that says it
describes.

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

## An adverb

"The leaves fall quietly." The verb is *fall*; what falls is *leaves*,
with the article *The*. *Quietly* tells how they fall: an adverb, which
goes in the verb's `modifiers`, not the subject's.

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

## An adverb that modifies an adjective

"A highly enjoyable entertainment was provided." The verb is *was
provided*; what was provided is the *entertainment*. *A* and *enjoyable*
describe it. *Highly* does not describe the entertainment: it tells how
enjoyable it was, so it modifies the adjective *enjoyable*. The adjective
becomes a word object, with *highly* among its `modifiers`.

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

## An adverb that modifies an adverb

"We now travel still more rapidly." The verb is *travel*; who travels is
*We*. *Now* tells when we travel and *rapidly* how: both modify the
verb. *More* tells how rapidly, so it modifies *rapidly*, and *still*
tells how much more, so it modifies *more*. Each modified adverb is a
word object holding the adverb that modifies it, so *still* sits inside
*more*, which sits inside *rapidly*. *Now* modifies nothing else and
nothing modifies it, so it stays a string.

<!-- example: adverb-of-adverb -->
```json
{
  "format": 2,
  "sentence": "We now travel still more rapidly.",
  "alternatives": [
    {
      "subject": { "head": { "pronoun": "We" } },
      "predicate": {
        "verb": {
          "words": ["travel"],
          "modifiers": [
            { "adverb": "now" },
            {
              "adverb": {
                "word": "rapidly",
                "modifiers": [
                  {
                    "adverb": {
                      "word": "more",
                      "modifiers": [{ "adverb": "still" }]
                    }
                  }
                ]
              }
            }
          ]
        }
      }
    }
  ]
}
```

## A direct object

"Dogs chase cats." The verb is *chase*; who chases is *Dogs*. Dogs chase
whom or what? *Cats*: the direct object, written as a noun phrase in
`directObject`.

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

## A direct object with a modifier

"Clear thinking makes clear writing." The verb is *makes*. What makes?
*Thinking*, a noun here, described by the adjective *Clear*. Makes what?
*Writing*, the direct object, described by its own adjective *clear*. Each
modifier hangs from the head it describes. *Clear* and *clear* differ in
their capital letter, so each is written as the sentence writes it.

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

## Two readings of one sentence

"French teachers protest." The verb is *protest*, and the subject's head
is *teachers*. *French* can describe them in two ways, and the sentence
alone does not say which: they are French (an adjective), or they teach
French (an attributive noun). So the analysis gives both, the first being
the reading you judge more likely. Render it with `--out-dir`; it draws
two files. Both drawings put *French* on a slant under *teachers*, so they
look the same, but the analyses differ.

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

## A prepositional phrase on a noun

"The first astronomical observatory in Europe was erected at Seville by
the Saracens." (Reed and Kellogg, *Higher Lessons in English*, Lesson 17.)
The verb is *was erected*; what was erected? The *observatory*. Which
observatory? The one *in Europe*: a prepositional phrase, the preposition
*in* and its object *Europe*, that describes *observatory*, so it is
written among *observatory*'s modifiers, after the article and the
adjectives, as the sentence orders them. *at Seville* and *by the
Saracens* tell where and by whom it was erected, so they modify the verb.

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

## A prepositional phrase on the verb

"The breezy morning died into silent noon." The morning died where, or
into what? *into silent noon*: a phrase that modifies the verb, so it is
written among the verb's modifiers. Its object, *noon*, is a noun phrase
like any other and carries its own adjective, *silent*.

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

## A phrase inside a phrase

"The pitch of the musical note depends upon the rapidity of vibration."
*of the musical note* describes *pitch*. *upon the rapidity of vibration*
tells what the pitch depends upon, so it modifies the verb; inside it,
*of vibration* describes *rapidity*, the object of *upon*, so it is
written among that object's modifiers. Ask of each phrase which word it
describes, and put it there, however deep.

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

## An adverb of a whole phrase

"Genius can breathe freely only in the atmosphere of freedom." *only*
limits the whole phrase *in the atmosphere of freedom*: genius breathes
freely there and nowhere else. An adverb that modifies a whole phrase is
written in the phrase's own `modifiers`, beside `preposition` and
`object`. The print draws one adverb of a whole phrase and no more.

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

## An adverb of a preposition

"The Suspension Bridge is stretched across the Niagara river just below
the Falls." *just* says how far below: it modifies the preposition
*below* alone, not the whole phrase. Write the preposition as a word
object with *just* among its modifiers, as an adjective or an adverb
carries its own adverbs. *Suspension* and *Niagara* are attributive nouns
here.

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

## A compound subject

"Cats and dogs play." Who plays? *Cats* and *dogs*: two nouns joined by
*and*, so the subject is compound. Write each conjunct as a noun phrase
in `conjuncts`, in the sentence's order, and the conjunction between
them in `joiners`, one for each gap.

<!-- example: compound-subject -->
```json
{
  "format": 2,
  "sentence": "Cats and dogs play.",
  "alternatives": [
    {
      "subject": {
        "conjuncts": [
          { "head": { "noun": "Cats" } },
          { "head": { "noun": "dogs" } }
        ],
        "joiners": [{ "conjunction": "and" }]
      },
      "predicate": { "verb": { "words": ["play"] } }
    }
  ]
}
```

## A compound predicate

"James studies grammar and recites poems." *James* does two things, each
with its own object, so the predicate is compound. Each conjunct is a
part, a verb and its own object, written as a simple predicate is.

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

## An object shared by a compound predicate

"James and John study and recite grammar and arithmetic." They study
what, and recite what? The same objects, *grammar and arithmetic*. Write
an object both verbs share once, as the predicate's `sharedObject`, and
give no part an object of its own. Here the shared object is compound
too.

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

Ask the same of a phrase that comes after a shared object. In "The
cobblers made and sold shoes for the whole town.", *for the whole town*
tells for whom they made and sold the shoes, not which shoes they were,
so it describes both verbs and goes in the predicate's `shared` list. In
"made and sold shoes of fine leather", *of fine leather* tells what kind
of shoes, so it would describe the object.

<!-- example: shared-object-and-phrase -->
```json
{
  "format": 2,
  "sentence": "The cobblers made and sold shoes for the whole town.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "cobblers" },
        "modifiers": [{ "article": "The" }]
      },
      "predicate": {
        "conjuncts": [
          { "verb": { "words": ["made"] } },
          { "verb": { "words": ["sold"] } }
        ],
        "joiners": [{ "conjunction": "and" }],
        "sharedObject": { "head": { "noun": "shoes" } },
        "shared": [
          {
            "phrase": {
              "preposition": "for",
              "object": {
                "head": { "noun": "town" },
                "modifiers": [{ "article": "the" }, { "adjective": "whole" }]
              }
            }
          }
        ]
      }
    }
  ]
}
```

## A compound object

"Dogs chase cats and squirrels." Dogs chase what? *cats* and
*squirrels*: the direct object is compound.

<!-- example: compound-object -->
```json
{
  "format": 2,
  "sentence": "Dogs chase cats and squirrels.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "Dogs" } },
      "predicate": {
        "verb": { "words": ["chase"] },
        "directObject": {
          "conjuncts": [
            { "head": { "noun": "cats" } },
            { "head": { "noun": "squirrels" } }
          ],
          "joiners": [{ "conjunction": "and" }]
        }
      }
    }
  ]
}
```

## A compound object of a preposition

"Cotton grows in Egypt and India." The phrase is *in Egypt and India*:
one preposition with a compound object. Write the conjuncts as the
phrase's `object`.

<!-- example: compound-phrase-object -->
```json
{
  "format": 2,
  "sentence": "Cotton grows in Egypt and India.",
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
                    { "head": { "noun": "India" } }
                  ],
                  "joiners": [{ "conjunction": "and" }]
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

## A modifier shared by a compound

"On Sundays the villagers rested and prayed." *On Sundays* tells when
they rested and when they prayed: it modifies both verbs. Write such a
modifier once, in the compound's `shared` list, not under either
conjunct. A word that describes only one conjunct goes among that
conjunct's own modifiers.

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

## An understood conjunction

"Anxious wives, sisters, and mothers wait for the news." Three nouns,
but only one *and*: between *wives* and *sisters* the comma stands for
an *and* the sentence leaves out. Write a written conjunction as
`{ "conjunction": "and" }` and one the sentence leaves out as
`{ "understood": "and" }`. *Anxious* describes all three, so it is
shared.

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

## A correlative

"Both friend and foe applauded." *Both … and* is a correlative pair.
Write the first word, *Both*, as the compound's `correlative`, and the
second, *and*, as its joiner.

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

## Coordinated adjectives

"The mental, moral, and muscular powers are improved by use." Which
powers? The *mental*, *moral* and *muscular* ones: three adjectives,
joined by conjunctions, that describe *powers* together. Write them as one
modifier, `{ "coordinated": … }`, among *powers*' modifiers, with the
adjectives as its `conjuncts` and one joiner per gap. The comma between
*mental* and *moral* stands for an *and* the sentence leaves out, so that
joiner is `understood`. *The* describes *powers* on its own, not as one of
the joined words, so it stays an ordinary modifier beside the
coordination.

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

## Coordinated adverbs

"Some men sin deliberately and presumptuously." They sin how?
*deliberately and presumptuously*: two adverbs joined by *and*, both
modifying the verb. Write them as one coordinated modifier among the
verb's modifiers.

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

## Coordinated phrases

"The hero of the Book of Job came from a strange land and of a strange
parentage." He came from what? *from a strange land* and *of a strange
parentage*: two whole phrases, each with its own preposition, joined by
*and*. Write each as a phrase among the coordination's `conjuncts`. Do not
confuse this with one preposition before a compound object (*in Egypt and
India*), which is one phrase whose `object` is compound.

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

## A name

"The old, historic Charter Oak was blown down." The verb is *was blown*,
and *down* tells where, so it is an adverb of the verb. What was blown
down? *Charter Oak*: the name of one tree, written in two words. A name
is one head, `{ "name": ["Charter", "Oak"] }`, its words in order, and
Pinnule writes it as one label, "Charter Oak". *The*, *old* and
*historic* describe it, as they would a one-word noun. Keep an
abbreviation's period: *St. Helena* is `["St.", "Helena"]`.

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

## A name that describes a noun

"The Hudson River steamers sail at noon." What sails? The *steamers*.
*Hudson River* is a name, but here it describes the steamers, telling
which ones, as an attributive noun would. A modifier holds one word, so
write each word of the name as an attributive noun, in order, after
*The*. Reed and Kellogg draw such a name this way, each word on its own
slant; it is the notation's form, not a reason to decline.

<!-- example: name-modifier -->
```json
{
  "format": 2,
  "sentence": "The Hudson River steamers sail at noon.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "steamers" },
        "modifiers": [
          { "article": "The" },
          { "noun": "Hudson" },
          { "noun": "River" }
        ]
      },
      "predicate": {
        "verb": {
          "words": ["sail"],
          "modifiers": [
            {
              "phrase": {
                "preposition": "at",
                "object": { "head": { "noun": "noon" } }
              }
            }
          ]
        }
      }
    }
  ]
}
```

## A possessive

"Elizabeth's favorite sailed." The verb is *sailed*; who sailed? The
*favorite*, the head. Whose favorite? *Elizabeth's*: a possessive, a word
that tells whose. It describes *favorite*, so it goes among *favorite*'s
modifiers as `{ "possessive": { "head": { "noun": "Elizabeth's" } } }`,
the word written with its apostrophe and *s*. A possessive pronoun such
as *his* or *my* is written `{ "pronoun": "his" }` in the same place.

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

## A possessive of a possessive

"John lay on his Master's breast." *On his Master's breast* is a phrase
on *lay*. Whose breast? The *Master's*, a possessive of *breast*. Whose
Master? *His*: a possessive that describes *Master's*, not *breast*, so it
goes among the possessive's own `modifiers`. Pinnule hangs *his* on a
slant joined to *Master's* by a short leg, as it hangs *very* from
*quietly*.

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

## A compound appositive

"The lamp of a man's life has three wicks—brain, blood, and breath." What
has three wicks? *The lamp*, described by *of a man's life*, in which *a*
describes the possessive *man's*. *Brain, blood, and breath* name the
wicks again: a compound appositive. Write it as *wicks*' `appositive` in
the `conjuncts` form, one noun phrase per conjunct, and one joiner per
gap; the sentence writes no conjunction between *brain* and *blood*, so
that joiner is understood. Pinnule draws it as a fork after *wicks*, in
large parentheses. Modifiers that describe all the conjuncts together go
in its `shared` list.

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

## A subjective complement

"Rome was the capital of an empire." The verb is *was*. What was? *Rome*.
Was what? *The capital*: not something Rome acts on, but what Rome is.
*Was* links the subject to a word that renames it, so *capital* is the
subjective complement, not an object, written as a noun phrase in the
part's `subjectiveComplement`, with its own modifiers: *the*, and the
phrase *of an empire*, which tells which capital. Pinnule draws it after
the verb behind a short line that leans back toward the subject. An
adjective is written the same way, `{ "adjective": "calm" }`, in "The
lake is calm."

<!-- example: subjective-complement -->
```json
{
  "format": 2,
  "sentence": "Rome was the capital of an empire.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "Rome" } },
      "predicate": {
        "verb": { "words": ["was"] },
        "subjectiveComplement": {
          "head": { "noun": "capital" },
          "modifiers": [
            { "article": "the" },
            {
              "phrase": {
                "preposition": "of",
                "object": {
                  "head": { "noun": "empire" },
                  "modifiers": [{ "article": "an" }]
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

## A compound complement

"The coach was patient and kind." *Was* links *coach* to two adjectives
joined by *and*: the complement is compound, written in the `conjuncts`
form with one joiner per gap, each conjunct an adjective. A noun phrase
may stand among the conjuncts too, as the sentence has it. Pinnule draws
the complement as a fork opening after the leaning line.

<!-- example: compound-complement -->
```json
{
  "format": 2,
  "sentence": "The coach was patient and kind.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "coach" },
        "modifiers": [{ "article": "The" }]
      },
      "predicate": {
        "verb": { "words": ["was"] },
        "subjectiveComplement": {
          "conjuncts": [{ "adjective": "patient" }, { "adjective": "kind" }],
          "joiners": [{ "conjunction": "and" }]
        }
      }
    }
  ]
}
```

## A complement shared by a compound predicate

"The old bridge looked and felt solid." Two verbs, *looked* and *felt*,
share one subject: the predicate is compound. *Solid* describes the
bridge after both, so it is the complement they share, written once as
the predicate's `sharedComplement`, and not in either part. Pinnule
closes the fork of the verbs again before the leaning line, as it does
before a shared object.

<!-- example: shared-complement -->
```json
{
  "format": 2,
  "sentence": "The old bridge looked and felt solid.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "bridge" },
        "modifiers": [{ "article": "The" }, { "adjective": "old" }]
      },
      "predicate": {
        "conjuncts": [
          { "verb": { "words": ["looked"] } },
          { "verb": { "words": ["felt"] } }
        ],
        "joiners": [{ "conjunction": "and" }],
        "sharedComplement": { "adjective": "solid" }
      }
    }
  ]
}
```

## An objective complement

"The voters named Ruth mayor." The verb is *named*; who named is
*voters*. Named whom? *Ruth*, the direct object. *Mayor* is not a second
object: it completes *named* by saying what Ruth became, so it is the
objective complement, written in `objectiveComplement` beside the
`directObject`. Pinnule draws it after the object, behind a short line
that leans back toward the object. Without a direct object an objective
complement is refused.

<!-- example: objective-complement -->
```json
{
  "format": 2,
  "sentence": "The voters named Ruth mayor.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "voters" },
        "modifiers": [{ "article": "The" }]
      },
      "predicate": {
        "verb": { "words": ["named"] },
        "directObject": { "head": { "noun": "Ruth" } },
        "objectiveComplement": { "head": { "noun": "mayor" } }
      }
    }
  ]
}
```

## A relative clause

"The boy who found the key laughed." The verb is *laughed*; who
laughed is *boy*. *Who found the key* has a subject and a verb of its
own, and it describes *boy*: it is a relative clause, written as a
modifier of *boy*, `{ "relativeClause": … }`, with a subject and a
predicate as a sentence's clause has. Inside it, *who* stands for *boy*
and is the clause's subject, a `relative` head. Pinnule draws the clause
on its own lighter baseline below and joins *boy* to the end of *who*'s
stretch with a dotted line. A relative clause holds exactly one relative
word of its own: a relative pronoun, *whose*, *where* or *when*.

<!-- example: relative-clause -->
```json
{
  "format": 2,
  "sentence": "The boy who found the key laughed.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "boy" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": { "head": { "relative": "who" } },
              "predicate": {
                "verb": { "words": ["found"] },
                "directObject": {
                  "head": { "noun": "key" },
                  "modifiers": [{ "article": "the" }]
                }
              }
            }
          }
        ]
      },
      "predicate": { "verb": { "words": ["laughed"] } }
    }
  ]
}
```

## A relative pronoun as object

"The letter that Anne wrote arrived." In *that Anne wrote*, the subject
is *Anne*; wrote what? *That*, which stands for *letter*. The relative
pronoun is the clause's direct object, so it is written there, as a
`relative` head.

<!-- example: relative-object -->
```json
{
  "format": 2,
  "sentence": "The letter that Anne wrote arrived.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "letter" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": { "head": { "name": ["Anne"] } },
              "predicate": {
                "verb": { "words": ["wrote"] },
                "directObject": { "head": { "relative": "that" } }
              }
            }
          }
        ]
      },
      "predicate": { "verb": { "words": ["arrived"] } }
    }
  ]
}
```

## A relative pronoun after a preposition

"The house in which they lived burned." In *in which they lived*, the
subject is *they* and the verb *lived*; *in which* is a phrase on
*lived*, and *which*, standing for *house*, is the phrase's object.
Write the phrase among the clause's verb's modifiers, its object a
`relative` head.

<!-- example: relative-phrase-object -->
```json
{
  "format": 2,
  "sentence": "The house in which they lived burned.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "house" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": { "head": { "pronoun": "they" } },
              "predicate": {
                "verb": {
                  "words": ["lived"],
                  "modifiers": [
                    {
                      "phrase": {
                        "preposition": "in",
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
      "predicate": { "verb": { "words": ["burned"] } }
    }
  ]
}
```

## An understood relative pronoun

"The cake she baked vanished." *She baked* describes *cake*, but no
relative pronoun is written: *she baked (that)*. Write the pronoun the
clause understands where it belongs, wrapped as `{ "understood": {
"relative": "that" } }`. Pinnule draws it in parentheses, and it is not
a word of the sentence. An antecedent the sentence leaves out ("She took
what was offered": she took *(thing)* what was offered) is written the same
way, `{ "understood": { "noun": "thing" } }`, on the noun phrase that
holds the relative clause; nothing else may be understood yet.

<!-- example: understood-relative -->
```json
{
  "format": 2,
  "sentence": "The cake she baked vanished.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "cake" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": { "head": { "pronoun": "she" } },
              "predicate": {
                "verb": { "words": ["baked"] },
                "directObject": {
                  "head": { "understood": { "relative": "that" } }
                }
              }
            }
          }
        ]
      },
      "predicate": { "verb": { "words": ["vanished"] } }
    }
  ]
}
```

"The woman whose dog barked smiled." *Whose* joins the clause *whose dog
barked* to *woman*, and inside the clause it modifies *dog*, the clause's
subject. Write it as `{ "relative": "whose" }` among the clause's
subject's `modifiers`. Pinnule hangs it on a slant under *dog*, and the
connector from under *woman* ends left of the clause, where a dotted leg
runs on to the slant's middle. "Whose" is drawn only among the modifiers of its clause's own
subject for now.

<!-- example: relative-possessive -->
```json
{
  "format": 2,
  "sentence": "The woman whose dog barked smiled.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "woman" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": {
                "head": { "noun": "dog" },
                "modifiers": [{ "relative": "whose" }]
              },
              "predicate": { "verb": { "words": ["barked"] } }
            }
          }
        ]
      },
      "predicate": { "verb": { "words": ["smiled"] } }
    }
  ]
}
```

"The house where we lived burned." *Where* joins *where we lived* to
*house*, and inside the clause it modifies the verb *lived*. Write it as
`{ "relative": "where" }` among the clause's verb's `modifiers`; *when*
("the year when it rained") is written the same way. Pinnule stands it on
a slant above the clause's line before the verb, and the connector
continues that slant up to *house*. It is drawn only on its clause's own
verb, and not on a compound predicate.

<!-- example: relative-adverb -->
```json
{
  "format": 2,
  "sentence": "The house where we lived burned.",
  "alternatives": [
    {
      "subject": {
        "head": { "noun": "house" },
        "modifiers": [
          { "article": "The" },
          {
            "relativeClause": {
              "subject": { "head": { "pronoun": "we" } },
              "predicate": {
                "verb": {
                  "words": ["lived"],
                  "modifiers": [{ "relative": "where" }]
                }
              }
            }
          }
        ]
      },
      "predicate": { "verb": { "words": ["burned"] } }
    }
  ]
}
```

## An appositive

"John, the beloved disciple, lay on his Master's breast." Who lay? *John*.
*The beloved disciple*, set off by commas, names John again: it is an
appositive, a noun phrase beside a noun that means the same person. Write
it as *John*'s `appositive`, with its own head, *disciple*, and its own
modifiers, *the* and *beloved*. Pinnule writes it after *John* in
parentheses, "( disciple )", with *the* and *beloved* hanging under
*disciple*; a modifier of *John* would hang under *John*.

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
