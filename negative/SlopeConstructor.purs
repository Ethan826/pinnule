-- | The slope constructor is hidden, so the approved list is closed.
-- expect: Unknown data constructor Slope.Slope
module Negative.SlopeConstructor where

import Domain.Slope as Slope

forged ∷ Slope.Slope
forged = Slope.Slope { run: 3, fall: 4, length: 6 }
