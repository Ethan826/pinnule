// Counts the words a layout measures (`Test.Features.LayoutCoordinatedCount`):
// runs the drawing given with a counting function that the test threads
// into its text metric's advance, and returns its outcome with the count.

export const countedCallsImpl = (draw) => () => {
  let calls = 0
  const counted = (text) => {
    calls += 1
    return text
  }
  const outcome = draw(counted)
  return { outcome, calls }
}
