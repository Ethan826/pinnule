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
