-- | Bounds and clearance over generated analyses with complements
-- | (P3-T01; `Test.ComplementAnalysisGenerators`), validated, turned into
-- | diagrams by notation and laid out, with the fixed metric and the
-- | fixtures' settings and with EB Garamond and the reference settings.
-- | Each form is read back from the analyses drawn, not from the
-- | generator, and every form must be among them.
module Test.Features.LayoutComplementsGenerated
  ( layoutComplementsGenerated
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, either)
import Data.Maybe (maybe)
import Data.Traversable (traverse)
import Domain.Geometry (Units)
import Domain.Grammar
  ( Analysis
  , ComplementedPart
  , Sentence(..)
  , predicateComplementedParts
  , predicateSharedComplement
  )
import Domain.Grammar.Complement (Complement(..), complementAttribute)
import Domain.Grammar.Coordination (Compound(..), compoundItems)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.ComplementAnalysisGenerators (genComplementSet)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.LayoutFixtures (drawn, fixtureSettings)
import Test.Metrics (referenceMetrics)
import Test.QuickCheck (Result, quickCheckGen', (===))
import Test.QuickCheck.Gen (randomSample')
import Test.Sampled (SampledGroup, Sizes, property, sampled)
import Test.Spec.Assertions (shouldEqual)

-- | How many sets of the four forms each property draws: 40 in the slow
-- | tier, 5 in the fast tier.
setSizes ∷ Sizes
setSizes = { small: 5, full: 40 }

-- | Every form, in the order the census lists what it finds.
everyForm ∷ Array String
everyForm = [ "compound", "objective", "shared", "subjective" ]

-- | The generated properties, with their sample sizes.
layoutComplementsGenerated ∷ SampledGroup
layoutComplementsGenerated =
  { path: [ "Features.Layout, generated complements" ]
  , checks:
      [ sampled setSizes "generates every form of complement" census
      , property setSizes "bounds and clearance hold with the fixed metric"
          (fixedHolds <$> genComplementSet)
      , sampled setSizes "bounds and clearance hold in EB Garamond"
          garamondProperty
      ]
  }
  where
  census size = do
    sample ← liftEffect (randomSample' size genComplementSet)
    Array.sort (Array.nub (Array.concatMap formsOf (Array.concat sample)))
      `shouldEqual` everyForm
  garamondProperty runs = withGaramond (garamondSettings unit) \metrics style →
    liftEffect
      (quickCheckGen' runs (garamondHolds metrics style <$> genComplementSet))

-- | The forms of complement the analysis holds, read from its tree.
formsOf ∷ Analysis → Array String
formsOf analysis = Array.concatMap clauseForms
  (NonEmptyArray.toArray analysis.alternatives)
  where
  clauseForms (SimpleSentence clause) =
    Array.concatMap partForms
      ( NonEmptyArray.toArray
          (compoundItems (predicateComplementedParts clause.predicate))
      )
      <> maybe [] sharedForms (predicateSharedComplement clause.predicate)
  sharedForms attributes = [ "shared" ] <> compoundForm attributes

-- | A part's complement's kind, and whether it is compound.
partForms ∷ ComplementedPart → Array String
partForms part = maybe [] formOf part.complement
  where
  formOf complement = [ kindOf complement ]
    <> compoundForm (complementAttribute complement)
  kindOf complement = case complement of
    Subjective _ → "subjective"
    Objective _ → "objective"

compoundForm ∷ ∀ a. Compound a → Array String
compoundForm attributes = case attributes of
  Single _ → []
  Coordinated _ → [ "compound" ]

fixedHolds ∷ Array Analysis → Result
fixedHolds analyses = faultsOrReasons
  (traverse (drawn fixtureSettings) analyses)
  (faultsOf referenceMetrics fixtureSettings.textGap)

garamondHolds ∷ TextMetrics → Style → Array Analysis → Result
garamondHolds metrics style analyses = faultsOrReasons
  (traverse (drawnAll style) analyses)
  (namedBy analyses (faultsOf metrics (garamondSettings unit).textGap))

-- | Each drawing's faults, and where there are any, the sentences they
-- | were found in, so that a failing run can be drawn again.
namedBy
  ∷ Array Analysis → (Drawing → Array String) → Drawing → Array String
namedBy analyses faults drawing =
  if Array.null found then [] else withSentences
  where
  found = faults drawing
  withSentences = found <> map _.sentence analyses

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
