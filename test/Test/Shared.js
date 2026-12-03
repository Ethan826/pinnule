// Test.Shared.once: runs the action the first time it is run, and gives
// back that first result on every later run.
export const once = (action) => {
  let kept = null
  return () => {
    if (kept === null) kept = { value: action() }
    return kept.value
  }
}
