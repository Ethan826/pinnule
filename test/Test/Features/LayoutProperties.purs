-- | Bounds and clearance (T03 ruling 5, T04b ruling 3) over generated
-- | analyses and over diagrams with words of up to 30 code points and
-- | every role assignment, for the fixed metric with the fixtures'
-- | settings and for EB Garamond with the reference settings, where
-- | words sit on their lines.
module Test.Features.LayoutProperties (layoutPropertiesSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either)
import Domain.Diagram (Branch(..), Diagram(..), Divider(..), Role(..))
import Domain.Geometry (Units)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.Analyses (clearThinking, coldRain, loveConquers)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GaramondLayout
  ( drawnAll
  , drawnWith
  , garamondSettings
  , withGaramond
  )
import Test.GrammarGenerators (genAnalysis)
import Test.LayoutFixtures (drawn, drawnDiagram, fixtureSettings)
import Test.LayoutGenerators (genLongDiagram)
import Test.Metrics (referenceMetrics)
import Test.QuickCheck (Result, quickCheckGen, (===))
import Test.QuickCheck.Gen (randomSample')
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutPropertiesSpec ∷ Spec Unit
layoutPropertiesSpec = describe "Features.Layout, generated" do
  it "the reference sentences have no faults" do
    map faultsOfAnalysis [ loveConquers, clearThinking, coldRain ]
      `shouldEqual` [ Right [], Right [], Right [] ]
  it "bounds hold every required box, over generated analyses" do
    liftEffect (quickCheckGen (holds bounds <$> genAnalysis))
  it "no stroke crosses a text box and no text boxes overlap" do
    liftEffect (quickCheckGen (holds clearanceFaults <$> genAnalysis))
  it "the long diagrams put every role on baselines, dividers and slants" do
    sample ← liftEffect (randomSample' 400 genLongDiagram)
    map (rolesIn sample) [ baselineRoles, dividerRoles, slantRoles ]
      `shouldEqual` [ allRoles, allRoles, allRoles ]
  it "bounds hold with words of up to 30 code points" do
    liftEffect (quickCheckGen (holdsDrawn bounds <$> genLongDiagram))
  it "clearance holds with words of up to 30 code points" do
    liftEffect
      (quickCheckGen (holdsDrawn clearanceFaults <$> genLongDiagram))
  it "bounds and clearance hold in EB Garamond, over generated analyses" do
    withGaramond garamondSettings \metrics style → liftEffect
      (quickCheckGen (holdsIn metrics style every <$> genAnalysis))
  it "bounds and clearance hold in EB Garamond, with long words" do
    withGaramond garamondSettings \metrics style → liftEffect
      (quickCheckGen (holdsDrawnIn metrics style every <$> genLongDiagram))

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
  garamondCheck = check metrics garamondSettings.textGap

holdsDrawnIn ∷ TextMetrics → Style → Check → Diagram → Result
holdsDrawnIn metrics style check diagram = either failed found
  (drawnWith style diagram)
  where
  failed reason = [ reason ] === []
  found drawing = check metrics garamondSettings.textGap drawing === []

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

slantRoles ∷ Diagram → Array Role
slantRoles (ClauseDiagram baseline) = Array.concatMap branchRoles slots
  where
  slots = Array.cons baseline.first (map _.slot baseline.rest)
  branchRoles slot = map roleOf slot.branches
  roleOf branch = case branch of
    Slant slant → slant.role
    Phrase phrase → phrase.role
