-- | The length constructor is hidden, so only `mkLength` can vouch that a
-- | measure is not negative: a capability measuring an advance of -3000
-- | (T03 round 4, F5) cannot be built.
-- expect: Unknown data constructor TextMetrics.Length
module Negative.LengthConstructor where

import Prelude (negate)

import Domain.Geometry (fromInt)
import Domain.TextMetrics as TextMetrics

forged ∷ TextMetrics.Length
forged = TextMetrics.Length (fromInt (-3000))
