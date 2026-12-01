module Test.Features.LayoutProperties (layoutPropertiesSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either)
import Domain.Diagram (Diagram)
import Domain.Grammar (Analysis)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Features.Layout.Style (referenceSettings)
import Test.Analyses (clearThinking, coldRain, loveConquers)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.GrammarGenerators (genAnalysis)
import Test.LayoutFixtures (drawn, drawnDiagram)
import Test.LayoutGenerators (genLongDiagram)
import Test.Metrics (referenceMetrics)
import Test.QuickCheck (Result, quickCheckGen, (===))
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutPropertiesSpec ∷ Spec Unit
layoutPropertiesSpec = describe "Features.Layout, generated" do
  it "the reference sentences have no faults" do
    map faultsOfAnalysis [ loveConquers, clearThinking, coldRain ]
      `shouldEqual` [ Right [], Right [], Right [] ]
  it "bounds hold every required box, over generated analyses" do
    liftEffect (quickCheckGen (holds boundsFaults <$> genAnalysis))
  it "no stroke crosses a text box and no text boxes overlap" do
    liftEffect (quickCheckGen (holds clearanceFaults <$> genAnalysis))
  it "bounds hold with words of up to 30 code points" do
    liftEffect (quickCheckGen (holdsDrawn boundsFaults <$> genLongDiagram))
  it "clearance holds with words of up to 30 code points" do
    liftEffect
      (quickCheckGen (holdsDrawn clearanceFaults <$> genLongDiagram))

type Check = TextMetrics → Drawing → Array String

faultsOfAnalysis ∷ Analysis → Either String (Array String)
faultsOfAnalysis analysis = Array.concatMap every <$> drawn referenceSettings
  analysis
  where
  every drawing = boundsFaults referenceMetrics drawing
    <> clearanceFaults referenceMetrics drawing

-- | The check's faults over every alternative drawn, which must be none.
holds ∷ Check → Analysis → Result
holds check analysis = either failed found
  (drawn referenceSettings analysis)
  where
  failed reason = [ reason ] === []
  found drawings = Array.concatMap (check referenceMetrics) drawings === []

holdsDrawn ∷ Check → Diagram → Result
holdsDrawn check diagram = either failed found
  (drawnDiagram referenceSettings diagram)
  where
  failed reason = [ reason ] === []
  found drawing = check referenceMetrics drawing === []
