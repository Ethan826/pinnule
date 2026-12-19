// The ledger of known departures for the fidelity check
// (scripts/fidelity.mjs): docs/corpus/print/departures.json lists every
// departure today's drawings make, and departures-start.json keeps the
// first such list, which no later task edits. G2d ruling 15 and R15(1)
// authorize the two additional A11 departures recorded below. The
// membership comparison covers the entire entry, including its reason.
// Every entry must be in the start list or that record, whole, its
// reason and task included. The start list is pinned by size and SHA-256
// in scripts/fidelity.test.mjs. Each finding below fails the check.

/** The file's groups as one entry per part. A group names a sentence,
 * fact, measure and reason, and lists its parts, each a part's label or
 * `{ part, at }`; a group with no parts yields an entry with none. */
export const entriesOf = (groups) => groups.flatMap((group) => {
  const parts = Array.isArray(group.parts) && group.parts.length > 0
    ? group.parts : [null]
  return parts.map((item) => ({ sentence: group.sentence, fact: group.fact,
    measure: group.measure, reason: group.reason,
    part: typeof item === "string" ? item : item?.part,
    at: typeof item === "string" ? null : item?.at ?? null }))
})

/** The one key of a departure or an entry. */
export const keyOf = (entry) => [entry.sentence, entry.fact, entry.measure,
  entry.part, entry.at ?? ""].join(" | ")

/** The whole of an entry, its reason and so its task included: an entry
 * is in the start list only if this is (G0-R14). */
export const wholeKeyOf = (entry) => `${keyOf(entry)} | ${entry.reason}`

// G2d ruling 15: the verb "lay" has a descender over the phrase's
// centered slant. R15(1) preserves the appositive's own attachments.
const approvedA11 = new Set([wholeKeyOf({
  sentence: "C22", fact: "A11", at: null,
  measure: "modifier group center minus the stretch center",
  part: "5: level word lay",
  reason: "moved right to clear a descender (G2c ruling 4)",
}), wholeKeyOf({
  sentence: "C22", fact: "A11", at: null,
  measure: "modifier group center minus the stretch center",
  part: "0: level word John",
  reason: "an appositive's modifiers hang under it (Key p. 57 s. 14)",
})])
const authorizedA11 = (entry) => approvedA11.has(wholeKeyOf(entry))

/** A start-list entry's reason must name the task that removes it.
 * The two G2d additions use their exact, approved reasons instead. */
export const reasonPattern = /\bG[2-5]\b/

const entryFields = ["sentence", "fact", "measure", "part", "reason"]

/** The entry as JSON for a message, without its reason. */
export const shown = (entry) => JSON.stringify({ sentence: entry.sentence,
  fact: entry.fact, measure: entry.measure, part: entry.part,
  ...(entry.at === null || entry.at === undefined ? {} : { at: entry.at }) })

const repeated = (entries, name) => {
  const seen = new Set()
  return entries.flatMap((entry) => {
    const key = keyOf(entry)
    const twice = seen.has(key)
    seen.add(key)
    return twice ? [`${name} lists twice: ${key}`] : []
  })
}

const unknownIn = (entry, known) => {
  const measures = known.facts.get(entry.fact)
  const missing = entryFields.filter((field) =>
    typeof entry[field] !== "string")
  return missing.length > 0 ? [`entry lacks ${missing.join(", ")}: ` +
      shown(entry)]
    : !known.sentences.has(entry.sentence) ? [`unknown sentence: ${
      shown(entry)}`]
      : measures === undefined ? [`unknown fact: ${shown(entry)}`]
        : !measures.has(entry.measure) ? [`unknown measure: ${shown(entry)}`]
          : !known.parts.get(entry.sentence).has(entry.part)
            ? [`unknown part: ${shown(entry)}`]
            : !reasonPattern.test(entry.reason) && !authorizedA11(entry)
              ? [`reason names no task G2 to G5: ${shown(entry)}`] : []
}

/** Every finding of the ledger against the departures found: `ledger` and
 * `start` are the files' entries, or null where a file is missing;
 * `known` holds the sentences, the facts with their measures, and each
 * sentence's part labels. */
export const ledgerFindings = ({ departures, ledger, start, known }) => {
  if (ledger === null) return ["departures.json is missing"]
  if (start === null) return ["departures-start.json is missing"]
  const startKeys = new Set(start.map(wholeKeyOf))
  const ledgerKeys = new Set(ledger.map(keyOf))
  const departureKeys = new Set(departures.map(keyOf))
  return [
    ...repeated(ledger, "departures.json"),
    ...repeated(start, "departures-start.json"),
    ...ledger.flatMap((entry) => unknownIn(entry, known)),
    ...ledger.filter((entry) => !startKeys.has(wholeKeyOf(entry)) &&
      !authorizedA11(entry))
      .map((entry) => "not in departures-start.json, reason included: " +
        shown(entry)),
    ...departures.filter((entry) => !ledgerKeys.has(keyOf(entry)))
      .map((entry) => `departure not in the ledger: ${shown(entry)}`),
    ...ledger.filter((entry) => !departureKeys.has(keyOf(entry)))
      .map((entry) => `no longer a departure, remove it: ${shown(entry)}`),
  ]
}
