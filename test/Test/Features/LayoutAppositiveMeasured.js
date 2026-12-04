// Records the texts a layout measures
// (`Test.Features.LayoutAppositiveMeasured`): runs the drawing given with
// a recording function that the test threads into its text metric's
// advance, and returns its outcome with every text measured, in order.

export const measuredTextsImpl = (draw) => () => {
  const texts = []
  const recorded = (text) => {
    texts.push(text)
    return text
  }
  const outcome = draw(recorded)
  return { outcome, texts }
}
