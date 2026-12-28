-- | Generated joined modifiers with each feature G4b must be checked on
-- | forced into every analysis (`Test.CoordinatedForcedGenerators`):
-- | groups of two to four conjuncts, a phrase
-- | among them whose object holds a group of its own, a descending
-- | conjunction and a descending word. Every feature is counted in every
-- | drawing, and each group size in a fixed sample, so that a generator
-- | that stops forcing one fails. Bounds, clearance and the dashed lines'
-- | crossings hold with the fixed metric inked below the base
-- | (`Test.CoordinatedInk`) and in EB Garamond, and each kind of overlap
-- | planted beside a conjunction is reported (`Test.CoordinatedForced`).
module Test.Features.LayoutCoordinatedForced
  ( forcedChecks
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Data.Traversable (traverse)
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.CoordinatedForcedGenerators (genForcedCoordinated)
import Test.CoordinatedForced (featuresOf, plantings)
import Test.CoordinatedInk (inkedMetrics, inkedStyle)
import Test.CoordinationChecks (coordinatedFaults)
import Test.CoordinationLayout (Checked, checkedAll)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.LayoutFixtures (fixtureSettings)
import Test.QuickCheck (Result, mkSeed, quickCheckGen', (===))
import Test.QuickCheck.Gen (evalGen, vectorOf)
import Test.Sampled (Sampled, Sizes, property, sampled)
import Test.Spec.Assertions (fail, shouldEqual)

-- | 30 analyses in the slow tier, 3 in the fast tier.
forcedSizes ∷ Sizes
forcedSizes = { small: 3, full: 30 }

-- | The fixed sample whose group sizes are counted: the same in both
-- | tiers, so that each size is seen in each.
countedSizes ∷ Sizes
countedSizes = { small: 12, full: 12 }

-- | The seed the counted sample is drawn from.
countedSeed ∷ Int
countedSeed = 20261227

-- | Every size a forced group may have, two to
-- | `Test.CoordinatedForcedGenerators.forcedMost`.
groupSizes ∷ Array Int
groupSizes = [ 2, 3, 4 ]

forcedChecks ∷ Array Sampled
forcedChecks =
  [ sampled countedSizes "forces every feature into every forced analysis"
      everyFeature
  , property forcedSizes
      "bounds, clearance and crossings hold, forced, fixed metric inked"
      (holdsWith inkedMetrics fixtureSettings.textGap <$> styled)
  , sampled forcedSizes
      "bounds, clearance and crossings hold, forced, in EB Garamond"
      garamondProperty
  , sampled forcedSizes "reports each kind of overlap planted, forced"
      plantedReported
  ]
  where
  styled = { style: inkedStyle, analysis: _ } <$> genForcedCoordinated
  garamondProperty runs = withGaramond (garamondSettings unit) \metrics style →
    liftEffect
      ( quickCheckGen' runs
          ( holdsWith metrics (garamondSettings unit).textGap
              <<< { style: given style, analysis: _ } <$> genForcedCoordinated
          )
      )
  given style _ = pure style

-- | The analyses of the counted sample, drawn with the inked metric.
countedSample ∷ Int → Either String (Array (Array Checked))
countedSample size = inkedStyle unit >>= drawnAll
  where
  drawnAll style = traverse (checkedAll style) analyses
  analyses = evalGen (vectorOf size genForcedCoordinated)
    { newSeed: mkSeed countedSeed, size: 10 }

-- | Every drawing shows three dashed lines, "yet" and a word ending in
-- | "g", and the sample holds groups of every size from two to four.
everyFeature ∷ Int → Aff Unit
everyFeature size = either fail counted (countedSample size)
  where
  counted drawings = do
    let features = map featuresOf (Array.concat drawings)
    map shown features `shouldEqual` map (const expected) features
    Array.nub (Array.sort (map _.subjectGroup features))
      `shouldEqual` groupSizes
  shown features = features { subjectGroup = 0 }
  expected =
    { lines: 3, descendingJoiner: true, descendingWord: true, subjectGroup: 0 }

-- | No faults in any drawing of the analysis with the style given.
holdsWith
  ∷ TextMetrics
  → Units
  → { style ∷ Unit → Either String Style, analysis ∷ Analysis }
  → Result
holdsWith metrics textGap { style, analysis } = either failed found drawn
  where
  drawn = style unit >>= drawnIn
  drawnIn chosen = checkedAll chosen analysis
  failed reason = [ reason ] === []
  found drawings =
    named
      (Array.concatMap (coordinatedFaults metrics textGap) drawings)
      === []
  named faults
    | Array.null faults = []
    | otherwise = withSentence faults
  withSentence faults = faults <> [ analysis.sentence ]

-- | Each overlap planted beside a conjunction in each drawing is
-- | reported.
plantedReported ∷ Int → Aff Unit
plantedReported size = either fail reported (countedSample size)
  where
  reported drawings = do
    let checked = Array.concat drawings
    map unreported checked `shouldEqual` map (const []) checked
  unreported drawing = map _.name
    (Array.filter silent (plantings drawing))
  silent planting = Array.null
    (coordinatedFaults inkedMetrics fixtureSettings.textGap planting.planted)
