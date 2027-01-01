-- | When a line whose phrases cross dividers is drawn
-- | (`Features.Layout.UnderLine`): only where the line kept so far would
-- | otherwise be more than 7/4 as long (owner's ruling 3 of G4e, in place
-- | of G4d's 3/2). Fitted to the eight sentences with a subject's phrase
-- | and later ones, it agrees with the print in seven: it keeps C25
-- | (1.72) and H06 (1.73) level and passes C10 (1.81), C14 (1.79) and H10
-- | (2.68) under, as the print does, and keeps C09 level where the print
-- | passes it under. `crossesAt` is the one comparison: the skip, which
-- | refuses the crossing line by a bound from below on its width, and the
-- | line's final choice both ask it.
module Features.Layout.UnderRatio
  ( crossesAt
  , skipsAt
  , takesCrossingAt
  ) where

import Prelude

import Domain.Geometry (Units, times)

-- | The line crossing is drawn only where the line kept is more than this
-- | many quarters of it.
crossingQuarters ∷ Int
crossingQuarters = 7

-- | The denominator of the ratio above.
quarters ∷ Int
quarters = 4

-- | Whether a line kept at the first width gives way to one crossing at
-- | the second: four times the first more than seven times the second.
crossesAt ∷ Units → Units → Boolean
crossesAt kept crossing =
  times quarters kept > times crossingQuarters crossing

-- | Whether a bound from below on the crossing line's width already
-- | refuses that line against the line kept at the first width: the
-- | skip.
skipsAt ∷ Units → Units → Boolean
skipsAt kept bound = not (crossesAt kept bound)

-- | Whether the line kept at the first width gives way to the crossing
-- | line at the second: the line's final choice.
takesCrossingAt ∷ Units → Units → Boolean
takesCrossingAt kept crossing = crossesAt kept crossing
