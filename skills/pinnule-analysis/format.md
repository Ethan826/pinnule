# The analysis format

An analysis is one JSON object in format 2. Its shape mirrors the
grammar: a field names a grammatical function (subject, verb, object),
and each word sits under its category: `{ "noun": "rain" }` is the noun
*rain*. Every example in [examples.md](examples.md) is a complete analysis
that passes the check; copy the shape from there.

A field that holds nothing may be left out. A missing `modifiers` means
none, and so does `"modifiers": []` or `"modifiers": null`. A missing
`directObject` means none, and so does `"directObject": null`. A subject,
a direct object and the object of a preposition are each one object: a
noun phrase, or a compound of noun phrases in the `conjuncts` form
("Compound parts" below), never a bare list, which is refused. A field
Pinnule does not know is refused, not ignored, so a misspelled field fails
with its path.

## The document

| Field | Holds |
|---|---|
| `format` | The number `2`. A document without it is format 1, which Pinnule no longer reads. |
| `sentence` | The sentence exactly as written, with its capital letters and punctuation. |
| `alternatives` | A list of one or more analyses of the sentence. Write one unless the sentence is genuinely ambiguous (see SKILL.md). |

## An alternative

Each alternative is one simple sentence: one clause, with a subject and a
predicate.

| Field | Holds |
|---|---|
| `subject` | A noun phrase: who or what the sentence is about; or a compound of noun phrases ("Compound parts" below). |
| `predicate` | What the sentence says about the subject: a verb with its object and complement, or a compound of such parts ("Compound parts" below). |

## A predicate

| Field | Holds |
|---|---|
| `verb` | The verb, an object described below. |
| `directObject` | A noun phrase: what receives the action, or a compound of noun phrases ("Compound parts" below). Leave it out when there is none. |
| `subjectiveComplement` | An attribute of the subject after a verb that links the subject to it: *calm* in *The lake is calm* ("A complement" below). Leave it out when there is none. |
| `objectiveComplement` | An attribute of the direct object that completes the verb: *mayor* in *The voters named Ruth mayor* ("A complement" below). Only beside a `directObject`. Leave it out when there is none. |

## A complement

A complement completes the verb. A subjective complement follows a verb
that links the subject to a word describing or renaming it: *is*, *was*,
*seems*, *becomes*, *looks*, *tastes*, *grew*. An objective complement
follows a direct object and says what the verb makes, names, finds or
leaves it: *mayor* in *named Ruth mayor*, *green* in *painted the door
green*. A complement is an attribute, written one of these ways:

- a noun phrase, `{ "head": … }`, written as a direct object is, with its
  own modifiers and phrases;
- an adjective, `{ "adjective": "calm" }`, or the word object with its
  adverbs ("A word with modifiers" above): `{ "adjective": { "word":
  "calm", "modifiers": [{ "adverb": "very" }] } }`;
- two or more of these joined, `{ "conjuncts": [ … ], "joiners": [ … ] }`,
  each conjunct a noun phrase or an adjective, mixed as the sentence has
  them, with the joiners of "Compound parts" below and an optional
  `correlative`.

