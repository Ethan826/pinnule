-- | The production command's grid, measured before and after SVG output.
module Test.Program.ProductionGeometry (productionGeometrySpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Map as Map
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Data.Tuple (Tuple(..))
import Domain.Geometry (Units, fromInt)
import Domain.Primitive (Primitive(..))
import Effect.Class (liftEffect)
import Features.Layout.Style (sizeOf)
import Features.Notation (diagrams)
import Program.Render (FontFiles, checkedAnalysis, drawerFor)
import Test.AnalysisJson (loveConquersJson)
import Test.FontDisk (garamondDrawerFiles, garamondFiles)
import Test.LayoutFixtures (laidOut)
import Test.Program.Memory (memoryCapabilities)
import Test.Program.Running (runOnDisk)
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
  where
  checkSize found = found.fontSize `shouldEqual` Just (fromInt 16000)
  checkAdvance found = found.advance `shouldEqual` fromInt 30512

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
