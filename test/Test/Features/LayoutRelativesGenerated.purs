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
-- | P3-T02c's forms join each set (`Test.PossessiveAdverbGenerators`),
-- | and every input, each one drawn included, round-trips through JSON
-- | and the command's check.
-- | Each of their forms must show the geometry it is there for in at
-- | least one completed input from the fixed seeds, in each metric.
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
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Features.Layout (Crossed)
import Test.CoordinationChecks (drawingFaults)
import Test.CoordinationLayout (checkedAll, checkedFixed)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.LayoutFixtures (fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.QuickCheck (Result, mkSeed, quickCheckGen', (===))
import Test.QuickCheck.Gen (Gen, evalGen, randomSample', vectorOf)
import Program.Render (checkedAnalysis)
import Test.AnalysisEncoding (encodedAnalysis)
import Test.Format.AnalysisOutcome (decodedAnalysis)
import Test.PossessiveAdverbExercised (exercises)
import Test.PossessiveAdverbGenerators
  ( genPossessiveAdverbSet
  , possessiveAdverbForms
  )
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

-- | How a drawing is made, with the crossings layout records: with the
-- | fixed metric, or in EB Garamond.
type Drawer =
  { draw ∷ Analysis → Either String (Array Crossed)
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
          (setHolds fixed <$> genAllSet)
      , sampled setSizes "draws every input in EB Garamond, faultless"
          garamondSet
      , property setSizes "keeps a long clause on a one-word subject clear"
          (longHolds fixed <$> genLongClause)
      , sampled setSizes "keeps a long clause clear in EB Garamond"
          garamondLong
      , sampled setSizes "draws the sets of three fixed seeds, both metrics"
          seededSets
      , property setSizes "round-trips every input through JSON and check"
          (roundTrips <$> genAllSet)
      , sampled setSizes "shows each P3-T02c form's geometry, both metrics"
          exercisedForms
      ]
  }
  where
  exercisedForms size = do
    unexercised fixed (seededInputs size) `shouldEqual` []
    withGaramond (garamondSettings unit) \metrics style →
      unexercised (garamond metrics style) (seededInputs size)
        `shouldEqual` []
  seededSets size = do
    Array.concatMap (seededFaults fixed size) fixedSeeds `shouldEqual` []
    withGaramond (garamondSettings unit) \metrics style →
      Array.concatMap (seededFaults (garamond metrics style) size) fixedSeeds
        `shouldEqual` []
  census size = do
    sets ← liftEffect (randomSample' size genAllSet)
    Array.sort
      ( Array.nub
          ( map _.form
              ( Array.filter (completes fixed)
                  (Array.concat sets)
              )
          )
      )
      `shouldEqual` Array.sort (everyForm <> possessiveAdverbForms)
  garamondSet runs = withGaramond (garamondSettings unit) \metrics style →
    liftEffect
      ( quickCheckGen' runs
          (setHolds (garamond metrics style) <$> genAllSet)
      )
  garamondLong runs = withGaramond (garamondSettings unit) \metrics style →
    liftEffect
      ( quickCheckGen' runs
          (longHolds (garamond metrics style) <$> genLongClause)
      )

-- | One analysis of each form of P3-T02b's and of P3-T02c's.
genAllSet ∷ Gen (Array Tagged)
genAllSet = append <$> genRelativeSet <*> genPossessiveAdverbSet

-- | Every input of the set written as JSON v2, decoded back to itself,
-- | and checked by the command's own check, with none refused.
roundTrips ∷ Array Tagged → Result
roundTrips set = Array.concatMap faultsOf set === []
  where
  faultsOf input = map (named input) (roundTripFaults input.analysis)
  named input fault = input.form <> " (" <> input.analysis.sentence <> "): "
    <> fault

-- | Why the analysis does not round-trip, if it does not.
roundTripFaults ∷ Analysis → Array String
roundTripFaults analysis = decodedFault <> either identity (const []) checked
  where
  text = encodedAnalysis analysis
  checked = checkedAnalysis text
  decodedFault
    | decodedAnalysis text == pure analysis = []
    | otherwise = [ "decodes to another analysis" ]

fixed ∷ Drawer
fixed =
  { draw: checkedFixed fixtureSettings
  , metrics: referenceMetrics
  , textGap: fixtureSettings.textGap
  }

garamond ∷ TextMetrics → Style → Drawer
garamond metrics style =
  { draw: checkedAll style
  , metrics
  , textGap: (garamondSettings unit).textGap
  }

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
    ( { sets: _, long: _ } <$> vectorOf count genAllSet
        <*> vectorOf count genLongClause
    )
    { newSeed: mkSeed seed, size: 10 }
  long analysis = faultsOfTagged drawer
    { form: "long", analysis, connectors: 1 }
  named fault = "seed " <> show seed <> ": " <> fault

-- | The inputs of as many sets as given from each fixed seed.
seededInputs ∷ Int → Array Tagged
seededInputs count = Array.concatMap fromSeed fixedSeeds
  where
  fromSeed seed = Array.concat
    (evalGen (vectorOf count genAllSet) { newSeed: mkSeed seed, size: 10 })

-- | Each of P3-T02c's forms no completed input of which shows its
-- | geometry (`Test.PossessiveAdverbExercised`) when drawn as given.
unexercised ∷ Drawer → Array Tagged → Array String
unexercised drawer inputs = Array.filter (not <<< shown) possessiveAdverbForms
  where
  shown form = Array.any (showsOf form) inputs
  showsOf form input = input.form == form && completes drawer input
    && either (const false) (Array.any (exercises form <<< _.drawing))
      (drawer.draw input.analysis)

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

-- | Why the input does not round-trip through JSON and the command's
-- | check, why it does not draw, that it draws nothing, or each fault of
-- | its drawings, named by its form and its sentence: every input drawn,
-- | from the fixed seeds and the random sets alike, is the input
-- | round-tripped (correction 5, F4).
faultsOfTagged ∷ Drawer → Tagged → Array String
faultsOfTagged drawer input = map named
  ( roundTripFaults input.analysis
      <> either pure faultsOfAll (drawer.draw input.analysis)
  )
  where
  faultsOfAll drawings
    | Array.null drawings = [ "no drawing" ]
    | otherwise = Array.concatMap faultsOf drawings
  named fault = input.form <> " (" <> input.analysis.sentence <> "): "
    <> fault
  faultsOf checked = drawingFaults drawer.metrics drawer.textGap checked
    <> connectorFaultsOf drawer.metrics checked.drawing
    <> countFaults (Array.length (connectorsOf checked.drawing))
  countFaults found
    | found == input.connectors = []
    | otherwise = countFault found input.connectors

-- | How many connectors were drawn, and how many were wanted.
countFault ∷ Int → Int → Array String
countFault found wanted =
  [ show found <> " connectors, not " <> show wanted ]
