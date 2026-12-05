// Counts the arrays the bridge filters (`Test.Features.FromDependenciesWork`):
// runs the mapping given with `Array.prototype.filter` counting each call,
// which `Data.Array.filter` makes, then puts the original back, and
// returns the mapping's outcome with the count.

export const countedFiltersImpl = (run) => () => {
  const original = Array.prototype.filter
  let calls = 0
  Array.prototype.filter = function (...rest) {
    calls += 1
    return original.apply(this, rest)
  }
  try {
    const outcome = run()
    return { outcome, calls }
  } finally {
    Array.prototype.filter = original
  }
}
