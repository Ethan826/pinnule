-- | The style constructor is hidden, so only `mkStyle` can vouch that a
-- | style's lengths are in range, its strokes match its settings and the
-- | relations layout relies on hold for its metrics.
-- expect: Unknown data constructor Style.Style
module Negative.StyleConstructor where

import Domain.Primitive as Primitive
import Domain.TextMetrics as TextMetrics
import Features.Layout.Style as Style

forged
  ∷ Style.Settings
  → TextMetrics.TextMetrics
  → { primary ∷ Primitive.Stroke
    , secondary ∷ Primitive.Stroke
    , connector ∷ Primitive.Stroke
    }
  → Style.Style
forged settings metrics strokes = Style.Style { settings, metrics, strokes }
