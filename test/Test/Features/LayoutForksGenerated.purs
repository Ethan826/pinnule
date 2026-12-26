-- | Bounds and clearance over generated compound analyses (P2-T04; plan,
-- | Review Focus 2), each written as JSON v2 and decoded back, validated,
-- | turned into diagrams by notation and laid out, with the fixed metric
-- | and the fixtures' settings and with EB Garamond and the reference
-- | settings: forks of two to six conjuncts, nested through objects and
-- | phrase objects, conjuncts with branches below, words of 1 to 30 code
-- | points (`Test.CompoundAnalysisGenerators`). Every sample pairs a
-- | random analysis with one whose subject has five or more conjuncts.
module Test.Features.LayoutForksGenerated (layoutForksGenerated) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Domain.Geometry (Units)
import Domain.Grammar (Analysis, Sentence(..))
import Domain.Grammar.Coordination (compoundItems)
import Domain.Grammar.Modifier (nominalConjuncts)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.AnalysisEncoding (encodedAnalysis)
import Test.CompoundAnalysisGenerators (genCompounds, genManyConjuncts)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.QuickCheck (Result, mkSeed, quickCheckGen', (===))
import Test.QuickCheck as QuickCheck
import Test.QuickCheck.Gen (Gen, randomSample')
import Test.Sampled (SampledGroup, Sizes, property, sampled)
import Test.Spec.Assertions (shouldEqual)

-- | How many pairs each property draws: 40 in the slow tier, as before
-- | the tiers, and 5 in the fast tier.
pairSizes ∷ Sizes
pairSizes = { small: 5, full: 40 }

-- | How many analyses the reach is judged on: 20 in the slow tier, as
-- | before the tiers, and 5 in the fast tier. Every one must reach five
-- | conjuncts, so a smaller sample cannot miss.
reachSizes ∷ Sizes
reachSizes = { small: 5, full: 20 }

-- | A generated opening fork with a nested correlative link beside it.
correlativeWitness ∷ Sizes
correlativeWitness = { small: 1, full: 1 }

-- | The fewest conjuncts every many-conjunct subject has.
fewestMany ∷ Int
fewestMany = 5

-- | The generated properties, with their sample sizes (P2-T04e ruling 4).
layoutForksGenerated ∷ SampledGroup
layoutForksGenerated =
  { path: [ "Features.Layout, generated forks" ]
  , checks:
      [ sampled reachSizes
          "every many-conjunct analysis has a subject of five or more"
          reachesMany
      , property pairSizes "bounds and clearance hold with the fixed metric"
          (fixedHolds <$> genPair)
      , sampled correlativeWitness
          "reads the opening joiner's x beside a nested correlative"
          replayCorrelative
      , sampled pairSizes "bounds and clearance hold in EB Garamond"
          garamondProperty
      ]
  }
  where
  reachesMany size = do
    sample ← liftEffect (randomSample' size genManyConjuncts)
    map (\analysis → subjectCount analysis >= fewestMany) sample
      `shouldEqual` Array.replicate size true
  garamondProperty runs = withGaramond (garamondSettings unit) \metrics style →
    liftEffect (quickCheckGen' runs (garamondHolds metrics style <$> genPair))
  replayCorrelative runs = liftEffect
    ( QuickCheck.quickCheckGenWithSeed (mkSeed 2112436243) runs
        (fixedHolds <$> genPair)
    )

-- | A many-conjunct analysis and a random one, checked together.
genPair ∷ Gen (Tuple Analysis Analysis)
genPair = Tuple <$> genManyConjuncts <*> genCompounds

-- | How many conjuncts the first alternative's subject has.
subjectCount ∷ Analysis → Int
subjectCount analysis = countOf (NonEmptyArray.head analysis.alternatives)
  where
  countOf (SimpleSentence clause) =
    NonEmptyArray.length (compoundItems (nominalConjuncts clause.subject))

fixedHolds ∷ Tuple Analysis Analysis → Result
fixedHolds (Tuple many random) = faultsOrReasons
  (traverse (throughFormat >=> drawn fixtureSettings) [ many, random ])
  (faultsOf referenceMetrics fixtureSettings.textGap)

garamondHolds ∷ TextMetrics → Style → Tuple Analysis Analysis → Result
garamondHolds metrics style (Tuple many random) = faultsOrReasons
  (traverse (throughFormat >=> drawnAll style) [ many, random ])
  (namedBy [ many, random ] (faultsOf metrics (garamondSettings unit).textGap))

-- | Each drawing's faults, and where there are any, the sentences they
-- | were found in, so that a failing run can be drawn again.
namedBy
  ∷ Array Analysis → (Drawing → Array String) → Drawing → Array String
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
  ∷ Either String (Array (Array Drawing)) → (Drawing → Array String) → Result
faultsOrReasons outcome faults = either failed found outcome
  where
  failed reason = [ reason ] === []
  found drawings = Array.concatMap faults (Array.concat drawings) === []

-- | Bounds and clearance faults, under the metrics and the text gap.
faultsOf ∷ TextMetrics → Units → Drawing → Array String
faultsOf metrics textGap drawing = boundsFaults metrics drawing
  <> clearanceFaults metrics textGap drawing
