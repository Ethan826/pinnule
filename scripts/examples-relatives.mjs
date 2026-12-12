// The examples gate's relative-clause constructs (P3-T02b ruling 7,
// P3-T02c ruling 8: "whose" on its clause's own subject, "where" or
// "when" on its clause's own single verb, each `{ "relative": … }` among
// the modifiers, judged by its position, not its word),
// which scripts/examples-constructs.mjs adds to the constructs it
// requires by name: each with what it must show and the check that it
// does, read from an example's JSON v2. A relative clause is `{
// "relativeClause": { "subject", "predicate" } }` among a noun's
// modifiers; its relative word is the head `{ "relative": "who" }`, or an
// understood one, `{ "understood": { "relative": "that" } }`. Only the
// relative clauses in the sentence's own clause count, each judged by its
// own level, outside the relative clauses nested in it: an example whose
// relative stands only in a clause nested deeper, or in another role, is
// not one of these.
// Blind spot: as the gate's, it judges the shape of the JSON only; the
// compiled check decodes the example first.

const listOf = (value) => Array.isArray(value) ? value : []
const isObject = (value) => typeof value === "object" && value !== null
const categoryOf = (word) => isObject(word) &&
  Object.keys(word).length === 1 ? Object.keys(word)[0] : undefined

// Every object in a value, itself first, outside the relative clauses
// nested in it.
const ownObjects = (value) => Array.isArray(value)
  ? value.flatMap(ownObjects)
  : !isObject(value) ? []
  : [value, ...Object.entries(value).filter(([key]) => key !==
    "relativeClause").flatMap(([, inner]) => ownObjects(inner))]
// The relative clauses a clause holds at its own level.
const relativesOf = (clause) => ownObjects(clause)
  .map((node) => node.relativeClause).filter(isObject)
const anyRelative = (shows) => (analysis) => listOf(analysis?.alternatives)
  .some((clause) => relativesOf(clause).some(shows))
// A head that is a written relative pronoun, or an understood one.
const isRelative = (head) => categoryOf(head) === "relative" &&
  typeof head.relative === "string"
const isUnderstoodRelative = (head) => categoryOf(head) === "understood" &&
  isRelative(head.understood)
// A predicate's parts: the predicate itself, or each conjunct of a
// compound one.
const partsOf = (predicate) => !isObject(predicate) ? []
  : Array.isArray(predicate.conjuncts) ? predicate.conjuncts.filter(isObject)
  : [predicate]
// A modifier that is a relative possessive or a relative adverb, `{
// "relative": "whose" }` (P3-T02c ruling 2): its role is where it
// stands, not its word.
const isRelativeModifier = (modifier) => isRelative(modifier)
// The phrases a relative clause holds at its own level.
const phrasesOf = (clause) => ownObjects(clause)
  .filter((node) => categoryOf(node) === "phrase" && isObject(node.phrase))
  .map((node) => node.phrase)

// Each relative-clause construct's name, what it must show, and the check.
export const relativeConstructs = {
  "relative-clause": ["a relative clause whose own subject is a relative " +
    "pronoun", anyRelative((clause) => isRelative(clause?.subject?.head))],
  "relative-object": ["a relative clause whose own direct object is a " +
    "relative pronoun", anyRelative((clause) => partsOf(clause?.predicate)
    .some((part) => isRelative(part?.directObject?.head)))],
  "relative-phrase-object": ["a relative clause with a relative pronoun " +
    "as the object of a phrase of its own", anyRelative((clause) =>
    phrasesOf(clause).some((phrase) => isRelative(phrase.object?.head)))],
  "understood-relative": ["a relative clause whose own relative is " +
    "understood", anyRelative((clause) => ownObjects(clause)
    .some((node) => isUnderstoodRelative(node.head)))],
  "relative-possessive": ["a relative clause whose own subject has a " +
    "relative possessive among its modifiers", anyRelative((clause) =>
    listOf(clause?.subject?.modifiers).some(isRelativeModifier))],
  "relative-adverb": ["a relative clause whose own verb, not compound, has " +
    "a relative adverb among its modifiers", anyRelative((clause) =>
    !Array.isArray(clause?.predicate?.conjuncts) &&
    listOf(clause?.predicate?.verb?.modifiers).some(isRelativeModifier))],
}
