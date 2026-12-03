-- | Bounds and clearance over the reference sentences, and layout's
-- | generated properties at the fast tier's sizes
-- | (`Test.Features.LayoutProperties`).
module Test.Features.LayoutPropertiesSpec (layoutPropertiesSpec) where

import Prelude

import Data.Either (Either(..))
import Test.Analyses (clearThinking, coldRain, loveConquers)
import Test.Deferred (deferred)
import Test.Features.LayoutProperties (faultsOfAnalysis, layoutProperties)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Tier.FastSampled (smallChecks)

layoutPropertiesSpec ∷ Spec Unit
layoutPropertiesSpec = describe "Features.Layout, generated" do
  it "the reference sentences have no faults" $ deferred \_ →
    map faultsOfAnalysis [ loveConquers, clearThinking, coldRain ]
      `shouldEqual` [ Right [], Right [], Right [] ]
  smallChecks layoutProperties
