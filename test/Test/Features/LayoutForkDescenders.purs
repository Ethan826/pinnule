-- | A regression case the generated fork property found (P2-T04): with
-- | the seed recorded, `Test.CompoundAnalysisGenerators` makes a
-- | predicate part whose long verb carries a phrase with a compound
-- | object. In EB Garamond the object's top conjunct overlapped the verb,
-- | since it was kept below the verb's line but not below the verb's
-- | descenders. The pair is drawn again here and must have no fault.
module Test.Features.LayoutForkDescenders (layoutForkDescendersSpec) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Traversable (traverse)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Random.LCG (mkSeed)
import Test.CompoundAnalysisGenerators (genCompounds, genManyConjuncts)
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.QuickCheck.Gen (evalGen)
import Test.Spec (Spec, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | The seed and size of the failing run.
failingSeed ∷ Int
failingSeed = 2110571834

failingSize ∷ Int
failingSize = 10

layoutForkDescendersSpec ∷ Spec Unit
layoutForkDescendersSpec =
  it "draws the generated descender case with no fault in EB Garamond"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          either fail (faultless metrics) (traverse (drawnAll style) pair)
  where
  pair = evalGen (pairOf <$> genManyConjuncts <*> genCompounds)
    { newSeed: mkSeed failingSeed, size: failingSize }
  faultless metrics drawings = faultsIn metrics drawings `shouldEqual` []

faultsIn ∷ TextMetrics → Array (Array Drawing) → Array String
faultsIn metrics drawings =
  Array.concatMap (faultsOf metrics) (Array.concat drawings)

pairOf ∷ Analysis → Analysis → Array Analysis
pairOf first second = [ first, second ]

faultsOf ∷ TextMetrics → Drawing → Array String
faultsOf metrics drawing = boundsFaults metrics drawing
  <> clearanceFaults metrics (garamondSettings unit).textGap drawing
