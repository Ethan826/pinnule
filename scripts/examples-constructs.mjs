// The constructs the examples gate (scripts/examples.mjs) requires by name,
// each with what it must show and the check that it does, read from an
// example's JSON v2. A word's category is the one key of its object
// (P2-T01 ruling 1); `modifiers` and `directObject` may be left out. An
// adjective's or an adverb's word may be an object whose `modifiers` are
// adverbs, to any depth (P2-T02 ruling 1); a noun's or a verb's modifier
// may be `{ "phrase": { "preposition", "object", "modifiers" } }`, whose
// preposition may be a word object with adverbs, whose object is a noun
// phrase with its own modifiers and phrases, and whose `modifiers` are the
// adverbs of the whole phrase (P2-T03 ruling 1); and modifiers may be
// `{ "coordinated": { "conjuncts", "joiners" } }`, whose conjuncts are
// walked as modifiers (P2-T04b ruling 1). A name, a possessive and an
// appositive (P2-T05 ruling 7) are looked for in every object of a
// clause, so one standing where the format refuses it still counts here;
// a compound appositive (P2-T05b ruling 7) is too, except where the
// format refuses it or refuses, unread, a field that holds it.
// Blind spot: it judges the shape of the JSON only, never whether the
// analysis is grammatically right or the format reads it where it
// stands; the compiled check decodes it first.

import * as complements from "./examples-complements.mjs"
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
// A bare clause: a noun subject, its appositive left out or null, a one-word
// verb, no modifiers, object or complement (round 2, F5; correction 2, F4).
const bare = (clause) => headIs("noun")(clause) &&
  verbWords(clause).length === 1 && modifiersOf(clause).length === 0 &&
  !hasObject(clause) && !complements.writesComplement(clause?.predicate) &&
  (clause?.subject?.appositive ?? null) === null
// A word object's own adverbs: an adjective's, an adverb's, a preposition's.
const wordModifiers = (word) => isObject(word) ? listOf(word.modifiers) : []
const innerOf = (entry) => categoryOf(entry) === "phrase" ? []
  : wordModifiers(entry?.[categoryOf(entry)])
// The phrase a modifier holds, if it is one.
const phraseIn = (entry) => categoryOf(entry) === "phrase" &&
  isObject(entry.phrase) ? [entry.phrase] : []
// The coordination a modifier holds, if it is one: `{ "coordinated": {
// "conjuncts", "joiners" } }` among a noun's or a verb's modifiers
// (P2-T04b ruling 1).
const coordinatedIn = (entry) => categoryOf(entry) === "coordinated" &&
  isObject(entry.coordinated) ? [entry.coordinated] : []
// What hangs inside a modifier: a word's adverbs, a phrase's adverbs of
// its preposition, of itself, and its object's modifiers, or a
// coordination's conjuncts.
const nestedOf = (entry) => [...innerOf(entry), ...phraseIn(entry)
  .flatMap((phrase) => [...wordModifiers(phrase.preposition),
    ...listOf(phrase.modifiers), ...nominalModifiers(phrase.object)]),
  ...coordinatedIn(entry).flatMap((node) => listOf(node.conjuncts))]
// The modifiers of a noun phrase, or of each conjunct of a compound of
// them and its shared modifiers (P2-T04 ruling 1).
const nominalModifiers = (part) => !isObject(part) ? []
  : Array.isArray(part.conjuncts) ? [...listOf(part.shared),
    ...part.conjuncts.flatMap(nominalModifiers)]
  : listOf(part.modifiers)
// The modifiers of a predicate: its verb's and its object's, or each
// part's of a compound, its shared modifiers and its shared object's.
const predicateModifiers = (predicate) => !isObject(predicate) ? []
  : Array.isArray(predicate.conjuncts) ? [...listOf(predicate.shared),
    ...predicate.conjuncts.flatMap(predicateModifiers),
    ...nominalModifiers(predicate.sharedObject)]
  : [...listOf(predicate.verb?.modifiers),
    ...nominalModifiers(predicate.directObject)]
