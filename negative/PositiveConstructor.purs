-- | The positive count's constructor is hidden, so only `mkPositive` can
-- | vouch that a font's units per em is at least one, and measuring never
-- | divides by zero or a negative (T04 ruling 2).
-- expect: Unknown data constructor TextMetrics.Positive
module Negative.PositiveConstructor where

import Domain.TextMetrics as TextMetrics

forged ∷ TextMetrics.Positive
forged = TextMetrics.Positive 0
