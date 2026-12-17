-- | The production command's grid, measured before and after SVG output.
module Test.Program.ProductionGeometry (productionGeometrySpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Foldable (for_)
import Data.Map as Map
import Data.Maybe (Maybe(..))
import Data.String (Pattern(..), joinWith, split)
import Data.Tuple (Tuple(..))
import Domain.Geometry (Units, fromInt)
import Domain.Grammar (Analysis)
import Domain.Primitive (Primitive(..))
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout.Style (sizeOf)
import Features.Notation (diagrams)
import Program.Render (FontFiles, checkedAnalysis, drawerFor)
import Test.AnalysisEncoding (encodedAnalysis)
import Test.AnalysisJson (loveConquersJson)
import Test.CompoundAnalyses (bothFriendAndFoe)
import Test.CoordinatedAnalyses (mentalMoralMuscular)
import Test.FontDisk (garamondDrawerFiles, garamondFiles)
import Test.LayoutFixtures (laidOut)
import Test.Program.Memory (memoryCapabilities)
import Test.Program.Running (runOnDisk)
import Test.RelativeAnalyses (measuresAdamsFramed)
import Test.Spec (Spec, it)
import Test.Spec.Assertions (fail, shouldEqual)
import Test.Spec.Assertions.String (shouldContain, shouldNotContain)

productionGeometrySpec ∷ Spec Unit
productionGeometrySpec = do
  it "lays out Love at 16000 units before serialization" do
    files ← liftEffect garamondDrawerFiles
    either fail checkSize (productionLove files)
  it "measures the exact advance of Love with the command's drawer" do
    files ← liftEffect garamondDrawerFiles
    either fail checkAdvance (productionLove files)
  it "prints a 16.000 em and a solid primary stroke of 1.500" do
    fonts ← garamondFiles "eb-garamond"
    let
      Tuple outcome _ = runOnDisk memoryCapabilities
        (Map.fromFoldable (fonts <> [ Tuple "love.json" loveConquersJson ]))
        [ "render", "love.json" ]
    outcome.exit `shouldEqual` 0
    outcome.stdout `shouldContain` "font-size=\"16.000\""
    outcome.stdout `shouldContain` "stroke-width=\"1.500\"/>"
    outcome.stdout `shouldNotContain` "stroke-dasharray"
  it "prints the measured dash lengths for the connector and joiners" do
    fonts ← garamondFiles "eb-garamond"
    for_ dashedExamples (checkDashes fonts)
  where
  checkSize found = found.fontSize `shouldEqual` Just (fromInt 16000)
  checkAdvance found = found.advance `shouldEqual` fromInt 30512

-- | One D09 connector, the C12 joined modifiers' line, and C11's
-- | fork joiner plus correlative link.
dashedExamples ∷ Array { analysis ∷ Analysis, strokes ∷ Int }
dashedExamples =
  [ { analysis: measuresAdamsFramed, strokes: 1 }
  , { analysis: mentalMoralMuscular, strokes: 1 }
  , { analysis: bothFriendAndFoe, strokes: 2 }
  ]

checkDashes
  ∷ Array (Tuple String String)
  → { analysis ∷ Analysis, strokes ∷ Int }
  → Aff Unit
checkDashes fonts example = do
  let
    file = Tuple "marks.json" (encodedAnalysis example.analysis)
    Tuple outcome _ = runOnDisk memoryCapabilities
      (Map.fromFoldable (fonts <> [ file ]))
      [ "render", "marks.json" ]
    count attribute = Array.length (split (Pattern attribute) outcome.stdout)
      - 1
  outcome.exit `shouldEqual` 0
  count "stroke-dasharray=" `shouldEqual` example.strokes
  -- EB Garamond T = 11264 units: ceil(0.58 T) = 6534, ceil(0.27 T) = 3042.
  count "stroke-dasharray=\"6.534 3.042\"" `shouldEqual` example.strokes

productionLove
  ∷ FontFiles
  → Either String
      { fontSize ∷ Maybe Units, advance ∷ Units }
productionLove files = do
  drawer ← lmap (joinWith "\n") (drawerFor "eb-garamond" files)
  analysis ← lmap (joinWith "\n") (checkedAnalysis loveConquersJson)
  drawing ← laidOut drawer.style (NonEmptyArray.head (diagrams analysis))
  size ← lmap show (sizeOf drawer.style "Love")
  pure
    { fontSize: Array.findMap loveSize drawing.primitives
    , advance: size.advance
    }
  where
  loveSize (LabelPrimitive { text: "Love", fontSize }) = Just fontSize
  loveSize _ = Nothing
