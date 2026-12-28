// Every measurement key of the hand-written joined modifiers
// (scripts/fixtures/fidelity/joined.svg), sorted as text, each as often as
// it is measured: with every slant split at the dashed line, and with
// each group's last slant one stroke through it (scripts/fidelity-joins
// .test.mjs). A key is `fact | measure | part | at`. And a mutant that
// drops every F21 measurement, which the inventories must catch.

const key = (fact, measure, part, at = "null") =>
  `${fact} | ${measure} | ${part} | ${at}`

const firstInset = "first attachment inset"
const lastInset = "last attachment inset"
const groupCenter = "modifier group center minus the stretch center"
const angle = "angle of a modifier slant"
const upLetter = "height up the letter, from its base (0) to its x-height (1)"
const pastDivider =
  "start of the word past the divider's lower end, along the slant"
const depth = "depth below the main line's lower edge"
const gap = "gap from the line's edge to the letters' base"
const heavy = "heavy line"
const light = "light line"
const isX = "is the single letter x"
const earlier = "each but the last: distance from the main line to the word"
const lastStart = "the last: distance from the main line to the word"
const drop = "drop below the line"
const rise = "rise above the line"
const wordCenter = "word's center minus the stretch's center"
const tail = "slant left past the word's end"

const dogs = "0: level word dogs"
const ran = "8: level word ran"
const big = "1: modifier big"
const fat = "2: modifier fat"
const tall = "3: modifier tall"
const fast = "9: modifier fast"
const far = "10: modifier far"
const dashedDogs = "6: joined modifiers dashed line"
const dashedRan = "12: joined modifiers dashed line"
const andFirst = "4: joined modifiers conjunction and"
const andSecond = "5: joined modifiers conjunction and"
const andRan = "11: joined modifiers conjunction and"
const divider = "7: subject divider"

/** Every slant split at its dashed line: 56 measurements. */
export const splitKeys = [
  key("A11", firstInset, dogs), key("A11", firstInset, ran),
  key("A11", lastInset, dogs), key("A11", lastInset, ran),
  key("A11", groupCenter, dogs), key("A11", groupCenter, ran),
  key("F1", angle, far), key("F1", angle, big), key("F1", angle, fat),
  key("F1", angle, tall), key("F1", angle, fast),
  key("F14", upLetter, tall), key("F14", pastDivider, tall),
  key("F15", depth, dashedRan), key("F15", depth, dashedDogs),
  key("F17", gap, dogs), key("F17", gap, far), key("F17", gap, andRan),
  key("F17", gap, big), key("F17", gap, fat), key("F17", gap, tall),
  key("F17", gap, andFirst), key("F17", gap, andSecond),
  key("F17", gap, ran), key("F17", gap, fast),
  key("F18", heavy, dogs, "line"), key("F18", heavy, divider),
  key("F18", light, far, "slant"), key("F18", light, far, "slant 2"),
  key("F18", light, dashedRan),
  key("F18", light, big, "slant"), key("F18", light, big, "slant 2"),
  key("F18", light, fat, "slant"), key("F18", light, fat, "slant 2"),
  key("F18", light, tall, "slant"), key("F18", light, tall, "slant 2"),
  key("F18", light, dashedDogs),
  key("F18", light, fast, "slant"), key("F18", light, fast, "slant 2"),
  key("F20", isX, andRan), key("F20", isX, andFirst),
  key("F20", isX, andSecond),
  key("F21", earlier, big), key("F21", earlier, fat),
  key("F21", earlier, fast),
  key("F21", lastStart, far), key("F21", lastStart, tall),
  key("F3", drop, divider), key("F3", rise, divider),
  key("F4", wordCenter, dogs), key("F4", wordCenter, ran),
  key("F6", tail, far), key("F6", tail, big), key("F6", tail, fat),
  key("F6", tail, tall), key("F6", tail, fast),
]

/** Each group's last slant, "tall" and "far", one stroke through its
 * dashed line: 54 measurements, the same but for those slants' "slant 2",
 * the stroke below the line that no longer exists. */
export const unbrokenKeys = [
  key("A11", firstInset, dogs), key("A11", firstInset, ran),
  key("A11", lastInset, dogs), key("A11", lastInset, ran),
  key("A11", groupCenter, dogs), key("A11", groupCenter, ran),
  key("F1", angle, far), key("F1", angle, big), key("F1", angle, fat),
  key("F1", angle, tall), key("F1", angle, fast),
  key("F14", upLetter, tall), key("F14", pastDivider, tall),
  key("F15", depth, dashedRan), key("F15", depth, dashedDogs),
  key("F17", gap, dogs), key("F17", gap, far), key("F17", gap, andRan),
  key("F17", gap, big), key("F17", gap, fat), key("F17", gap, tall),
  key("F17", gap, andFirst), key("F17", gap, andSecond),
  key("F17", gap, ran), key("F17", gap, fast),
  key("F18", heavy, dogs, "line"), key("F18", heavy, divider),
  key("F18", light, far, "slant"),
  key("F18", light, dashedRan),
  key("F18", light, big, "slant"), key("F18", light, big, "slant 2"),
  key("F18", light, fat, "slant"), key("F18", light, fat, "slant 2"),
  key("F18", light, tall, "slant"),
  key("F18", light, dashedDogs),
  key("F18", light, fast, "slant"), key("F18", light, fast, "slant 2"),
  key("F20", isX, andRan), key("F20", isX, andFirst),
  key("F20", isX, andSecond),
  key("F21", earlier, big), key("F21", earlier, fat),
  key("F21", earlier, fast),
  key("F21", lastStart, far), key("F21", lastStart, tall),
  key("F3", drop, divider), key("F3", rise, divider),
  key("F4", wordCenter, dogs), key("F4", wordCenter, ran),
  key("F6", tail, far), key("F6", tail, big), key("F6", tail, fat),
  key("F6", tail, tall), key("F6", tail, fast),
]

/** The checker with every F21 measurement dropped. */
export const withoutF21 = {
  module: "fidelity-facts-words.mjs",
  from: "slant.part.joined).map((slant) => joinedStart(context, slant)),",
  to: "slant.part.joined).map((slant) => joinedStart(context, slant))" +
    ".filter(() => false),",
}
