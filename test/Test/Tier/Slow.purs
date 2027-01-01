-- | The slow tier (P2-T04e ruling 1), `npm run test:slow`: brute-force
-- | oracles and generated properties at their full sample sizes, and any
-- | describe the timing report shows over 10 s. `npm run verify` runs it,
-- | so it gates every landing; run it once before a handoff. CI runs it in
-- | four parts (CI-1): `test/fixtures/slow-tests.txt` gives every test
-- | here its part, so a test added, renamed or removed here changes that
-- | list too, or every part refuses to run.
module Test.Tier.Slow (slowSpec) where

import Prelude

import Data.Foldable (foldr, for_)
import Test.Domain.ArithmeticProperties (arithmeticProperties)
import Test.Domain.ExtentStacking (extentStackingProperties)
import Test.Domain.GeometryProperties
  ( boxProperties
  , pointProperties
  , unitsProperties
  )
import Test.Domain.PrimitiveProperties
  ( directionProperties
  , segmentProperties
  )
import Test.Domain.CurveProperties (curveProperties)
import Test.Domain.ShearProperties (shearProperties)
import Test.Domain.SlopeShearProperties (slopeShearProperties)
import Test.Domain.SimplexVertices (simplexVertices)
import Test.Domain.LineBrute (lineBrute)
import Test.Features.LayoutAppositivesGenerated
  ( layoutAppositivesGenerated
  )
import Test.Features.LayoutComplementsGenerated
  ( layoutComplementsGenerated
  )
import Test.Features.LayoutCoordinatedGenerated (layoutCoordinatedGenerated)
import Test.Features.LayoutCoordinatedTradeGenerated
  ( layoutCoordinatedTradeGenerated
  , layoutCoordinatedTradeGroups
  )
import Test.Features.LayoutConnectorsGenerated (layoutConnectorsGenerated)
import Test.Features.LayoutCoordinatedOracles (layoutCoordinatedOraclesSpec)
import Test.Features.LayoutCoordinatedTimed (layoutCoordinatedTimedSpec)
import Test.Features.LayoutDescendersGenerated (layoutDescendersGenerated)
import Test.Features.LayoutForkStackLeast (layoutForkStackLeast)
import Test.Features.LayoutForksGenerated (layoutForksGenerated)
import Test.Features.LayoutGeometryProperties
  ( slantProperties
  , textBoxProperties
  )
import Test.Features.LayoutSlopeTextProperties (slopeTextProperties)
import Test.Features.LayoutLegsGenerated (layoutLegsGenerated)
import Test.Features.LayoutNamesGenerated (layoutNamesGenerated)
import Test.Features.LayoutPhrasesGenerated (layoutPhrasesGenerated)
import Test.Features.LayoutProperties (layoutProperties)
import Test.Features.LayoutRelativesGenerated (layoutRelativesGenerated)
import Test.Features.LayoutRiseInPlace (layoutRiseInPlaceSpec)
import Test.Features.LayoutScanBudget (layoutScanBudgetSpec)
import Test.Features.NotationProperties (notationProperties)
import Test.Features.CompareProperties (compareProperties)
import Test.Features.FromDependenciesProperties
  ( fromDependenciesProperties
  )
import Test.Features.FromDependenciesRoundTrip (roundTripProperties)
import Test.Features.ValidateProperties (validateProperties)
import Test.Format.JsonProperties (jsonProperties)
import Test.Deferred (deferred)
import Test.Sampled (Sampled, SampledGroup)
import Test.Spec (Spec, describe, it)

-- | Every spec of the slow tier: the groups at their full sizes, then the
-- | brute-force oracles.
slowSpec ∷ Spec Unit
slowSpec = do
  for_ groups fullGroup
  layoutCoordinatedOraclesSpec
  layoutCoordinatedTimedSpec
  layoutScanBudgetSpec
  layoutRiseInPlaceSpec

-- | Every group of generated properties, in the fast tier's order.
groups ∷ Array SampledGroup
groups =
  [ unitsProperties
  , pointProperties
  , boxProperties
  , arithmeticProperties
  , simplexVertices
  , lineBrute
  , directionProperties
  , segmentProperties
  , curveProperties
  , extentStackingProperties
  , validateProperties
  , notationProperties
  , slantProperties
  , textBoxProperties
  , slopeTextProperties
  , layoutProperties
  , jsonProperties
  , layoutLegsGenerated
  , layoutPhrasesGenerated
  , layoutNamesGenerated
  , layoutForksGenerated
  , within "Features.Layout, a fork's spacings" layoutForkStackLeast
  , layoutCoordinatedGenerated
  , layoutCoordinatedTradeGenerated
  , layoutCoordinatedTradeGroups
  , layoutDescendersGenerated
  , layoutAppositivesGenerated
  , layoutComplementsGenerated
  , fromDependenciesProperties
  , roundTripProperties
  , compareProperties
  , shearProperties
  , slopeShearProperties
  , layoutConnectorsGenerated
  , layoutRelativesGenerated
  ]

-- | The group under one more describe, where the fast tier runs it.
within ∷ String → SampledGroup → SampledGroup
within outer group = group { path = [ outer ] <> group.path }

-- | The group's properties at their full sizes, under its describes.
fullGroup ∷ SampledGroup → Spec Unit
fullGroup group = foldr describe (for_ group.checks atFull) group.path

atFull ∷ Sampled → Spec Unit
atFull property = it property.name (deferred checkFull)
  where
  checkFull _ = property.check property.full
