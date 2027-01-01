-- | The fast specs of a phrase's steps: where its junction lies, where
-- | its preposition's word stands on the slant (G4e), how joined phrases
-- | trade depth for width (G4e), and when a line crosses a divider (G4e).
module Test.Tier.FastPhraseSteps (fastPhraseStepsSpec) where

import Prelude

import Test.Features.LayoutCoordinatedTrade (layoutCoordinatedTradeSpec)
import Test.Features.LayoutCoordinatedTradeGenerated
  ( layoutCoordinatedTradeGenerated
  )
import Test.Features.LayoutJunctionFloor (layoutJunctionFloorSpec)
import Test.Features.LayoutJunctions (layoutJunctionsSpec)
import Test.Features.LayoutPrepositionClear (layoutPrepositionClearSpec)
import Test.Features.LayoutPrepositionPlace (layoutPrepositionPlaceSpec)
import Test.Features.LayoutUnderDividers (layoutUnderDividersSpec)
import Test.Features.LayoutUnderSevenFourths (layoutUnderSevenFourthsSpec)
import Test.Spec (Spec)
import Test.Tier.FastSampled (smallGroup)

fastPhraseStepsSpec ∷ Spec Unit
fastPhraseStepsSpec = do
  layoutJunctionsSpec
  layoutJunctionFloorSpec
  layoutPrepositionPlaceSpec
  layoutPrepositionClearSpec
  layoutCoordinatedTradeSpec
  smallGroup layoutCoordinatedTradeGenerated
  layoutUnderSevenFourthsSpec
  layoutUnderDividersSpec
