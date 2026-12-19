// G2d ruling 11: all three A11 measurements, on the owning stretch.
import assert from "node:assert/strict"
import { describe, it } from "node:test"
import { measureDrawing, paths, render } from "./fidelity.mjs"
import { drawingNamed, expectMeasure, fixtureParts, glyphs, measureTwin,
  mutantOf, readJson, slantedWord, targets, twin }
  from "./fidelity-fixtures.mjs"

const leading = "first attachment inset"
const trailing = "last attachment inset"
const center = "modifier group center minus the stretch center"
const dog = "0: level word dog"
const chased = "3: level word chased"
const query = (part, measure) => ({ fact: "A11", part, measure })
const attachments = (measurements) => measurements.filter((one) =>
  one.fact === "A11")

// Place the subject modifier at a specified attachment, retaining the
// length, angle, and text position relative to the slant.
const subjectAt = (x, measure = measureDrawing) => {
  const at = (offset) => (x + offset).toFixed(4)
  const source = twin(drawingNamed("simple"), [
    ['x1="30.00" y1="0.00" x2="50.84"',
      `x1="${at(0)}" y1="0.00" x2="${at(20.84)}"`],
    ['x="37.47" y="9.19" transform="rotate(60.00 37.47 9.19)"',
      `x="${at(7.47)}" y="9.19" transform="rotate(60.00 ${at(7.47)} 9.19)"`],
  ])
  return measure(source, fixtureParts.simple, glyphs, targets)
}

describe("fidelity A11: modifier groups", () => {
  it("measures plain and prepositional groups on their own stretches", () => {
    const measured = subjectAt(30)
    assert.equal(attachments(measured).length, 6)
    expectMeasure(measured, query(dog, center), "pass", 0)
    expectMeasure(measured, query(chased, center), "pass", 0)
  })
  it("measures two stretches with the same level word separately", () => {
    const source = twin(drawingNamed("simple"), [["69.42", "78.18"],
      [">chased</text>", ">dog</text>"]])
    const parts = fixtureParts.simple.map((part) => Object.fromEntries(
      Object.entries(part).map(([key, value]) =>
        [key, value === "chased" ? "dog" : value])))
    const measured = measureDrawing(source, parts, glyphs, targets)
    assert.equal(attachments(measured).length, 6)
    expectMeasure(measured, query(dog, center), "pass", 0)
    expectMeasure(measured, query("3: level word dog", center), "pass", 0)
  })
  it("detects a group 0.41 tall letters away from the center", () => {
    expectMeasure(subjectAt(30 + 0.41 * 11.264),
      query(dog, center), "departure", 0.41)
    expectMeasure(subjectAt(30 + 0.4 * 11.264),
      query(dog, center), "pass", 0.4)
  })
  it("measures the leading and trailing insets independently", () => {
    expectMeasure(subjectAt(0.69 * 11.264), query(dog, leading),
      "departure", 0.69)
    expectMeasure(subjectAt(0.7 * 11.264), query(dog, leading), "pass", 0.7)
    expectMeasure(subjectAt(60 - 0.63 * 11.264), query(dog, trailing),
      "departure", 0.63)
    expectMeasure(subjectAt(60 - 0.64 * 11.264), query(dog, trailing),
      "pass", 0.64)
  })
  it("measures joined modifiers from their outer attachments", () => {
    // The outer attachments are 30 and 109.43 on [19.43, 120].
    // Both insets are 10.57 and both centers are 69.715.
    const measurements = measureTwin("joined")
    assert.equal(attachments(measurements).length, 6)
    expectMeasure(measurements, query("0: level word dogs", leading),
      "pass", 10.57 / 11.264)
    expectMeasure(measurements, query("0: level word dogs", trailing),
      "pass", 10.57 / 11.264)
    expectMeasure(measurements, query("0: level word dogs", center),
      "pass", 0)
  })
  it("measures a phrase object's modifiers on its horizontal", () => {
    const source = twin(drawingNamed("simple"), [["</svg>",
      slantedWord("137.32", "30.00", 60, "The") + "\n</svg>"]])
    const parts = [...fixtureParts.simple,
      { role: "modifier", word: "The", on: "parks" }]
    const measured = measureDrawing(source, parts, glyphs, targets)
    assert.equal(attachments(measured).length, 9)
    expectMeasure(measured, query("7: level word parks", center), "pass", 0)
  })
  it("pins the corpus inventory at 38 stretches and 114 measurements", () => {
    const sentences = readJson(paths.parts).sentences
    const expected = [1, 3, 2, 4, 3, 2, 2, 5, 3, 1, 3, 3, 3, 3]
    assert.equal(sentences.length, expected.length)
    const measured = sentences.map((sentence) => attachments(
      measureDrawing(render(sentence.analysis), sentence.parts, glyphs,
        targets)))
    assert.deepEqual(measured.map((one) => one.length),
      expected.map((count) => 3 * count))
    assert.equal(measured.flat().length, 114)
    assert.ok(measured[0].some((one) => one.part ===
      "0: level word entertainment" && one.measure === center))
  })
  for (const [name, change, measure] of [
    ["omits A11", { module: "fidelity.mjs",
      from: ", ...attachmentFacts(context)", to: "" }, center],
    ["omits the first inset", { module: "fidelity-facts-attachments.mjs",
      from: 'measured(context, "A11", leading, words[0], ' +
        '(first - from) / tall),',
      to: "" }, leading],
    ["omits the last inset", { module: "fidelity-facts-attachments.mjs",
      from: 'measured(context, "A11", trailing, words[0], (to - last) / tall),',
      to: "" }, trailing],
    ["uses the whole line instead of the stretch", {
      module: "fidelity-facts-attachments.mjs",
      from: "coordinate(group.stretch.to)", to: "coordinate(group.line.right)"
    }, center],
  ]) {
    it(`kills a checker that ${name}: ${measure}`, async () => {
      const mutant = await mutantOf(change)
      expectMeasure(subjectAt(30), query(dog, measure), "pass")
      assert.throws(() => expectMeasure(subjectAt(30, mutant.measureDrawing),
        query(dog, measure), "pass"), /A11/)
    })
  }
})
