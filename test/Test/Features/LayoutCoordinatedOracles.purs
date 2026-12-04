-- | The slow tier's checks of coordinated phrases' depth (P2-T04b owner
-- | rulings R1 and R2, P2-T04e two-tier rule): the brute force over steps
-- | and the slow exact scan (`Test.CoordinatedScan`), which hang each
-- | phrase afresh once per step, nothing reused.
-- |
-- | - The small cases (`Test.CoordinatedScanAnalyses`) are drawn as the
-- |   slow exact scan draws them, and no step above the one chosen clears,
-- |   every step tried.
-- | - C14, C15 and the reviewers' sentences in both metrics, and generated
-- |   analyses (`Test.CoordinatedAnalysisGenerators`) with the fixed
-- |   metric: no step in the `nearest` above the one chosen clears.
-- | - A coordination nested in a lowered phrase's object
-- |   (`Test.CoordinatedNested`) hangs its first phrase's object, as
-- |   drawn, a band and an em / 16 below the conjunct to its right (owner
-- |   ruling R1 of the continuation).
-- |
-- | Every check runs when its test runs (`Test.Deferred`).
module Test.Features.LayoutCoordinatedOracles
  ( layoutCoordinatedOraclesSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Data.Foldable (for_)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Domain.Diagram (CoordinationBranch)
import Domain.Grammar (Analysis)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.CoordinatedAnalyses (heroOfTheBook, sortOfGunpowder)
import Test.CoordinatedAnalysisGenerators
  ( genCoordinated
  , genManyCoordinated
  )
import Test.CoordinatedContext (hangingOf)
import Test.CoordinatedNested (nested, nestedInCompound, nestedLaid)
import Test.CoordinatedScan (scanFaults, scanFaultsAt)
import Test.CoordinatedScanAnalyses (corridor, smallCases, wandered)
import Test.CoordinationsIn (allCoordinations)
import Test.Deferred (deferred)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.LayoutFixtures (referenceStyle)
import Test.QuickCheck.Gen (randomSample')
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | How many generated analyses of each kind the brute force checks.
sampleSize ∷ Int
sampleSize = 2

-- | How many steps above the one chosen the brute force tries for each
-- | phrase where the scan runs long (review round 3, F1; round 4): two
-- | band periods at the fixtures' band height of 400, whose period is 100
-- | steps.
nearest ∷ Int
nearest = 200

layoutCoordinatedOraclesSpec ∷ Spec Unit
layoutCoordinatedOraclesSpec =
  describe "Features.Layout, coordinated phrases' depth by brute force" do
    it "draws the small cases as the slow scan does, none clearing higher" do
      withFixed \style → for_ smallCases (faultsWith (scanFaults style))
    it "finds none clearing near the chosen steps, the fixed metric" do
      withFixed \style → for_ named (noneNear style)
    it "finds none clearing near the chosen steps in EB Garamond"
      $ deferred \_ →
          withGaramond (garamondSettings unit) \_ style →
            for_ named (noneNear style)
    it "finds none near the chosen step in generated analyses" do
      sample ← liftEffect (randomSample' sampleSize genCoordinated)
      withFixed \style → for_ sample (noneNear style)
    it "finds none near it in generated five-conjunct analyses" do
      many ← liftEffect (randomSample' sampleSize genManyCoordinated)
      withFixed \style → for_ many (noneNear style)
    it "hangs a lowered phrase's nested coordination below all where drawn"
      do
        withFixed \style → for_ nestedCases (nestedHolds style)
    it "hangs it below all where drawn in EB Garamond" $ deferred \_ →
      withGaramond (garamondSettings unit) \_ style →
        for_ nestedCases (nestedHolds style)
  where
  named = [ heroOfTheBook, sortOfGunpowder, corridor, wandered ]
  nestedCases = [ nested, nestedInCompound ]

-- | The fixed metric's style, or a failure, the check run when the test
-- | runs.
withFixed ∷ (Style → Aff Unit) → Aff Unit
withFixed check = deferred \_ → either fail check (force referenceStyle)

-- | No coordination in the analysis's diagrams has a phrase that clears
-- | in the `nearest` steps above the step chosen for it.
noneNear ∷ Style → Analysis → Aff Unit
noneNear style analysis = faultsWith near analysis
  where
  near coordination = scanFaultsAt style (Just nearest)
    (hangingOf coordination)
    coordination

-- | The faults the check finds in each coordination of the analysis.
faultsWith
  ∷ (CoordinationBranch → Either String (Array String)) → Analysis → Aff Unit
faultsWith check analysis = either fail
  (_ `shouldEqual` { sentence: analysis.sentence, faults: [] })
  do
    coordinations ← allCoordinations analysis
    faults ← traverse check coordinations
    pure { sentence: analysis.sentence, faults: Array.concat faults }

-- | The analysis's nested coordination below all where it is drawn, its
-- | outer phrase lowered.
nestedHolds ∷ Style → Analysis → Aff Unit
nestedHolds style analysis =
  either fail holds (nestedLaid style analysis)
  where
  holds found =
    { sentence: analysis.sentence
    , lowered: found.lowered
    , clear: found.below >= found.required
    , below: found.below
    }
      `shouldEqual`
        { sentence: analysis.sentence
        , lowered: true
        , clear: true
        , below: found.below
        }
