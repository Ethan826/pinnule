// Examples gate (T05 ruling 3, P2-T01 ruling 8, P2-T02 ruling 7). The skill
// (every .md file under skills/pinnule-analysis/, read together), the primer
// (docs/grammar-primer.md) and README.md are three sets of examples, each a
// marker line `<!-- example: <name> -->` then a json fenced block, read by
// examples-markdown.mjs, which also states the Markdown subset and what it
// reports; README.md may hold raw HTML lines, and requires no example by
// name, but every json block in it must be a named example that runs.
// Each example runs through the compiled Program.Command on
// in-memory files: `check` exits 0, printing nothing; in EB Garamond,
// `render` prints one well-formed SVG document for one alternative, and
// `render --out-dir out` prints nothing and writes exactly out/1.svg to
// out/<n>.svg, each one SVG. The skill and the primer each hold every
// required example by name, showing its construct in its JSON v2 (a
// word's category is its object's one key). SKILL.md has the front matter
// examples-markdown.mjs reads. A symbolic link in a set (checked with lstat,
// never followed) is a finding and is not read. Blind spots: it cannot judge
// whether an analysis is grammatically right; it reads only these files,
// and only the Markdown subset; its SVG check is a small XML reader (tags,
// quoted attributes, the five named and the numeric character references),
// not a full XML parser, and not a check that the drawing looks right.

import { lstatSync, readdirSync, readFileSync } from "node:fs"
import { join } from "node:path"
import { Left, Right } from "../output/Data.Either/index.js"
import { monadIdentity } from "../output/Data.Identity/index.js"
import { unit } from "../output/Data.Unit/index.js"
import { run } from "../output/Program.Command/index.js"
import { Missing } from "../output/Runtime.Files/index.js"
import { frontMatterFindings, scanSet } from "./examples-markdown.mjs"

const skillRoot = "skills/pinnule-analysis"
const [primerPath, exampleFile] = ["docs/grammar-primer.md", "example.json"]
const readmePath = "README.md"
const metricsPath = "assets/fonts/eb-garamond/metrics.json"
const [fontsRoot, fontMetrics] = ["fonts", "fonts/eb-garamond/metrics.json"]
const outputDirectory = "out"
const listOf = (value) => Array.isArray(value) ? value : []
const when = (condition, problem) => condition ? [problem] : []
const parsed = (json) => { try { return JSON.parse(json) } catch {} }
const alternativesOf = (analysis) => listOf(analysis?.alternatives)
// JSON v2 (P2-T01 ruling 1): a word's category is the one key of its
// object, `modifiers` and `directObject` may be left out.
const categoryOf = (word) => typeof word === "object" && word !== null &&
  Object.keys(word).length === 1 ? Object.keys(word)[0] : undefined
const objectOf = (clause) => clause?.predicate?.directObject
const hasObject = (clause) =>
  typeof objectOf(clause) === "object" && objectOf(clause) !== null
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
// P2-T02 ruling 1: an adjective's or an adverb's word may be an object whose
// `modifiers` are adverbs, to any depth. Every modifier in a tree, nested
// ones included; a modified word is one of the category with an adverb
// among its own modifiers.
const innerOf = (entry) => {
  const word = entry?.[categoryOf(entry)]
  return typeof word === "object" && word !== null ? listOf(word.modifiers)
    : []
}
const everyModifier = (entries) =>
  entries.flatMap((entry) => [entry, ...everyModifier(innerOf(entry))])
const modifiedWord = (category) => anyWith((clause) =>
  everyModifier(modifiersOf(clause)).some((entry) =>
    categoryOf(entry) === category &&
    categories(innerOf(entry)).includes("adverb")))