// The modifiers a clause holds at its top, in every supported location:
// its subject's, its predicate's, a compound's conjuncts' and shared ones.
const clauseModifiers = (clause) => [...nominalModifiers(clause?.subject),
  ...predicateModifiers(clause?.predicate)]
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
// Every compound in a value, with the field it stands under: a
// `conjuncts` form of a nominal or a predicate (P2-T04 ruling 1), found
// wherever it stands, in a phrase's object or a part's object as well,
// and never a coordination of modifiers, which stands under
// `coordinated` (P2-T04b, review round 1, F3).
const coordinationsIn = (value, field) => Array.isArray(value)
  ? value.flatMap((item) => coordinationsIn(item, field))
  : !isObject(value) ? []
  : [...(Array.isArray(value.conjuncts) && field !== "coordinated"
    ? [{ field, node: value }] : []),
    ...Object.entries(value).flatMap(([key, inner]) =>
      coordinationsIn(inner, key))]
const anyCoordination = (shows) => anyWith((clause) =>
  coordinationsIn(clause, "").some(shows))
const isCompound = (value) => isObject(value) && Array.isArray(value.conjuncts)
  && value.conjuncts.length >= 2
const underField = (...fields) => ({ field, node }) =>
  fields.includes(field) && isCompound(node)
const joinerKinds = ({ node }) => listOf(node.joiners).map(categoryOf)
// A coordination of modifiers, at any depth and in every supported
// location, a compound's conjuncts and shared modifiers included (review
// round 1, F4), two or more of whose conjuncts are of the category.
const coordinatedModifiers = (category) => anyWith((clause) =>
  everyModifier(clauseModifiers(clause)).flatMap(coordinatedIn).some((node) =>
    categories(listOf(node.conjuncts))
      .filter((found) => found === category).length >= 2))

// Every object in a value, at any depth, itself first (P2-T05 ruling 7): a
// name, a possessive and an appositive may stand wherever a noun phrase
// or a noun's modifier does, so their checks look everywhere.
const objectsIn = (value) => Array.isArray(value)
  ? value.flatMap(objectsIn)
  : !isObject(value) ? []
  : [value, ...Object.values(value).flatMap(objectsIn)]
// A noun phrase's head that is a name: `{ "name": [ "St.", "Paul" ] }`,
// one string or more (P2-T05 ruling 1).
const isNameHead = (node) => isObject(node.head) &&
  categoryOf(node.head) === "name" && Array.isArray(node.head.name) &&
  node.head.name.length > 0 &&
  node.head.name.every((word) => typeof word === "string")
// A noun's modifier that is a possessive with a head (ruling 3).
const isPossessive = (node) => categoryOf(node) === "possessive" &&
  isObject(node.possessive) && isObject(node.possessive.head)
// A possessive among a possessive's own modifiers.
const isNestedPossessive = (node) => isPossessive(node) &&
  listOf(node.possessive.modifiers).some(isPossessive)
// A noun phrase with an appositive that has a head (ruling 4).
const hasAppositive = (node) => isObject(node.head) &&
  isObject(node.appositive) && isObject(node.appositive.head)
const anywhere = (shows) => (analysis) => alternativesOf(analysis)
  .some((clause) => objectsIn(clause).some(shows))
// A value in the `conjuncts` form, whatever the count.
const inConjunctsForm = (value) => isObject(value) &&
  Array.isArray(value.conjuncts)
// The appositives a compound appositive's conjuncts, or a simple
// appositive, carry: each refused (ruling 5).
const appositivesOnAppositive = (appositive) => inConjunctsForm(appositive)
  ? listOf(appositive.conjuncts).map((conjunct) => conjunct?.appositive)
  : isObject(appositive) ? [appositive.appositive] : []