Pinnule draws a subjective complement after the verb and an objective
complement after the object, each behind a short line that stands on the
baseline and leans back toward the subject or the object. Each of these
is refused with its path: a prepositional phrase as a complement,
`{ "phrase": … }` ("a phrase as complement is not drawn yet"); an
`objectiveComplement` with no `directObject` ("an objective complement
needs a direct object"); a `subjectiveComplement` beside a
`directObject` or an `objectiveComplement` ("a subjective complement
takes no object"). An adjective complement takes adverbs only, so a
phrase that describes it (*full of courage*) or an introductory *as* is
refused as any word object's modifier other than an adverb is.

## A verb

| Field | Holds |
|---|---|
| `words` | A list of the verb's words, one or more, as strings: `["conquers"]`, `["is", "falling"]`. Helping verbs are part of the verb. |
| `modifiers` | A list of the words and phrases that modify the verb, each written `{ "adverb": "quietly" }`, or with its own modifiers as a word object ("A word with modifiers" below), or `{ "phrase": … }` ("A prepositional phrase" below), or several of these joined as `{ "coordinated": … }` ("Coordinated modifiers" below). Leave it out when there are none. |

## A noun phrase

The subject, the direct object and the object of a preposition are noun
phrases.

| Field | Holds |
|---|---|
| `head` | The main word, written `{ "noun": "rain" }` or `{ "pronoun": "she" }`; or a name of several words, `{ "name": ["St.", "Paul"] }` ("A name" below). |
| `modifiers` | A list of the words and phrases that describe the head, each written `{ "article": "The" }`, `{ "adjective": "cold" }` or `{ "noun": "November" }`, or `{ "possessive": … }` ("A possessive" below), or `{ "phrase": … }` ("A prepositional phrase" below), or several joined as `{ "coordinated": … }` ("Coordinated modifiers" below); an adjective with its own modifiers is a word object ("A word with modifiers" below). Leave it out when there are none. |
| `appositive` | A second noun phrase that names the head again, set off by commas in the sentence: *the beloved disciple* in "John, the beloved disciple, lay on his Master's breast.", or several joined, in the `conjuncts` form: *brain, blood, and breath* ("An appositive" below). Leave it out when there is none. |

## A word

A head and every modifier are written the same way: an object with
exactly one key, the word's category, whose value is the word exactly as
it appears in the sentence, with the same capital letters and without the
punctuation around it. `{ "adjective": "cold" }` is the adjective *cold*.

Each place takes only its own categories. A head is `noun`, `pronoun`
or `name`. A noun's modifiers are `article`, `adjective`, `noun`,
`phrase`, `coordinated` or `possessive`; a verb's modifiers are `adverb`,
`phrase` or `coordinated`.
`{ "adverb": "quietly" }` among a noun's modifiers is refused, with its
path and the categories that place takes. An object with two keys, or
none, is refused the same way.

## A word with modifiers

An adjective or an adverb may itself be modified by adverbs: *highly* in
*highly enjoyable*, *very* in *very quietly*. Write the modified word as
an object in place of its string, with the word and a list of its
modifiers, each an adverb:

| Field | Holds |
|---|---|
| `word` | The adjective or adverb itself, as written: `"quietly"`. |
| `modifiers` | A list of the adverbs that modify it, each written `{ "adverb": "very" }`. Leave it out when there are none. |

`{ "adverb": { "word": "quietly", "modifiers": [{ "adverb": "very" }] } }`
is *quietly* modified by *very*. The string is the short form of a word
nothing modifies: `{ "adverb": "quietly" }` and `{ "adverb": { "word":
"quietly" } }` mean the same. A modifier may have modifiers of its own,
nested up to 32 levels below the subject's, object's or verb's modifier:
in "We now travel still more rapidly.", *still* modifies *more*, which
modifies *rapidly*, so *still* is written inside *more*'s object, which is
inside *rapidly*'s. A 33rd level is refused with its path and "nested
deeper than 32". Phrases count toward the same 32 levels: a modifier of a
phrase's object, its preposition or the phrase itself lies one level
below the phrase.

Only an adverb modifies an adjective, an adverb or a preposition, so a
word object's `modifiers` take `adverb` and nothing else. A word object
under `article` or under a noun's `noun` is refused with its path and "not
supported yet (Phase 2)": Pinnule cannot draw a modified article or
attributive noun.

## A prepositional phrase

A prepositional phrase is a preposition and its object, with the
object's own modifiers: *of the musical note*, *upon the rapidity of
vibration*. It modifies a noun or the verb, and is written among that
word's modifiers as `{ "phrase": { … } }`, with these fields:

| Field | Holds |
|---|---|
| `preposition` | The preposition as written, a string: `"of"`. When an adverb modifies the preposition alone (*just* in *just below the Falls*), a word object: `{ "word": "below", "modifiers": [{ "adverb": "just" }] }`. |
| `object` | A noun phrase: the object of the preposition, with its own `modifiers`, which may hold further phrases; or a compound of noun phrases ("Compound parts" below). |
| `modifiers` | A list containing at most one adverb that modifies the whole phrase (*only* in *only in the atmosphere*), as `{ "adverb": "only" }`. Leave it out when there is none. Its adverb may have modifiers of its own. |

A phrase inside another phrase's object is written among that object's
modifiers: *of vibration* in *upon the rapidity of vibration* goes in
`object.modifiers` of the *upon* phrase. A phrase without `object` is
refused with its path, and so is any category but `adverb` in a phrase's
`modifiers`. A compound object (*in Egypt and India*) is written in the
`conjuncts` form below, as the phrase's `object`.

## A name

A name of several words, the name of one person, place or thing, is one
head: *St. Paul*, *James I*, *Charter Oak*. Write it as
`{ "name": ["St.", "Paul"] }`, a list of its words in order, each as
written. Pinnule draws it as one label, its words joined by single
spaces, wherever a one-word noun would stand, and does not analyze its
inside. A one-word name is accepted, but write a one-word proper noun as
a noun: `{ "noun": "Nero" }`. An empty list, an empty word and a word
holding a space of any kind (a thin space included) are each refused
with its path. [examples.md](examples.md),
"A name", works one through.

A name of several words that describes another noun, as *Hudson River*
does in *the Hudson River steamers*, is not a head, and a modifier holds
one word, so it cannot be one `name`. Write each of its words as an
attributive noun, in order: `{ "noun": "Hudson" }, { "noun": "River" }`.
Reed and Kellogg draw it this way, each word on its own slant under the
noun (*Key* to *Higher Lessons*, p. 45). It is the notation's own form,
not an approximation: do not decline a sentence for it.
[examples.md](examples.md), "A name that describes a noun", works one
through.

## A possessive

A possessive is a word that tells whose: *Elizabeth's* in *Elizabeth's
favorite*, *his* in *his Master's breast*, *King James's* in *King
James's translation*. It describes a noun, so it is written among that
noun's modifiers as `{ "possessive": { … } }`, with these fields:

| Field | Holds |
|---|---|
| `head` | The possessive word as written, a noun, a pronoun or a name: `{ "noun": "Elizabeth's" }`, `{ "pronoun": "his" }`, `{ "name": ["King", "James's"] }`. |
| `modifiers` | The words that describe the possessive itself, each an `article`, an `adjective` (with its own adverbs, as any adjective), a `noun` or another `possessive`: *A* on *fool's* in *A fool's bolt*, *his* on *Master's* in *his Master's breast*. Leave it out when there are none. |

Pinnule draws a possessive on a slant under its noun, as an adjective is
drawn, and each of its modifiers on a parallel slant joined to it by a
short leg. Possessives nest up to the 32 levels of "A word with
modifiers" above, each possessive one level below the word it modifies.
Each of these is refused with its path and "not drawn yet": a phrase or
a coordination among a possessive's modifiers, an `appositive` on a
possessive, a compound possessor (`conjuncts` in place of `head`), and a
possessive among the conjuncts of coordinated modifiers.
[examples.md](examples.md), "A possessive" and "A possessive of a
possessive", works two through.

## An appositive

An appositive is a noun phrase that names the same person or thing as the
noun before it, set off by commas: *the beloved disciple* in "John, the
beloved disciple, lay on his Master's breast." Write it as the noun
phrase's `appositive`, a noun phrase with its own `head` and `modifiers`.
Pinnule writes it after the noun on the same line, in parentheses, its
modifiers hanging under its own word and always between the parentheses;
the noun's modifiers stay under the noun. An appositive may stand on a
subject, a direct object, the object of a preposition or one conjunct of
a compound.

An appositive may be compound: *brain, blood, and breath* in "The lamp of
a man's life has three wicks—brain, blood, and breath." Write it in the
`conjuncts` form of "Compound parts" below, in place of the noun phrase:
`conjuncts`, two or more noun phrases; `joiners`, one per gap; and
`shared`, the modifiers that describe the conjuncts together, if any
("the ancient port and fortress": *the* and *ancient* are shared).
Pinnule draws it as a fork after the noun, inside large parentheses. A
compound appositive may stand on a subject, a direct object or the object
of a preposition, but not on one conjunct of a compound.

Each of these is refused with its path and "not drawn yet": an
appositive on an appositive, simple or compound; an appositive on a
conjunct of a compound appositive; a compound appositive on a conjunct of
a compound; and a `correlative` in a compound appositive.
[examples.md](examples.md), "An appositive" and "A compound appositive",
works one of each through.

## A relative clause

A relative clause is one of a noun phrase's `modifiers`:
`{ "relativeClause": { "subject": …, "predicate": … } }`, its clause
written as an alternative is. Its relative pronoun is a head,
`{ "relative": "who" }`, in the slot it fills inside the clause: the
subject, a direct object, a complement or a phrase's object. A word the
sentence leaves out wraps the head it stands for, `{ "understood": {
"relative": "that" } }`; it is drawn in parentheses and is not a word of
the sentence. Only a relative pronoun may be understood, or the noun a
relative clause describes, `{ "understood": { "noun": "thing" } }` on
the noun phrase that holds the clause. In place of a relative pronoun,
the clause's relative word may be the relative possessive *whose*,
`{ "relative": "whose" }` among the `modifiers` of the clause's own
subject, or the relative adverb *where* or *when*, `{ "relative":
"where" }` among the `modifiers` of the clause's own verb; the key is the
same, and where it stands says which it is.

Each relative clause holds exactly one relative word of its own (a
relative pronoun, *whose*, *where* or *when*), outside the clauses nested
in it, and a relative word stands nowhere else. Each of these is refused
with its path: a relative clause with no relative word or with two; a
relative word outside a relative clause, or inside an appositive or a
possessive (*whose* written as a possessive's head is told to be written
among the noun's modifiers instead); a relative word inside a
`coordinated` modifier, or anywhere inside one of a compound's
`conjuncts` (heading it, or in a phrase on it); *whose* anywhere but
among the clause's own subject's modifiers; *where* or *when* on a
compound predicate; two relative clauses on one noun; a relative clause
among joined modifiers, on an appositive, or among a compound's `shared`
modifiers; and any other understood word. An understood word must be a
word as a written one is: not empty, with no space.
[examples.md](examples.md), "A relative clause" and the sections after
it, works them through.

## Compound parts

Where two or more words or groups fill one place, joined by a conjunction,
the place holds a compound: *James and John* as the subject, *study and
recite* as the predicate, *grammar and arithmetic* as an object, *Egypt
and India* as a phrase's object. Write it as an object with these fields
in place of the noun phrase or the predicate:

| Field | Holds |
|---|---|
| `conjuncts` | The joined items in the sentence's order, two or more. In a subject, an object or a phrase's object, each is a noun phrase, never itself a compound. In a predicate, each is a part: `{ "verb": …, "directObject": … }`, the object left out when the part has none, with a complement if it has one ("A complement" above). |
| `joiners` | One joiner for each gap between conjuncts, in order: `{ "conjunction": "and" }` for a conjunction the sentence writes, `{ "understood": "and" }` for one it leaves out, where a comma stands for it. |
| `correlative` | The first word of a correlative pair, as written: `"Both"` in *Both friend and foe*. Leave it out when there is none. |
| `shared` | A list of the modifiers that describe the whole compound, not one conjunct: `[{ "adjective": "Anxious" }]` in *Anxious wives, sisters, and mothers*. A noun compound's take a noun's categories, a predicate's a verb's. Leave it out when there are none; written, it holds one or more. |
| `sharedObject` | In a predicate only: an object every part shares, a noun phrase or a compound: *grammar and arithmetic* in *James and John study and recite grammar and arithmetic*. A part with an object of its own beside it is refused. Leave it out when there is none. |
| `sharedComplement` | In a predicate only: a subjective complement every part shares, an attribute ("A complement" above): *fresh* in *The bread looked and smelled fresh*. Leave it out when there is none. |

An understood joiner is not a word of the sentence, so the check does not
look for it there; a written joiner and a correlative are, and must be.
Each failure names its path: fewer than two conjuncts at `conjuncts`, a
count of joiners other than one per gap at `joiners`, an empty `shared`
at `shared`, a part's own object beside a shared one at that part's
`directObject`, and a field of the other form (`head` beside `conjuncts`)
as unknown. Beside a `sharedComplement`, a part's own complement is
refused at its path ("no complement of its own beside the shared
complement"), and so is a part's own object ("a subjective complement
takes no object"); a `sharedComplement` beside a `sharedObject` is
refused at `sharedComplement`; an `objectiveComplement` on a part of a
predicate with a `sharedObject` is refused at its path ("an objective
complement on a shared object is not drawn yet"). A single part has no
`sharedComplement`: written there, it is an unknown field.

## Coordinated modifiers

Two or more modifiers of one word may be joined by conjunctions: the
adjectives *mental, moral, and muscular* of *powers*, the adverbs
*deliberately and presumptuously* of *sin*, the phrases *from a strange
land and of a strange parentage* of *came*. Write them as one modifier
of that word, `{ "coordinated": { … } }`, with these fields:

| Field | Holds |
|---|---|
| `conjuncts` | The joined modifiers in the sentence's order, two or more, each written as it would be alone. Under a noun each is an `adjective`, a `noun` or a `phrase`, mixed as the sentence has them; under the verb each is an `adverb` or a `phrase`. |
| `joiners` | One joiner for each gap between conjuncts, in order, as in a compound: `{ "conjunction": "and" }` or `{ "understood": "and" }`. |

A modifier that describes the word on its own, not as one of the joined
words, stays outside the coordination, as *The* does in *The mental,
moral, and muscular powers*. Each of these is refused with its path, and
reported with whatever else fails: fewer than two conjuncts, a count of
joiners other than one per gap, an `article` as a conjunct ("an article
cannot be coordinated"), a `coordinated` inside a conjunct ("a
coordination cannot hold a coordination"), a `correlative` ("a
correlative on modifiers is not drawn yet"), and a category the place
does not take, such as an `adverb` among a noun's conjuncts.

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
- `name`: the name of one person, place or thing written in several
  words (*St. Paul*, *James I*), as a list of its words ("A name" above).

A modifier of a head may be:

- `article`: *a*, *an* or *the*, and nothing else.
- `adjective`: a word that describes a noun or pronoun or limits it
  (*cold*, *clear*, *tall*). Traditional grammar also counts limiting
  words such as *this*, *that*, *some*, *every*, *each* and numbers such
  as *two* as adjectives.
- `noun`: a noun used to describe another noun, called an attributive
  noun (*November* in *November rain*, *stone* in *stone wall*).
- `possessive`: a word that tells whose (*Mary's*, *his*, *my*), with
  its own modifiers ("A possessive" above).
- `phrase`: a prepositional phrase that describes the head (*of the
  musical note* in *the pitch of the musical note*).

A modifier of the verb may be:

- `adverb`: a word that tells how, when, where or how often the action
  happens (*quietly*, *now*, *here*, *often*, *not*).
- `phrase`: a prepositional phrase that tells how, when or where (*into
  silent noon* in *died into silent noon*).

A preposition is a word that relates its object to the word the phrase
modifies: *of*, *in*, *upon*, *into*, *at*, *by*, *below*, *across*. It is
written in the phrase's `preposition` field, with no category key.

A modifier of an adjective, an adverb, a preposition or a whole phrase
may be:

- `adverb`: a word that tells how much or in what way (*very*,
  *extremely*, *highly*, *more*, *still*, *too*, *just*, *only*), written
  among the modifiers of the word or phrase it modifies ("A word with
  modifiers" and "A prepositional phrase" above).

## Keys for later

Format 2 reserves a word written as an object under `article` or a
noun's `noun` (`{ "article": { "word": "The" } }`) for a construct
Pinnule cannot draw yet. It is refused with its path and "not supported
yet (Phase 2)". Decline a sentence that needs one.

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
- An abbreviation keeps its period: write `"St."` and `"Mr."` as the
  sentence prints them. A word may end in one period when the sentence
  writes that word with a period right after it; the check compares it
  without the period, and the drawing keeps it (*St. Paul*). A word
  ending in any other of the marks listed above, or in two periods
  (`"Paul,"`, `"St.."`), is refused as malformed. A word ending in one
  period that the sentence does not print after it is reported as a
  mismatch.
- A word holds none of the seven separators above and is never empty.

<!-- example: quoted-word -->
```json
{
  "format": 2,
  "sentence": "'Birds' fly.",
  "alternatives": [
    {
      "subject": { "head": { "noun": "'Birds'" } },
      "predicate": { "verb": { "words": ["fly"] } }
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
