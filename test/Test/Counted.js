// Test.Counted.countedCalls: runs the drawing given with a counting
// function that the test threads into its text metric's advance, and
// returns its outcome with the count (P3-T01b ruling 1). The one counting
// function, so that every counted test counts the same way; a child
// process imports this module too (`Test.Features.LayoutPhraseTiming`).

export const countedCalls = (draw) => () => {
  let calls = 0
  const counted = (text) => {
    calls += 1
    return text
  }
  const outcome = draw(counted)
  return { outcome, calls }
}
