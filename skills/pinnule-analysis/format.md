# The analysis format

An analysis is one JSON object. Its shape mirrors the grammar: a field
names a grammatical function (subject, verb, object), and each word says
its own category (noun, adjective and so on). Every example in
[examples.md](examples.md) is a complete analysis that passes the check;
copy the shape from there.

Every field below is required, even when it is empty. A field Pinnule does
not know is refused, not ignored. Categories are lowercase strings.

## The document

| Field | Holds |
|---|---|
| `sentence` | The sentence exactly as written, with its capital letters and punctuation. |
| `alternatives` | A list of one or more analyses of the sentence. Write one unless the sentence is genuinely ambiguous (see SKILL.md). |

## An alternative

Each alternative is one simple sentence: one clause, with a subject and a
predicate.

| Field | Holds |
|---|---|
| `subject` | A noun phrase: who or what the sentence is about. |
| `predicate` | What the sentence says about the subject. |

## A predicate

| Field | Holds |
|---|---|
| `verb` | A list of the verb's words, one or more, as strings: `["conquers"]`, `["is", "falling"]`. Helping verbs are part of the verb. |
| `modifiers` | A list of the words that modify the verb, each a word with category `adverb`. Write `[]` when there are none. |
| `directObject` | A noun phrase: what receives the action. Write `null` when there is none. |

## A noun phrase

The subject and the direct object are noun phrases.

| Field | Holds |
|---|---|
| `head` | The main word, as a word with category `noun` or `pronoun`. |
| `modifiers` | A list of the words that describe the head, each a word with category `article`, `adjective` or `noun`. Write `[]` when there are none. |

## A word

A head and every modifier are written the same way:
`{ "word": "rain", "category": "noun" }`.

| Field | Holds |
|---|---|
| `word` | The word exactly as it appears in the sentence, with the same capital letters and without the punctuation around it. |
| `category` | The word's part of speech, one of those below. |

## Categories

A head may be:

- `noun`: a word that names a person, place, thing or idea (*rain*,
  *Mary*, *thinking*). A word ending in *-ing* that names an activity is a
  noun when it behaves like any other noun: it may take an article or an
  adjective, as *Clear* describes *thinking* in "Clear thinking makes
  clear writing." It is a verbal, which Pinnule cannot draw yet, when it
  still acts as a verb inside its phrase, taking its own direct object or
  an adverb: *Reading books* in "Reading books helps." or *Running
  quickly* in "Running quickly tires me." Decline a sentence like those.
- `pronoun`: a word that stands in for a noun (*I*, *you*, *she*, *it*,
  *we*, *they*, *someone*).

A modifier of a head may be:

- `article`: *a*, *an* or *the*, and nothing else.
- `adjective`: a word that describes a noun or pronoun or limits it
  (*cold*, *clear*, *tall*). Traditional grammar also counts limiting
  words such as *this*, *that*, *some*, *every*, *each* and numbers such
  as *two* as adjectives.
- `noun`: a noun used to describe another noun, called an attributive
  noun (*November* in *November rain*, *stone* in *stone wall*).

A modifier of the verb may be:

- `adverb`: a word that tells how, when, where or how often the action
  happens (*quietly*, *now*, *here*, *often*, *not*). Only an adverb that
  modifies the verb itself is drawable; an adverb that modifies an
  adjective or another adverb (*very*, *extremely*) is not.

## The rules the check enforces

- Each word of the sentence appears in the tree exactly as many times as
  it appears in the sentence: a word written twice in the sentence is
  written twice in the tree, once in each place it belongs.
- The sentence is split into words at these seven characters and nowhere
  else: the space, the tab, the line feed, the carriage return, the
  no-break space (U+00A0), the em dash (—, U+2014) and the en dash (–,
  U+2013).
- From each end of each piece, these fourteen characters are removed, and
  no others: `.` `,` `;` `:` `!` `?` `"` `“` `”` `(` `)` `[` `]` `…`.
- Every other character stays in the word, wherever it stands: the
  apostrophe and single quotation marks (`'`, `‘`, `’`), the hyphen, and
  any other mark. So *well-known* and *teachers'* are one word each.
- Copy each word with those characters still on it. In `'Birds' fly.`
  the subject's word is `'Birds'`, quotation marks included, and writing
  `Birds` fails the check, as in the example below. If a word with its
  marks still on would misrepresent the sentence, decline the sentence
  instead of trimming the word.
- Capital letters must match. In "The cat watches the bird.", the first
  article is `"The"` and the second `"the"`; to the check they are
  different words.
- A word holds none of the seven separators above and is never empty.

<!-- example: quoted-word -->
```json
{
  "sentence": "'Birds' fly.",
  "alternatives": [
    {
      "subject": {
        "head": { "word": "'Birds'", "category": "noun" },
        "modifiers": []
      },
      "predicate": { "verb": ["fly"], "modifiers": [], "directObject": null }
    }
  ]
}
```

Order is up to you, but keep the sentence's order: the verb's words in the
order they appear, and each list of modifiers in the order its words
appear. Pinnule draws them in the order you give.

A contraction such as *isn't* or *can't* is one written word that holds a
verb and the adverb *not*. Pinnule cannot split a written word, so decline
a sentence that needs one split.
