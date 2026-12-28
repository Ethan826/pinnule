-- | Bounds, clearance and the dashed lines' crossings over generated
-- | analyses with coordinated modifiers (P2-T04b), each written as JSON v2
-- | and decoded back, validated, turned into diagrams by notation and laid
-- | out, with the fixed metric inked below the base (`Test.CoordinatedInk`)
-- | and the fixtures' settings and with EB Garamond and the reference
-- | settings: coordinations of two to five adjectives, attributive nouns,
-- | adverbs and phrases, phrases nested in them, beside other modifiers
-- | (`Test.CoordinatedAnalysisGenerators`). Every sample pairs a random
-- | analysis with one whose coordinations both have five conjuncts. The
-- | analyses with each feature forced are checked in
-- | `Test.Features.LayoutCoordinatedForced`.
module Test.Features.LayoutCoordinatedGenerated
  ( layoutCoordinatedGenerated
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.AnalysisEncoding (encodedAnalysis)
import Test.CoordinatedAnalysisGenerators
  ( genCoordinated
  , genManyCoordinated
  )
import Test.CoordinatedInk (inkedMetrics, inkedStyle)
import Test.CoordinationChecks (coordinatedFaults, dashedLines)
import Test.CoordinationLayout (Checked, checkedAll)
import Test.Features.LayoutCoordinatedForced (forcedChecks)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.QuickCheck (Result, quickCheckGen', (===))
import Test.QuickCheck.Gen (Gen, randomSample')
import Test.Sampled (SampledGroup, Sizes, property, sampled)
import Test.Spec.Assertions (shouldEqual)

-- | How many pairs each property draws: 30 in the slow tier, as before
-- | the tiers, and 3 in the fast tier.
pairSizes ∷ Sizes
pairSizes = { small: 3, full: 30 }

-- | How many analyses the reach is judged on: 10 in the slow tier and 2
-- | in the fast tier. Every one must reach it, so a smaller sample cannot
-- | miss.
reachSizes ∷ Sizes
reachSizes = { small: 2, full: 10 }

-- | How many dashed lines a drawing of two coordinations has.
linesDrawn ∷ Int
linesDrawn = 2

-- | The generated properties, with their sample sizes (P2-T04e ruling 4).
layoutCoordinatedGenerated ∷ SampledGroup
layoutCoordinatedGenerated =
  { path: [ "Features.Layout, generated coordinated modifiers" ]
  , checks:
      [ sampled reachSizes "draws two dashed lines in every generated analysis"
          linesInEvery
      , property pairSizes
          "bounds, clearance and crossings hold with the fixed metric"
          (fixedHolds <$> genPair)
      , sampled pairSizes "bounds, clearance and crossings hold in EB Garamond"
          garamondProperty
      ] <> forcedChecks
  }
  where
  linesInEvery size = do
    sample ← liftEffect (randomSample' size genManyCoordinated)
    map lineCount sample `shouldEqual` Array.replicate size
      (Right [ linesDrawn ])
  garamondProperty runs = withGaramond (garamondSettings unit) \metrics style →
    liftEffect (quickCheckGen' runs (garamondHolds metrics style <$> genPair))

-- | A five-conjunct analysis and a random one, checked together.
genPair ∷ Gen (Tuple Analysis Analysis)
genPair = Tuple <$> genManyCoordinated <*> genCoordinated

-- | How many dashed lines each drawing of the analysis has.
lineCount ∷ Analysis → Either String (Array Int)
lineCount analysis =
  map (Array.length <<< dashedLines) <$> drawn fixtureSettings analysis

fixedHolds ∷ Tuple Analysis Analysis → Result
fixedHolds (Tuple many random) = faultsOrReasons
  (inkedStyle unit >>= drawnBoth)
  (namedBy [ many, random ] fixedFaults)
  where
  drawnBoth style = traverse (throughFormat >=> checkedAll style)
    [ many, random ]
  fixedFaults = faultsOf inkedMetrics fixtureSettings.textGap

garamondHolds ∷ TextMetrics → Style → Tuple Analysis Analysis → Result
garamondHolds metrics style (Tuple many random) = faultsOrReasons
  (traverse (throughFormat >=> checkedAll style) [ many, random ])
  (namedBy [ many, random ] (faultsOf metrics (garamondSettings unit).textGap))

-- | Each drawing's faults, and where there are any, the sentences they
-- | were found in, so that a failing run can be drawn again.
namedBy
  ∷ Array Analysis → (Checked → Array String) → Checked → Array String
namedBy analyses faults drawing =
  if Array.null found then [] else withSentences
  where
  found = faults drawing
  withSentences = found <> map _.sentence analyses

-- | The analysis written as JSON v2 and decoded, or why decoding did not
-- | give back the analysis it was written from.
throughFormat ∷ Analysis → Either String Analysis
throughFormat analysis = case decodedAnalysis (encodedAnalysis analysis) of
  Right decoded | decoded == analysis → Right decoded
  outcome → Left (changedBy outcome)
  where
  changedBy outcome = "format v2 changed the analysis: " <> show outcome

-- | No faults in any drawing, and no reason nothing was drawn.
faultsOrReasons
  ∷ Either String (Array (Array Checked)) → (Checked → Array String) → Result
faultsOrReasons outcome faults = either failed found outcome
  where
  failed reason = [ reason ] === []
  found drawings = Array.concatMap faults (Array.concat drawings) === []

-- | Bounds, clearance and dashed-line faults, under the metrics and the
-- | text gap.
faultsOf ∷ TextMetrics → Units → Checked → Array String
faultsOf = coordinatedFaults
