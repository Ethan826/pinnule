-- | Generated analyses with relative clauses (P3-T02b;
-- | `Test.RelativeAnalysisGenerators`), validated, turned into diagrams
-- | by notation and laid out, with the fixed metric and the fixtures'
-- | settings and with EB Garamond and the reference settings. No input is
-- | discarded (the ceiling is none): one that does not draw fails the
-- | property with its reason, and one that draws must have no bounds,
-- | clearance or connector fault (`Test.RelativeConnectors`) and the
-- | connectors its form draws. Each form is counted among the inputs that
-- | complete those checks, and every form must be among them. A long
-- | clause on a one-word subject must stay within bounds and cross
-- | nothing. Besides the random sets, sets drawn from three fixed seeds
-- | are checked in both metrics, so a seed found failing is seen again.
module Test.Features.LayoutRelativesGenerated
  ( Drawer
  , layoutRelativesGenerated
  , fixed
  , garamond
  , faultsOfTagged
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.QuickCheck (Result, mkSeed, quickCheckGen', (===))
import Test.QuickCheck.Gen (evalGen, randomSample', vectorOf)
import Test.RelativeAnalysisGenerators
  ( Tagged
  , everyForm
  , genLongClause
  , genRelativeSet
  )
import Test.RelativeConnectors (connectorFaultsOf, connectorsOf)
import Test.Sampled (SampledGroup, Sizes, property, sampled)
import Test.Spec.Assertions (shouldEqual)

-- | How many sets each property draws: 30 in the slow tier, 3 in the
-- | fast tier.
setSizes ∷ Sizes
setSizes = { small: 3, full: 30 }

-- | How a drawing is made: with the fixed metric, or in EB Garamond.
type Drawer =
  { draw ∷ Analysis → Either String (Array Drawing)
  , metrics ∷ TextMetrics
  , textGap ∷ Units
  }

-- | The generated properties, with their sample sizes.
layoutRelativesGenerated ∷ SampledGroup
layoutRelativesGenerated =
  { path: [ "Features.Layout, generated relative clauses" ]
  , checks:
      [ sampled setSizes "checks every form, each drawn and faultless"
          census
      , property setSizes "draws every input with the fixed metric, faultless"
          (setHolds fixed <$> genRelativeSet)
      , sampled setSizes "draws every input in EB Garamond, faultless"
          garamondSet
      , property setSizes "keeps a long clause on a one-word subject clear"
          (longHolds fixed <$> genLongClause)
      , sampled setSizes "keeps a long clause clear in EB Garamond"
          garamondLong
      , sampled setSizes "draws the sets of three fixed seeds, both metrics"
          seededSets
      ]
  }
  where
  seededSets size = do
    Array.concatMap (seededFaults fixed size) fixedSeeds `shouldEqual` []
    withGaramond (garamondSettings unit) \metrics style →
      Array.concatMap (seededFaults (garamond metrics style) size) fixedSeeds
        `shouldEqual` []
  census size = do
    sets ← liftEffect (randomSample' size genRelativeSet)
    Array.sort
      ( Array.nub
          ( map _.form
              ( Array.filter (completes fixed)
                  (Array.concat sets)
              )
          )
      )
      `shouldEqual` Array.sort everyForm
  garamondSet runs = withGaramond (garamondSettings unit) \metrics style →
    liftEffect
      ( quickCheckGen' runs
          (setHolds (garamond metrics style) <$> genRelativeSet)
      )
  garamondLong runs = withGaramond (garamondSettings unit) \metrics style →
    liftEffect
      ( quickCheckGen' runs
          (longHolds (garamond metrics style) <$> genLongClause)
      )

fixed ∷ Drawer
fixed =
  { draw: drawn fixtureSettings
  , metrics: referenceMetrics
  , textGap: fixtureSettings.textGap
  }

garamond ∷ TextMetrics → Style → Drawer
garamond metrics style =
  { draw: drawnAll style, metrics, textGap: (garamondSettings unit).textGap }

-- | Seeds the generated sets are drawn from as well as random ones,
-- | after the owner's check found seed 1643522806 failing (S1): fixed, so
-- | that a failure under one is seen again on every run.
fixedSeeds ∷ Array Int
fixedSeeds = [ 20261210, 31337, 8675309 ]

-- | The faults of as many sets and long clauses as given, generated from
-- | the seed at QuickCheck's size, each named by the seed.
seededFaults ∷ Drawer → Int → Int → Array String
seededFaults drawer count seed = map named
  ( Array.concatMap (faultsOfTagged drawer) (Array.concat sets.sets)
      <> Array.concatMap long sets.long
  )
  where
  sets = evalGen
    ( { sets: _, long: _ } <$> vectorOf count genRelativeSet
        <*> vectorOf count genLongClause
    )
    { newSeed: mkSeed seed, size: 10 }
  long analysis = faultsOfTagged drawer
    { form: "long", analysis, connectors: 1 }
  named fault = "seed " <> show seed <> ": " <> fault

-- | Every input of the set drawn, faultless, with its form's connectors.
setHolds ∷ Drawer → Array Tagged → Result
setHolds drawer set = Array.concatMap (faultsOfTagged drawer) set === []

-- | The long clause drawn, faultless, with its one connector.
longHolds ∷ Drawer → Analysis → Result
longHolds drawer analysis =
  faultsOfTagged drawer { form: "long", analysis, connectors: 1 } === []

-- | Whether the input draws and completes the checks.
completes ∷ Drawer → Tagged → Boolean
completes drawer input = Array.null (faultsOfTagged drawer input)

-- | Why the input does not draw, or each fault of its drawings, named by
-- | its form and its sentence.
faultsOfTagged ∷ Drawer → Tagged → Array String
faultsOfTagged drawer input = map named
  (either pure (Array.concatMap faultsOf) (drawer.draw input.analysis))
  where
  named fault = input.form <> " (" <> input.analysis.sentence <> "): "
    <> fault
  faultsOf drawing = boundsFaults drawer.metrics drawing
    <> clearanceFaults drawer.metrics drawer.textGap drawing
    <> connectorFaultsOf drawer.metrics drawing
    <> countFaults (Array.length (connectorsOf drawing))
  countFaults found
    | found == input.connectors = []
    | otherwise = countFault found input.connectors

-- | How many connectors were drawn, and how many were wanted.
countFault ∷ Int → Int → Array String
countFault found wanted =
  [ show found <> " connectors, not " <> show wanted ]
