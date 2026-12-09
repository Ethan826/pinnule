-- | Bounds and clearance (T03 ruling 5, T04b ruling 3) over generated
-- | analyses and over diagrams with words of up to 30 code points and
-- | every role assignment, for the fixed metric with the fixtures'
-- | settings and for EB Garamond with the reference settings, where
-- | words sit on their lines.
module Test.Features.LayoutProperties
  ( layoutProperties
  , faultsOfAnalysis
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Domain.Diagram (Branch(..), Diagram(..), Divider(..), Role(..))
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout
  ( drawnAll
  , drawnWith
  , garamondSettings
  , withGaramond
  )
import Test.GrammarGenerators (genAnalysis)
import Test.LayoutDiagrams (plainSlotsOf)
import Test.LayoutFixtures (drawn, drawnDiagram, fixtureSettings)
import Test.LayoutGenerators (genLongDiagram)
import Test.Metrics (referenceMetrics)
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

-- | How many diagrams the reach of the generator is judged on, in both
-- | tiers: a smaller sample could miss a role it must reach.
reachSizes ∷ Sizes
reachSizes = { small: 400, full: 400 }

-- | Layout's generated properties, with their sample sizes (P2-T04e
-- | ruling 4); the worked case is in `Test.Features.LayoutPropertiesSpec`.
layoutProperties ∷ SampledGroup
layoutProperties =
  { path: [ "Features.Layout, generated" ]
  , checks:
      [ property defaultSizes
          "bounds hold every required box, over generated analyses"
          (holds bounds <$> genAnalysis)
      , property defaultSizes
          "no stroke crosses a text box and no text boxes overlap"
          (holds clearanceFaults <$> genAnalysis)
      , sampled reachSizes
          "the long diagrams put every role on baselines, dividers and slants"
          reachesRoles
      , property defaultSizes
          "bounds hold with words of up to 30 code points"
          (holdsDrawn bounds <$> genLongDiagram)
      , property defaultSizes
          "clearance holds with words of up to 30 code points"
          (holdsDrawn clearanceFaults <$> genLongDiagram)
      , sampled defaultSizes
          "bounds and clearance hold in EB Garamond, over generated analyses"
          (inGaramond analysesHold)
      , sampled defaultSizes
          "bounds and clearance hold in EB Garamond, with long words"
          (inGaramond longWordsHold)
      ]
  }
  where
  analysesHold metrics style = holdsIn metrics style every <$> genAnalysis
  longWordsHold metrics style =
    holdsDrawnIn metrics style every <$> genLongDiagram
  reachesRoles size = do
    sample ← liftEffect (randomSample' size genLongDiagram)
    map (rolesIn sample) [ baselineRoles, dividerRoles, slantRoles ]
      `shouldEqual` [ allRoles, allRoles, allRoles ]

-- | A property checked in EB Garamond with the reference settings, at the
-- | tier's size.
inGaramond
  ∷ (TextMetrics → Style → Gen Result) → Int → Aff Unit
inGaramond generatorIn runs = withGaramond (garamondSettings unit) check
  where
  check metrics style = liftEffect
    (quickCheckGen' runs (generatorIn metrics style))

-- | A check of a drawing measured with the metrics and laid out with the
-- | text gap.
type Check = TextMetrics → Units → Drawing → Array String

bounds ∷ Check
bounds metrics _ = boundsFaults metrics

-- | Both checks.
every ∷ Check
every metrics textGap drawing =
  bounds metrics textGap drawing <> clearanceFaults metrics textGap drawing

faultsOfAnalysis ∷ Analysis → Either String (Array String)
faultsOfAnalysis analysis = Array.concatMap fixtureChecks
  <$> drawn fixtureSettings analysis
  where
  fixtureChecks = every referenceMetrics fixtureSettings.textGap

-- | The check's faults over every alternative drawn, which must be none.
holds ∷ Check → Analysis → Result
holds check analysis = either failed found
  (drawn fixtureSettings analysis)
  where
  failed reason = [ reason ] === []
  found drawings = Array.concatMap fixtureCheck drawings === []
  fixtureCheck = check referenceMetrics fixtureSettings.textGap

holdsDrawn ∷ Check → Diagram → Result
holdsDrawn check diagram = either failed found
  (drawnDiagram fixtureSettings diagram)
  where
  failed reason = [ reason ] === []
  found drawing =
    check referenceMetrics fixtureSettings.textGap drawing === []

-- | As `holds`, with the metrics and the style given; the style is
-- | checked from the reference settings, whose text gap it lays out with.
holdsIn ∷ TextMetrics → Style → Check → Analysis → Result
holdsIn metrics style check analysis = either failed found
  (drawnAll style analysis)
  where
  failed reason = [ reason ] === []
  found drawings = Array.concatMap garamondCheck drawings === []
  garamondCheck = check metrics (garamondSettings unit).textGap

holdsDrawnIn ∷ TextMetrics → Style → Check → Diagram → Result
holdsDrawnIn metrics style check diagram = either failed found
  (drawnWith style diagram)
  where
  failed reason = [ reason ] === []
  found drawing = check metrics (garamondSettings unit).textGap drawing === []

allRoles ∷ Array Role
allRoles = [ Primary, Secondary, Connector ]

-- | The roles, of those three, that occur anywhere in the sample.
rolesIn ∷ Array Diagram → (Diagram → Array Role) → Array Role
rolesIn sample rolesOf = Array.filter occurs allRoles
  where
  occurs role = Array.elem role (Array.concatMap rolesOf sample)

baselineRoles ∷ Diagram → Array Role
baselineRoles (ClauseDiagram baseline) = [ baseline.role ]

dividerRoles ∷ Diagram → Array Role
dividerRoles (ClauseDiagram baseline) = map (roleOf <<< _.divider)
  baseline.rest
  where
  roleOf divider = case divider of
    SubjectPredicate role → role
    DirectObject role → role
    Complement role → role

slantRoles ∷ Diagram → Array Role
slantRoles diagram = Array.concatMap branchRoles (plainSlotsOf diagram)
  where
  branchRoles slot = map roleOf slot.branches
  roleOf branch = case branch of
    Slant slant → slant.role
    Phrase phrase → phrase.role
    Coordination coordination → coordination.role
