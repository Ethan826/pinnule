-- | Bounds and clearance over generated analyses whose adjectives and
-- | adverbs carry adverbs (P2-T02), each validated, turned into diagrams
-- | by notation and laid out: chains up to four levels deep and up to
-- | three adverbs on one principal, words of 1 to 30 code points. Every
-- | sample pairs a random analysis with one that reaches both limits, so
-- | each run checks a four-level chain and a principal with three
-- | dependents, with the fixed metric and the fixtures' settings and with
-- | EB Garamond and the reference settings. Generated diagrams then check
-- | the same with every role anywhere, which notation never produces.
module Test.Features.LayoutLegsGenerated (layoutLegsGenerated) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap)
import Data.Either (Either(..), either)
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Domain.Diagram (Branch, Diagram)
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Features.Notation (diagrams)
import Test.Analyses (validated)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout
  ( drawnAll
  , drawnWith
  , garamondSettings
  , withGaramond
  )
import Test.LayoutDiagrams (plainSlotsOf)
import Test.LayoutFixtures (drawn, drawnDiagram, fixtureSettings)
import Test.LayoutGenerators
  ( deepest
  , genNestedDiagram
  , levelsBelow
  , mostDependents
  , widestBelow
  )
import Test.Metrics (referenceMetrics)
import Test.NestedAnalysisGenerators (genBoundaryAnalysis, genNestedAnalysis)
import Test.QuickCheck (Result, quickCheckGen', (===))
import Test.QuickCheck.Gen (Gen, randomSample')
import Test.Sampled
  ( SampledGroup
  , Sizes
  , defaultSizes
  , property
  , sampled
  )
import Test.Spec.Assertions (shouldEqual)

-- | The generated properties, with their sample sizes (P2-T04e ruling 4).
layoutLegsGenerated ∷ SampledGroup
layoutLegsGenerated =
  { path: [ "Features.Layout, generated legs" ]
  , checks:
      [ sampled reachSizes
          "every boundary analysis reaches four levels and three dependents"
          reachesBoundary
      , property defaultSizes "bounds and clearance hold with the fixed metric"
          (fixedHolds <$> genPair)
      , sampled defaultSizes "bounds and clearance hold in EB Garamond"
          garamondProperty
      , sampled defaultSizes
          "bounds and clearance hold over diagrams of every role"
          everyRole
      ]
  }
  where
  reachesBoundary size = do
    sample ← liftEffect (randomSample' size genBoundaryAnalysis)
    map boundaryReach sample
      `shouldEqual` Array.replicate size
        (Right [ Just deepest, Just mostDependents ])
  garamondProperty runs = withGaramond (garamondSettings unit) \metrics style →
    liftEffect (quickCheckGen' runs (garamondHolds metrics style <$> genPair))
  everyRole runs = do
    liftEffect (quickCheckGen' runs (fixedDiagramHolds <$> genNestedDiagram))
    withGaramond (garamondSettings unit) \metrics style → liftEffect
      ( quickCheckGen' runs
          (garamondDiagramHolds metrics style <$> genNestedDiagram)
      )

-- | How many boundary analyses the reach is judged on: 50 in the slow
-- | tier, as before the tiers, and 5 in the fast tier. Every one must
-- | reach both limits, so a smaller sample cannot miss.
reachSizes ∷ Sizes
reachSizes = { small: 5, full: 50 }

-- | A boundary analysis and a random one, checked together.
genPair ∷ Gen (Tuple Analysis Analysis)
genPair = Tuple <$> genBoundaryAnalysis <*> genNestedAnalysis

-- | The deepest chain and the most dependents of one principal over the
-- | slants of the analysis's diagrams, after validation and notation.
boundaryReach ∷ Analysis → Either String (Array (Maybe Int))
boundaryReach analysis = reachOf <$> diagramsOf analysis
  where
  reachOf found = [ reach levelsBelow found, reach widestBelow found ]

diagramsOf ∷ Analysis → Either String (Array Diagram)
diagramsOf analysis =
  bimap show (NonEmptyArray.toArray <<< diagrams) (validated analysis)

-- | The greatest value of the measure over every slant of every slot.
reach ∷ (Branch → Int) → Array Diagram → Maybe Int
reach measure sample =
  maximum (map measure (Array.concatMap branchesOf sample))

branchesOf ∷ Diagram → Array Branch
branchesOf diagram = Array.concatMap _.branches (plainSlotsOf diagram)

fixedHolds ∷ Tuple Analysis Analysis → Result
fixedHolds (Tuple boundary random) = faultsOrReasons
  (traverse (drawn fixtureSettings) [ boundary, random ])
  (faultsOf referenceMetrics fixtureSettings.textGap)

garamondHolds ∷ TextMetrics → Style → Tuple Analysis Analysis → Result
garamondHolds metrics style (Tuple boundary random) = faultsOrReasons
  (traverse (drawnAll style) [ boundary, random ])
  (faultsOf metrics (garamondSettings unit).textGap)

fixedDiagramHolds ∷ Diagram → Result
fixedDiagramHolds diagram = faultsOrReasons
  (pure <<< pure <$> drawnDiagram fixtureSettings diagram)
  (faultsOf referenceMetrics fixtureSettings.textGap)

garamondDiagramHolds ∷ TextMetrics → Style → Diagram → Result
garamondDiagramHolds metrics style diagram = faultsOrReasons
  (pure <<< pure <$> drawnWith style diagram)
  (faultsOf metrics (garamondSettings unit).textGap)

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
