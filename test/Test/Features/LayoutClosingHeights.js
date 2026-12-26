// Limit just the remeasurements. The initial measurement remains outside
// this counter, and the real measure still runs on each allowed call.
export const cappedRemeasurements = (limit) => () => {
  let rounds = 0
  return (measure) => (heights) => {
    if (rounds === limit) {
      throw new Error("Closing fork exceeded its remeasurement cap")
    }
    rounds += 1
    return measure(heights)
  }
}
