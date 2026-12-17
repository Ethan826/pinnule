-- | The role table cannot set the connector and modifier separately.
-- expect: TypesDoNotUnify] src/Negative__SeparateConnectorSlope.purs
module Negative.SeparateConnectorSlope where

import Domain.Slope as Slope

forged ∷ Slope.SlopeTable
forged =
  { modifier: Slope.threeFour
  , connector: Slope.thirtyThreeFiftySix
  , forkArm: Slope.twentyTwentyOne
  , complementTick: Slope.fortyEightFiftyFive
  }
