-- | The search step's constructor is hidden, so only `positiveStep` and
-- | `unitStep` can make one, and the search for a depth clear of rays
-- | always moves on (P3-T02a, review 3, F7).
-- expect: Unknown data constructor ReserveBelow.Step
module Negative.StepConstructor where

import Domain.Geometry as Geometry
import Domain.ReserveBelow as ReserveBelow

forged ∷ ReserveBelow.Step
forged = ReserveBelow.Step (Geometry.fromInt 0)
