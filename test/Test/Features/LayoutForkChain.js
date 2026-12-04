// Wraps a text metric so that its advance counts its calls, for
// `Test.Features.LayoutForkChain`: the count grows with the work layout
// does, so a measuring repeated at every level shows as a power of the
// depth.

export const countedImpl = (metrics) => () => {
  const counter = { calls: 0 }
  const advance = (text) => {
    counter.calls += 1
    return metrics.advance(text)
  }
  return {
    metrics: {
      advance,
      ascent: metrics.ascent,
      descent: metrics.descent,
      descenders: metrics.descenders,
    },
    calls: () => counter.calls,
  }
}