// What a possessive holds that the format refuses (P2-T05 ruling 3): a
// compound possessor whole, an appositive on it, and a phrase or a
// coordination among its modifiers.
const refusedInPossessive = (possessive) => !isObject(possessive) ? []
  : inConjunctsForm(possessive) ? [possessive]
  : [possessive.appositive, ...listOf(possessive.modifiers).filter((entry) =>
    ["phrase", "coordinated"].includes(categoryOf(entry)))]
// The fields under a node that the format refuses unread, at their own
// path (ruling 5): an appositive in the `conjuncts` form on a conjunct of
// a fork; any appositive on an appositive or on a compound appositive's
// conjunct; and what a possessive refuses.
const refusedUnder = (node) => [
  ...listOf(node.conjuncts).map((conjunct) => conjunct?.appositive)
    .filter(inConjunctsForm),
  ...appositivesOnAppositive(node.appositive),
  ...refusedInPossessive(node.possessive)].filter(isObject)
// A noun phrase whose appositive is in the `conjuncts` form, two or more
// (P2-T05b ruling 7), wherever the format reads it: never inside a field
// it refuses unread, the appositive itself included. A phrase's object
// inside a refused host's drawn modifiers is a new host, and counts.
const refusedObjects = (clause) => objectsIn(clause).flatMap(refusedUnder)
  .flatMap(objectsIn)
const hasCompoundAppositive = (clause) => objectsIn(clause).some((node) =>
  isObject(node.head) && isCompound(node.appositive) &&
  !refusedObjects(clause).includes(node.appositive))

// Each required example's name, what it must show, and the check.
export const constructs = {
  "noun-subject": ["a noun head, a one-word verb, no modifiers anywhere, " +
    "no appositive, object or complement", (analysis) => alternativesOf(
      analysis).length > 0 && alternativesOf(analysis).every(bare)],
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
  "compound-subject": ["a subject of two or more conjuncts",
    anyWith((clause) => isCompound(clause?.subject))],
  "compound-predicate": ["a predicate of two or more conjuncts",
    anyWith((clause) => isCompound(clause?.predicate))],
  "shared-object": ["a compound predicate with a shared object",
    anyWith((clause) => isCompound(clause?.predicate) &&
      isObject(clause.predicate.sharedObject))],
  "compound-object": ["a direct object of two or more conjuncts",
    anyCoordination(underField("directObject", "sharedObject"))],
  "compound-phrase-object": ["a phrase whose object has two or more " +
    "conjuncts", anyCoordination(underField("object"))],
  "shared-modifier": ["a compound with a shared modifier",
    anyCoordination(({ node }) => listOf(node.shared).length > 0)],
  "understood-joiner": ["a compound with an understood joiner",
    anyCoordination((found) => joinerKinds(found).includes("understood"))],
  correlative: ["a compound with a correlative",
    anyCoordination(({ node }) => typeof node.correlative === "string")],
  "coordinated-adjectives": ["two or more adjectives coordinated among " +
    "a word's modifiers", coordinatedModifiers("adjective")],
  "coordinated-adverbs": ["two or more adverbs coordinated among a word's " +
    "modifiers", coordinatedModifiers("adverb")],
  "coordinated-phrases": ["two or more phrases coordinated among a word's " +
    "modifiers", coordinatedModifiers("phrase")],
  name: ["a name of one or more words as a noun phrase's head",
    anywhere(isNameHead)],
  possessive: ["a possessive among a noun's modifiers",
    anywhere(isPossessive)],
  "nested-possessive": ["a possessive among a possessive's modifiers",
    anywhere(isNestedPossessive)],
  appositive: ["a noun phrase with an appositive", anywhere(hasAppositive)],
  "compound-appositive": ["a noun phrase, no conjunct, appositive or " +
    "possessive, with an appositive of two or more conjuncts",
  anyWith(hasCompoundAppositive)],
  ...complements.complementConstructs,
}