// Each required example's name, what it must show, and the check.
const constructs = {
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
}
export const requiredNames = Object.keys(constructs)
// An example in `failed` has its own finding from the compiled check, and its
// JSON, which may be nested past what the decoder accepts, is not walked.
export const coverageFindings = (setName, examples,
  required = requiredNames, failed = new Set()) => required.flatMap((name) => {
    const example = examples.find((candidate) => candidate.name === name)
    const [description, shows] = constructs[name]
    return example === undefined ? [`${setName}: no example named "${name}"`]
      : failed.has(example) ? []
      : when(!shows(parsed(example.json)), `${setName}: example "${name}" ` +
        `at ${example.path}:${example.line} does not show ${description}`)
  })

// The compiled command on in-memory files, with EB Garamond's metrics under
// the fonts root unless `metrics` is null.
export const programRunner = (metrics) => (args, files) => {
  const disk = new Map(Object.entries(files))
  if (metrics !== null) disk.set(fontMetrics, metrics)
  const writes = {}
  const readFile = (path) => disk.has(path) ? Right.create(disk.get(path))
    : Left.create(Missing.create(`ENOENT: no such file, open '${path}'`))
  const writeFile = (path) => (text) =>
    Object.assign(writes, { [path]: text }) && Right.create(unit)
  const outcome = run(monadIdentity)({ readFile, writeFile, fontsRoot })(args)
  return { ...outcome, writes }
}
const oneLine = (text) => text.trim().split("\n").join(" / ")
// An end tag, a start or empty tag with quoted attributes, text, or a stray
// `<`. Groups: the end tag's name, the start tag's name, its closing slash.
const xmlName = String.raw`([A-Za-z][\w:.-]*)`
const xmlToken = new RegExp(String.raw`<\/${xmlName}\s*>|<${xmlName}` +
  String.raw`(?:\s+[\w:.-]+="[^"<]*")*\s*(\/?)>|[^<]+|<`, "g")
