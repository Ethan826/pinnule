-- | A coordination of phrases nested in the object of a phrase that is
-- | itself among coordinated phrases and lowered (P2-T04b review rounds 3
-- | and 4, F2), C14's on "hero", "hero" alone or the first noun of a
-- | compound object (`Test.CoordinatedNested`): in both metrics, the
-- | drawing has no bounds, clearance or dotted-line fault. That the
-- | nested coordination's first object lies a band and an em / 16 below
-- | the conjunct to its right (owner ruling R1 of the continuation) is
-- | checked in both metrics in the slow tier
-- | (`Test.Features.LayoutCoordinatedOracles`). Every check runs when its
-- | test runs (`Test.Deferred`).
module Test.Features.LayoutCoordinatedNested
  ( layoutCoordinatedNestedSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Data.Foldable (for_)
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Test.CoordinatedNested (nested, nestedInCompound)
import Test.CoordinationChecks (dottedFaults)
import Test.CoordinationLayout (Checked, checkedAll, checkedFixed)
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.LayoutFixtures (fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutCoordinatedNestedSpec ∷ Spec Unit
layoutCoordinatedNestedSpec =
  describe "Features.Layout, coordinated phrases nested in an object" do
    it "draws them with no bounds, clearance or crossing fault" do
      deferred \_ → for_ cases \analysis → faultless analysis
        (faultsOf referenceMetrics fixtureSettings.textGap)
        (checkedFixed fixtureSettings analysis)
    it "draws them with no fault in EB Garamond" $ deferred \_ →
      withGaramond (garamondSettings unit) \metrics style →
        for_ cases \analysis →
          faultless analysis (faultsOf metrics (garamondSettings unit).textGap)
            (checkedAll style analysis)
  where
  cases = [ nested, nestedInCompound ]

-- | No fault in any drawing of the analysis.
faultless
  ∷ Analysis
  → (Checked → Array String)
  → Either String (Array Checked)
  → Aff Unit
faultless analysis faults = either fail found
  where
  found drawings = { sentence: analysis.sentence, faults: allOf drawings }
    `shouldEqual` { sentence: analysis.sentence, faults: [] }
  allOf drawings = Array.concatMap faults drawings

-- | Bounds, clearance and dotted-line faults, under the metrics and the
-- | text gap.
faultsOf ∷ TextMetrics → Units → Checked → Array String
faultsOf metrics textGap checked = boundsFaults metrics checked.drawing
  <> clearanceFaults metrics textGap checked.drawing
  <> dottedFaults metrics checked.crossings checked.drawing
