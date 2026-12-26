// Limit just the remeasurements. The initial measurement remains outside
// this counter, and the real measure still runs on each allowed call.
export const cappedRemeasurements = (limit) => () => {
  let rounds = 0
  return (measure) => (heights) => {
    if (rounds === limit) {
      throw new Error("Fork exceeded its remeasurement cap")
    }
    rounds += 1
    return measure(heights)
  }
}

export const oneRemeasurementAt = (wanted) => () => {
  const once = cappedRemeasurements(1)()
  return (measure) => once((heights) => {
    if (heights.length !== wanted.length ||
        !heights.every((height, index) => height === wanted[index])) {
      throw new Error(`Expected to measure at ${wanted}, got ${heights}`)
    }
    return measure(heights)
  })
}
