// Records what a scan measures (`Test.Features.LayoutScanBudget`): runs the
// scan given with a function that the test calls with a line of text for
// each measuring of the phrase's object, and returns the scan's outcome
// with the lines recorded, in order.

export const recordedImpl = (run) => () => {
  const records = []
  const record = (text) => {
    records.push(text)
    return text
  }
  const outcome = run(record)
  return { outcome, records }
}
