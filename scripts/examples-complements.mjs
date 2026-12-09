// The examples gate's complement constructs (P3-T01 ruling 7), which
// scripts/examples-constructs.mjs adds to the constructs it requires by
// name: each with what it must show and the check that it does, read from
// an example's JSON v2. A complement is looked for on each predicate
// part, the predicate itself or each conjunct of a compound one, where the
// format reads `subjectiveComplement` and `objectiveComplement`, and a
// shared one on a compound predicate only.
// Blind spot: as the gate's, it judges the shape of the JSON only; the
// compiled check decodes the example first.

const listOf = (value) => Array.isArray(value) ? value : []
const isObject = (value) => typeof value === "object" && value !== null
const isCompound = (value) => isObject(value) && Array.isArray(value.conjuncts)
  && value.conjuncts.length >= 2
const anyWith = (shows) => (analysis) =>
  listOf(analysis?.alternatives).some(shows)

// A predicate's parts: the predicate itself, or each conjunct of a
// compound one.
const partsOf = (predicate) => !isObject(predicate) ? []
  : Array.isArray(predicate.conjuncts) ? predicate.conjuncts.filter(isObject)
  : [predicate]
const anyPart = (shows) => anyWith((clause) =>
  partsOf(clause?.predicate).some(shows))
// Every complement a predicate holds: each part's, of either kind, and a
// compound predicate's shared one.
const complementsOf = (clause) => [
  ...partsOf(clause?.predicate).flatMap((part) =>
    [part.subjectiveComplement, part.objectiveComplement]),
  ...(Array.isArray(clause?.predicate?.conjuncts)
    ? [clause.predicate.sharedComplement] : [])].filter(isObject)

// Whether the predicate writes a complement field, of any kind, with a
// value other than null: a bare clause writes none (P3-T01 correction 2,
// F4). It over-matches, counting a field the format would refuse.
export const writesComplement = (predicate) => ["subjectiveComplement",
  "objectiveComplement", "sharedComplement"].some((key) =>
  (predicate?.[key] ?? null) !== null)

// Each complement construct's name, what it must show, and the check.
export const complementConstructs = {
  "subjective-complement": ["a predicate part with a subjective complement",
    anyPart((part) => isObject(part.subjectiveComplement))],
  "compound-complement": ["a complement of two or more conjuncts",
    anyWith((clause) => complementsOf(clause).some(isCompound))],
  "shared-complement": ["a compound predicate with a shared complement",
    anyWith((clause) => isCompound(clause?.predicate) &&
      isObject(clause.predicate.sharedComplement))],
  "objective-complement": ["a predicate part with a direct object and an " +
    "objective complement", anyPart((part) => isObject(part.directObject) &&
    isObject(part.objectiveComplement))],
}
