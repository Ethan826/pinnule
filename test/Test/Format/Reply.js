// Test.Format.Reply.parsesDuring: how many times JSON.parse runs while
// the outcome is computed (P2-T08 review 2, F3), JSON.parse restored after.
export const parsesDuring = (outcome) => () => {
  const parse = JSON.parse
  let count = 0
  JSON.parse = (...parameters) => {
    count += 1
    return parse(...parameters)
  }
  try {
    outcome()
  } finally {
    JSON.parse = parse
  }
  return count
}
