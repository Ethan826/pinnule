-- | What the scan of a joined phrase's depth
-- | (`Features.Layout.CoordinationDepth`) and the trade after it
-- | (`Features.Layout.CoordinationTrade`) share: how wide the gap after
-- | the phrase is, the phrase as the scan settles it, with the step it
-- | was requested from, and the step its junction takes.
module Features.Layout.CoordinationSettled
  ( Gaps
  , Settled
  , stepOf
  ) where

import Data.Array as Array
import Data.Maybe (Maybe, fromMaybe)
import Domain.Fragment (Fragment)
import Domain.Geometry (Units, fromInt)
import Features.Layout.Lowering (Contained)

-- | How wide the gap after the phrase is: as hung, and at the least for a
-- | phrase that draws the part given; and the steps passed over by rule,
-- | unhung (G4d's blocked steps; none for a coordination).
type Gaps =
  { gapOf ∷ Fragment → Units
  , atLeast ∷ Contained → Units
  , blocked ∷ Units → Boolean
  }

-- | The phrase as hung, and the step it was hung from, if a step was
-- | requested: its own step and the bound are not (G4e: the trade reuses
-- | the hanging for the request that gave it).
type Settled = { fragment ∷ Fragment, request ∷ Maybe Units }

-- | The step a phrase's junction takes, the first its fragment records.
stepOf ∷ Fragment → Units
stepOf fragment = fromMaybe (fromInt 0) (Array.head fragment.junctions)
