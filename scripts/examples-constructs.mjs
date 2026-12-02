// The constructs the examples gate (scripts/examples.mjs) requires by name,
// each with what it must show and the check that it does, read from an
// example's JSON v2. A word's category is the one key of its object
// (P2-T01 ruling 1); `modifiers` and `directObject` may be left out. An
// adjective's or an adverb's word may be an object whose `modifiers` are
// adverbs, to any depth (P2-T02 ruling 1); a noun's or a verb's modifier
// may be `{ "phrase": { "preposition", "object", "modifiers" } }`, whose
// preposition may be a word object with adverbs, whose object is a noun
// phrase with its own modifiers and phrases, and whose `modifiers` are the
// adverbs of the whole phrase (P2-T03 ruling 1). Blind spot: it judges the
// shape of the JSON only, never whether the analysis is grammatically
// right; the compiled check decodes it first.

export const listOf = (value) => Array.isArray(value) ? value : []
export const alternativesOf = (analysis) => listOf(analysis?.alternatives)
const isObject = (value) => typeof value === "object" && value !== null
const categoryOf = (word) => isObject(word) &&
  Object.keys(word).length === 1 ? Object.keys(word)[0] : undefined
const objectOf = (clause) => clause?.predicate?.directObject
const hasObject = (clause) => isObject(objectOf(clause))
const verbOf = (clause) => clause?.predicate?.verb
const verbWords = (clause) => listOf(verbOf(clause)?.words)
const modifiersOf = (clause) => [clause?.subject, verbOf(clause),
  objectOf(clause)].flatMap((part) => listOf(part?.modifiers))
const categories = (words) => words.map(categoryOf)
const anyWith = (shows) => (analysis) => alternativesOf(analysis).some(shows)
const modifier = (category) =>
  anyWith((clause) => categories(modifiersOf(clause)).includes(category))
const headIs = (category) => (clause) =>
  categoryOf(clause?.subject?.head) === category
const bare = (clause) => headIs("noun")(clause) &&
  verbWords(clause).length === 1 && modifiersOf(clause).length === 0 &&
  !hasObject(clause)
// A word object's own adverbs: an adjective's, an adverb's, a preposition's.
const wordModifiers = (word) => isObject(word) ? listOf(word.modifiers) : []
const innerOf = (entry) => categoryOf(entry) === "phrase" ? []
  : wordModifiers(entry?.[categoryOf(entry)])
// The phrase a modifier holds, if it is one.
const phraseIn = (entry) => categoryOf(entry) === "phrase" &&
  isObject(entry.phrase) ? [entry.phrase] : []
// What hangs inside a modifier: a word's adverbs, or a phrase's adverbs of
// its preposition, of itself, and its object's modifiers.
const nestedOf = (entry) => [...innerOf(entry), ...phraseIn(entry)
  .flatMap((phrase) => [...wordModifiers(phrase.preposition),
    ...listOf(phrase.modifiers), ...listOf(phrase.object?.modifiers)])]
// Every modifier in a tree, nested ones included, and every phrase.
const everyModifier = (entries) =>
  entries.flatMap((entry) => [entry, ...everyModifier(nestedOf(entry))])
const phrasesOf = (clause) => everyModifier(modifiersOf(clause))
  .flatMap(phraseIn)
const modifiedWord = (category) => anyWith((clause) =>
  everyModifier(modifiersOf(clause)).some((entry) =>
    categoryOf(entry) === category &&
    categories(innerOf(entry)).includes("adverb")))
// Every noun phrase: the subject, the object, and each phrase's object.
const nounPhrasesOf = (clause) => [clause?.subject, objectOf(clause),
  ...phrasesOf(clause).map((phrase) => phrase.object)].filter(isObject)
const holdsPhrase = (words) => categories(listOf(words)).includes("phrase")
const holdsAdverb = (words) => categories(listOf(words)).includes("adverb")
const anyPhrase = (shows) => anyWith((clause) => phrasesOf(clause).some(shows))

// Each required example's name, what it must show, and the check.
export const constructs = {
  "noun-subject": ["a noun head, a one-word verb, no modifiers anywhere " +
    "and no direct object", (analysis) => alternativesOf(analysis)
    .length > 0 && alternativesOf(analysis).every(bare)],
  "pronoun-subject": ["a pronoun head in the subject",
    anyWith(headIs("pronoun"))],
  "verb-phrase": ["a verb of two or more words",
    anyWith((clause) => verbWords(clause).length >= 2)],
  article: ["an article modifier", modifier("article")],
  adjective: ["an adjective modifier", modifier("adjective")],
  "attributive-noun": ["a noun modifier", modifier("noun")],
  adverb: ["an adverb among the verb's modifiers", anyWith((clause) =>
    categories(listOf(verbOf(clause)?.modifiers)).includes("adverb"))],
  "direct-object": ["a direct object", anyWith(hasObject)],
  "object-modifiers": ["a direct object with at least one modifier",
    anyWith((clause) => listOf(objectOf(clause)?.modifiers).length > 0)],
  alternatives: ["two or more alternatives",
    (analysis) => alternativesOf(analysis).length >= 2],
  "adverb-of-adjective": ["an adjective with an adverb modifier",
    modifiedWord("adjective")],
  "adverb-of-adverb": ["an adverb with an adverb modifier",
    modifiedWord("adverb")],
  "phrase-on-noun": ["a prepositional phrase among a noun's modifiers",
    anyWith((clause) => nounPhrasesOf(clause)
      .some((phrase) => holdsPhrase(phrase.modifiers)))],
  "phrase-on-verb": ["a prepositional phrase among the verb's modifiers",
    anyWith((clause) => holdsPhrase(verbOf(clause)?.modifiers))],
  "nested-phrase": ["a phrase whose object has a phrase among its " +
    "modifiers", anyPhrase((phrase) => holdsPhrase(phrase.object?.modifiers))],
  "adverb-of-phrase": ["an adverb among a phrase's own modifiers",
    anyPhrase((phrase) => holdsAdverb(phrase.modifiers))],
  "adverb-of-preposition": ["a preposition with an adverb modifier",
    anyPhrase((phrase) => holdsAdverb(wordModifiers(phrase.preposition)))],
}
