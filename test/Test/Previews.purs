-- | Writes the three reference sentences as SVG to `.build/previews/`
-- | (T03 ruling 9, T04 ruling 8), drawn as the command line draws them:
-- | decoded from JSON, in EB Garamond with the reference settings, for the
-- | owner to judge by eye. The directory is ignored by git. The drawings
-- | are also checked for faults under EB Garamond's metrics.
module Test.Previews (previewsSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.String (joinWith)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Primitive (Drawing)
import Domain.Geometry (fromInt)
import Domain.TextMetrics (MeasureErrors, TextMetrics)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout (layout)
import Features.Layout.Failure (PlacementErrors)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , fontFamilyFor
  , mkStyle
  , settingsAt
  )
import Features.Notation (diagrams)
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (mkdir', readTextFile, writeTextFile)
import Program.Render (checkedAnalysis, documentsFor, drawerFor)
import Test.AnalysisJson (clearThinkingJson, coldRainJson, loveConquersJson)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.Fonts (ebGaramondMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Preview = { name ∷ String, json ∷ String }

type LayoutErrors = MeasureErrors (PlacementErrors ())

previewDirectory ∷ String
previewDirectory = ".build/previews"

previews ∷ Array Preview
previews =
  [ { name: "love-conquers", json: loveConquersJson }
  , { name: "clear-thinking", json: clearThinkingJson }
  , { name: "cold-rain", json: coldRainJson }
  ]

previewsSpec ∷ Spec Unit
previewsSpec = describe "previews for the owner" do
  it "writes each reference sentence's SVG in EB Garamond" do
    metrics ← liftEffect
      (readTextFile UTF8 "assets/fonts/eb-garamond/metrics.json")
    liftEffect (mkdir' previewDirectory { recursive: true, mode: perms })
    for_ previews (writePreview metrics)
  it "draws them with no faults under EB Garamond's metrics" do
    measuring ← ebGaramondMetrics
    either fail noFaults (measuring >>= faultsIn)
  where
  perms = mkPerms all all all
  noFaults faults = faults `shouldEqual` []

-- | Writes one preview and reads it back.
writePreview ∷ String → Preview → Aff Unit
writePreview metrics preview = either refuse write (documentOf metrics preview)
  where
  refuse reason = fail (preview.name <> ": " <> reason)
  write document = do
    liftEffect (writeTextFile UTF8 (pathOf preview) document)
    written ← liftEffect (readTextFile UTF8 (pathOf preview))
    written `shouldEqual` document

pathOf ∷ Preview → String
pathOf preview = previewDirectory <> "/" <> preview.name <> ".svg"

-- | The first alternative's document, as `pinnule render` writes it.
documentOf ∷ String → Preview → Either String String
documentOf metrics preview = either (Left <<< joinWith "; ") Right do
  drawer ← drawerFor "eb-garamond" metrics
  valid ← checkedAnalysis preview.json
  NonEmptyArray.head <$> documentsFor drawer valid

-- | Every bounds and clearance fault of every preview's drawings.
faultsIn ∷ TextMetrics → Either String (Array String)
faultsIn metrics = join <$> traverse (faultsOf metrics) previews

faultsOf ∷ TextMetrics → Preview → Either String (Array String)
faultsOf metrics preview = do
  valid ← either (Left <<< joinWith "; ") Right (checkedAnalysis preview.json)
  style ← either (Left <<< show) Right (checkedStyle metrics)
  drawings ← traverse (drawnWith style) (alternatives valid)
  pure (join (map (checksOf metrics) drawings))
  where
  alternatives valid = NonEmptyArray.toArray (diagrams valid)
  drawnWith style diagram = either (Left <<< show) Right
    (layout style diagram ∷ Either (Variant LayoutErrors) Drawing)

checksOf ∷ TextMetrics → Drawing → Array String
checksOf metrics drawing = boundsFaults metrics drawing
  <> clearanceFaults metrics previewSettings.textGap drawing

checkedStyle ∷ TextMetrics → Either (Variant (StyleErrors ())) Style
checkedStyle metrics = mkStyle metrics previewSettings

-- | The reference settings at 1600, naming EB Garamond first.
previewSettings ∷ Settings
previewSettings = (settingsAt (fromInt 1600))
  { fontFamily = fontFamilyFor "EB Garamond" }
