# Worked examples

Each example follows the procedure in [SKILL.md](SKILL.md): the verb, then
the subject, then the object, then the modifiers. Each analysis is
complete and passes `check` and `render`.

## A noun as subject

"Love conquers." The verb is *conquers*. Who or what conquers? *Love*, a
noun, which is the subject's head. Nothing receives the action, so there
is no direct object, and no word modifies anything.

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

## A pronoun as subject

"She sings." The verb is *sings*. Who sings? *She*, a pronoun: it stands
in for a person's name.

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

## A verb of several words

"Birds are singing." The verb is *are singing*: the helping verb *are*
and the main verb *singing* together. Both go in `verb`, in the order the
sentence has them.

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

## An article

"The bell rang." The verb is *rang*; what rang is the *bell*. *The* points
out which bell: it is an article and modifies *bell*. It keeps its
capital letter.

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

## An adjective

"Tall trees sway." The verb is *sway*; what sways is *trees*. *Tall*
describes the trees: an adjective modifying *trees*.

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

## An attributive noun

"The cold November rain is falling." The verb is *is falling*. What is
falling? The *rain*. Three words describe it: the article *The*, the
adjective *cold*, and *November*, a noun used to describe another noun.
*November* stays a `noun`; it is the slot, a modifier, that says it
describes.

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

## An adverb

"The leaves fall quietly." The verb is *fall*; what falls is *leaves*,
with the article *The*. *Quietly* tells how they fall: an adverb, which
goes in the predicate's `modifiers`, not the subject's.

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

## A direct object

"Dogs chase cats." The verb is *chase*; who chases is *Dogs*. Dogs chase
whom or what? *Cats*: the direct object, written as a noun phrase in
`directObject`.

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

## A direct object with a modifier

"Clear thinking makes clear writing." The verb is *makes*. What makes?
*Thinking*, a noun here, described by the adjective *Clear*. Makes what?
*Writing*, the direct object, described by its own adjective *clear*. Each
modifier hangs from the head it describes. *Clear* and *clear* differ in
their capital letter, so each is written as the sentence writes it.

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