// Every `&` starts one of XML's five named references or a numeric one.
const xmlReference = /&(?:amp|lt|gt|quot|apos|#[0-9]+|#x[0-9A-Fa-f]+);/g
const referencesBound = (text) => !text.replace(xmlReference, "").includes("&")
// The open elements after a token and whether the root has closed, or null
// once the document breaks: text outside the root but one final newline, a
// root not svg, a stray `<`, an end tag not the innermost open element's.
const xmlStep = (state, [token, ends, starts, empty]) => {
  if (state === null || (state.done && token !== "\n")) return null
  const { open, done } = state
  if (ends !== undefined) return open.at(-1) === ends
    ? { open: open.slice(0, -1), done: open.length === 1 } : null
  const outside = !done && open.length === 0
  if (starts === undefined) return token === "<" || outside ? null : state
  if (open.length === 0 && starts !== "svg") return null
  return empty === "/" ? { open, done: open.length === 0 }
    : { open: [...open, starts], done: false }
}
// One SVG document: an XML declaration if any, then one svg root whose tags
// balance and whose references are bound, then nothing but a final newline.
export const isOneSvg = (text) => {
  const body = text.replace(/^<\?xml[^>]*\?>\n?/, "")
  const end = [...body.matchAll(xmlToken)].reduce(xmlStep,
    { open: [], done: false })
  return end !== null && end.done && referencesBound(body)
}
const written = (outcome) => Object.keys(outcome.writes).sort()
const sameList = (left, right) => left.length === right.length &&
  left.every((item, index) => item === right[index])
const problemsOf = (command, outcome, rest) => outcome.exit !== 0
  ? [`${command} exited ${outcome.exit}: ${oneLine(outcome.stderr)}`]
  : [...when(outcome.stderr !== "", `${command} wrote to stderr: ` +
    oneLine(outcome.stderr)), ...rest(outcome)]
const printsNothing = (outcome) =>
  when(outcome.stdout !== "", "check printed to stdout")
const printsOneSvg = (outcome) => [
  ...when(written(outcome).length > 0, "render wrote files"),
  ...when(!isOneSvg(outcome.stdout), "render did not print one " +
    `well-formed SVG document: ${oneLine(outcome.stdout).slice(0, 60)}`)]
const writesEach = (count) => (outcome) => {
  const expected = Array.from({ length: count },
    (_, index) => `${outputDirectory}/${index + 1}.svg`).sort()
  const files = written(outcome)
  return [...when(outcome.stdout !== "", "render printed to stdout"),
    ...when(!sameList(files, expected), "render --out-dir wrote " +
      `${files.join(", ") || "nothing"}; expected ${expected.join(", ")}`),
    ...expected.filter((path) => files.includes(path) &&
      !isOneSvg(outcome.writes[path])).map((path) => `${path} is not one SVG`)]
}
export const runFindings = (example, runner) => {
  const files = { [exampleFile]: example.json }
  const count = alternativesOf(parsed(example.json)).length
  const rendered = () => problemsOf("render", runner(["render", exampleFile,
    ...(count === 1 ? [] : ["--out-dir", outputDirectory])], files),
  count === 1 ? printsOneSvg : writesEach(count))
  const checked = problemsOf("check", runner(["check", exampleFile], files),
    printsNothing)
  return (checked.length > 0 ? checked : rendered()).map((problem) =>
    `${example.path}:${example.line}: example "${example.name}": ${problem}`)
}

const isLink = (path) => lstatSync(path).isSymbolicLink()
// Every path under a directory that lstat finds, links not followed.
const pathsUnder = (directory) => readdirSync(directory).flatMap((name) => {
  const path = join(directory, name)
  return !isLink(path) && lstatSync(path).isDirectory()
    ? pathsUnder(path) : [path]
})
// A set's Markdown files and its symbolic links, from a file or a directory.
const membersOf = (path) => {
  if (lstatSync(path, { throwIfNoEntry: false }) === undefined)
    return { files: [], links: [] }
  const paths = isLink(path) || !lstatSync(path).isDirectory() ? [path]
    : pathsUnder(path).sort()
  const document = (member) => ({ path: member,
    text: readFileSync(member, "utf8") })
  return { links: paths.filter(isLink), files: paths.filter((member) =>
    !isLink(member) && member.endsWith(".md")).map(document) }
}
// The README needs no example by name, but each json block in it must be
// one, and must run.
export const documentSets = (base = ".") => [
  { name: "skill", frontMatter: join(base, skillRoot, "SKILL.md"),
    ...membersOf(join(base, skillRoot)) },
  { name: "primer", ...membersOf(join(base, primerPath)) },
  { name: "readme", required: [], rawHtml: true,
    ...membersOf(join(base, readmePath)) }]
export const setFindings = (set, runner) => {
  const links = listOf(set.links)
    .map((path) => `${path}: symbolic link, not read`)
  if (set.files.length === 0) return [...links, `${set.name}: no documents`]
  const text = set.files.find(({ path }) => path === set.frontMatter)?.text
  const front = set.frontMatter === undefined ? []
    : frontMatterFindings(set.frontMatter, text ?? "")
  const { examples, findings } = scanSet(set.files,
    { rawHtml: set.rawHtml === true })
  // Each example is decoded and checked first, so the decoder names what it
  // refuses before any walk of the example's JSON.
  const runs = examples.map((example) => runFindings(example, runner))
  const failed = new Set(examples.filter((_, index) => runs[index].length > 0))
  return [...links, ...front, ...findings,
    ...coverageFindings(set.name, examples, set.required, failed),
    ...runs.flat()]
}
if (import.meta.main) {
  const runner = programRunner(readFileSync(metricsPath, "utf8"))
  const sets = documentSets()
  const findings = sets.flatMap((set) => setFindings(set, runner))
  for (const { name, files } of sets) console.log(`${name}: ` + [...new Set(
    scanSet(files).examples.map((example) => example.name))].sort().join(", "))
  for (const finding of findings) console.error(finding)
  console.log(findings.length === 0 ? `examples: PASS (${sets.length} sets)`
    : `examples: FAIL (${findings.length} findings)`)
  process.exit(findings.length === 0 ? 0 : 1)
}
