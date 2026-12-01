// The Markdown subset the examples gate reads (T05 ruling 3), and the skill's
// front matter. An example is a marker line `<!-- example: <name> -->` at
// column 0, then a fence of exactly three backticks and `json`, the JSON,
// and a closing fence of exactly three backticks. Other fenced blocks are
// three backticks and one lowercase word, closed the same way. Reported, and
// counting for nothing: fences of four or more backticks, of tildes,
// indented or quoted; a language tag with whitespace, not one lowercase
// word, or json-something; a json block without its marker; a marker
// without its block; a fence line in an open block; an unclosed fence; a
// name used twice in a set; and any raw HTML line, that is, a line whose
// text starts with `<` outside a block and is not a marker, or a line that
// opens an HTML comment. Nothing from such a line to the next blank line
// counts, nor anything while a comment it opened is open (each opener and
// closer read in order; no marker line ends one) or before the end tag of a
// <pre>, <script>, <style> or <textarea> it opened. That over-hides, which
// is safe: the line is a finding either way. Blind spot: it reads only this
// subset; inline HTML in the middle of a line other than a comment, as
// `text <div hidden>`, is not judged, though a browser could hide what
// follows it.

export const skillName = "pinnule-analysis"
export const fence = "```"
const marker = /^<!-- example: ([a-z0-9-]+) -->$/
const fenceOpening = /^(`{3,}|~{3,})(.*)$/
const rawEnding = /<\/(?:pre|script|style|textarea)>/i
const rawOpening = /^<(?:pre|script|style|textarea)(?:[\s>]|$)/i
const when = (condition, problem) => condition ? [problem] : []
const firstOf = (rules) => rules.find(([holds]) => holds)?.[1] ?? null
const bareOf = (line) => line.replace(/^[\s>]*/, "")
const openingProblem = (run, tag, previous) => firstOf([
  [run[0] === "~", "fence of tildes"],
  [run.length > fence.length, "fence of four or more backticks"],
  [tag !== tag.trim(), "whitespace around the language tag"],
  [tag.startsWith("json") && tag !== "json",
    `language tag "${tag}" is not exactly json`],
  [tag === "json" && !marker.test(previous ?? ""),
    "json block without a marker line"],
  [!/^[a-z]+$/.test(tag), `language tag "${tag}" is not a word`]])
// The block a line opens, reporting any problem with it, or null. A block
// opened badly closes as CommonMark would close it, and holds no example.
const opened = (line, index, previous, report) => {
  const opening = fenceOpening.exec(bareOf(line))
  if (opening === null) return null
  const [, run, tag] = opening
  const problem = bareOf(line) !== line ? "indented or block-quoted fence"
    : openingProblem(run, tag, previous)
  if (problem !== null) report(index, problem)
  const closesLoosely = (end) => {
    const closing = fenceOpening.exec(bareOf(end))
    return closing !== null && closing[1][0] === run[0] &&
      closing[1].length >= run.length && closing[2].trim() === ""
  }
  return run !== fence || bareOf(line) !== line
    ? { start: index, name: null, strict: false, closes: closesLoosely }
    : { start: index, strict: true, closes: (end) => end === fence,
      name: problem === null && tag === "json" ? marker.exec(previous)[1]
        : null }
}
// Whether a comment is open after a line, from each opener and closer on it.
const commentOpenAfter = (line, open) => {
  const at = line.indexOf(open ? "-->" : "<!--")
  return at < 0 ? open
    : commentOpenAfter(line.slice(at + (open ? 3 : 4)), !open)
}
// The hidden region after one of its lines: a comment still open, a raw
// block's end tag still awaited, and whether a blank line has ended it.
const hiddenAfter = (line, region) => {
  const comment = commentOpenAfter(line, region.comment)
  const raw = region.raw && !rawEnding.test(line)
  const ended = !comment && !raw && (region.blank || line.trim() === "")
  return ended ? null : { comment, raw, blank: region.blank ||
    line.trim() === "" }
}
const hiddenFrom = (line) => hiddenAfter(line, { comment: false,
  raw: rawOpening.test(bareOf(line)), blank: false })
const htmlProblem = (line) => firstOf([
  [line.includes("<!--"), "HTML comment that is not a marker"],
  [bareOf(line).startsWith("<"), "raw HTML line"]])
export const scanDocument = (path, text) => {
  const lines = text.split("\n")
  const [examples, findings] = [[], []]
  const report = (index, message) =>
    findings.push(`${path}:${index + 1}: ${message}`)
  let [block, hidden] = [null, null]
  const close = (index) => {
    if (block.name !== null) examples.push({ path, line: block.start,
      name: block.name, json: lines.slice(block.start + 1, index).join("\n") })
    block = null
  }
  lines.forEach((line, index) => {
    if (hidden !== null) hidden = hiddenAfter(line, hidden)
    else if (block !== null) {
      if (block.closes(line)) close(index)
      else if (block.strict && bareOf(line).startsWith(fence)) report(index,
        "fence line inside an open block")
    } else if (marker.test(line)) {
      if (lines[index + 1] !== `${fence}json`) report(index,
        "marker not followed by a json fence")
    } else if (htmlProblem(line) !== null) {
      report(index, htmlProblem(line))
      hidden = hiddenFrom(line)
    } else block = opened(line, index, lines[index - 1], report)
  })
  if (block !== null) report(block.start, "unclosed fence")
  return { examples, findings }
}
export const scanSet = (files) => {
  const scanned = files.map(({ path, text }) => scanDocument(path, text))
  const examples = scanned.flatMap((document) => document.examples)
  const first = (name) => examples.find((example) => example.name === name)
  const repeated = examples.filter((example) => first(example.name) !==
    example).map(({ path, line, name }) => `${path}:${line}: example name ` +
    `"${name}" used before, at ${first(name).path}:${first(name).line}`)
  return { examples, findings: [
    ...scanned.flatMap((document) => document.findings), ...repeated] }
}

// SKILL.md's front matter: one `name: pinnule-analysis` line and one plain
// `description` line between `---` lines, and nothing else.
const frontMatterLine = (line) => firstOf([
  [line === `name: ${skillName}`, null],
  [line.startsWith("name: "), `name is not "${skillName}"`],
  [!line.startsWith("description: "),
    `unexpected line ${JSON.stringify(line)}`],
  [!/^description: [A-Za-z][^"#:]*$/.test(line),
    "description is not a plain one-line value"]])
export const frontMatterFindings = (path, text) => {
  const lines = text.split("\n")
  const end = lines.indexOf("---", 1)
  if (lines[0] !== "---") return [`${path}: no front matter`]
  if (end < 0) return [`${path}: front matter is not closed`]
  const body = lines.slice(1, end)
  const once = (key) => {
    const count = body.filter((line) => line.startsWith(`${key}: `)).length
    return when(count !== 1, `${path}: ${count === 0 ? `no ${key}`
      : `${count} ${key} lines`} in the front matter`)
  }
  return [...body.flatMap((line, index) => frontMatterLine(line) === null
    ? [] : [`${path}:${index + 2}: ${frontMatterLine(line)}`]),
  ...once("name"), ...once("description")]
}
