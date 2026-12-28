-- | Writes the three reference sentences as SVG to `.build/previews/`
-- | (T03 ruling 9, T04 ruling 8), drawn as the command line draws them
-- | with `--embed-font`: decoded from JSON, in EB Garamond with the
-- | reference settings and the font embedded, for the owner to judge by
-- | eye. The directory is ignored by git. Each must be the committed
-- | `docs/previews/<name>.svg`, byte for byte (P2-T04c ruling 3), and
-- | drawn without the font each must match its G2e1 geometry,
-- | kept in `test/fixtures/p2-t04c-plain/previews/`. The drawings are
-- | also checked for faults under EB Garamond's metrics. `npm run
-- | gallery` (scripts/gallery-write.mjs) writes both from `previews`.
-- |
-- | The previews in `committedPreviews` are checked the same way, their
-- | analyses read from `docs/previews/<name>.json`, committed beside
-- | their drawings and panels: S05, the mixed golden case, which the
-- | owner placed among the previews rather than the gallery (P2-T05b,
-- | session ruling R1).
module Test.Previews
  ( Preview
  , previews
  , committedPreviews
  , plainBeforeDirectory
  , previewsSpec
  , faultsOf
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap, lmap)
import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.String (joinWith)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Geometry (fromInt)
import Domain.TextMetrics (MeasureErrors, TextMetrics)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout (Crossed, layoutCrossings)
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
import Program.Render
  ( FontFiles
  , checkedAnalysis
  , documentsFor
  , drawerFor
  , withEmbeddedFont
  )
import Runtime.Files (failureReason, readBytes)
import Test.AnalysisJson (clearThinkingJson, coldRainJson, loveConquersJson)
import Test.CoordinationChecks (drawingFaults)
import Test.FontDisk (garamondDrawerFiles)
import Test.Fonts (ebGaramondMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Preview = { name ∷ String, json ∷ String }

type LayoutErrors = MeasureErrors (PlacementErrors ())

-- | A font's metrics, its embed.json and its embed.woff's bytes.
type Font =
  { metrics ∷ FontFiles, description ∷ String, bytes ∷ Array Int }

previewDirectory ∷ String
previewDirectory = ".build/previews"

previews ∷ Array Preview
previews =
  [ { name: "love-conquers", json: loveConquersJson }
  , { name: "clear-thinking", json: clearThinkingJson }
  , { name: "cold-rain", json: coldRainJson }
  ]

-- | The previews whose analyses are committed as
-- | `docs/previews/<name>.json`: S05, the mixed golden case (P2-T05b R1).
committedPreviews ∷ Array String
committedPreviews = [ "mixed-phase-2" ]

previewsSpec ∷ Spec Unit
previewsSpec = describe "previews for the owner" do
  it "writes each reference sentence's SVG in EB Garamond, font embedded" do
    font ← embeddedGaramond
    every ← everyPreview
    liftEffect (mkdir' previewDirectory { recursive: true, mode: perms })
    either fail (for_ every <<< writePreview) font
  it "draws each as committed in docs/previews, byte for byte" do
    -- P2-T04c ruling 3: every published drawing embeds the font.
    font ← embeddedGaramond
    every ← everyPreview
    either fail (for_ every <<< matchesCommitted) font
  it "draws each without the font at G2e1 geometry, byte for byte" do
    font ← embeddedGaramond
    every ← everyPreview
    either fail (for_ every <<< matchesPlainBefore) font
  it "draws them with no faults under EB Garamond's metrics" do
    measuring ← ebGaramondMetrics
    every ← everyPreview
    either fail noFaults (measuring >>= faultsIn every)
  where
  perms = mkPerms all all all
  noFaults faults = faults `shouldEqual` []

-- | The reference sentences, then each committed preview read from its
-- | analysis in `docs/previews`.
everyPreview ∷ Aff (Array Preview)
everyPreview = (previews <> _) <$> traverse committedPreview
  committedPreviews

committedPreview ∷ String → Aff Preview
committedPreview name = liftEffect (previewOf <$> readTextFile UTF8 path)
  where
  path = "docs/previews/" <> name <> ".json"
  previewOf json = { name, json }

-- | EB Garamond's metrics, its embed.json and its embed.woff's bytes, or
-- | why the WOFF could not be read.
embeddedGaramond ∷ Aff (Either String Font)
embeddedGaramond = do
  metrics ← liftEffect garamondDrawerFiles
  description ← liftEffect (readTextFile UTF8 (fontFile "embed.json"))
  read ← liftEffect (readBytes (fontFile "embed.woff"))
  pure (bimap failureReason (fontOf metrics description) read)
  where
  fontFile name = "assets/fonts/eb-garamond/" <> name
  fontOf metrics description bytes = { metrics, description, bytes }

-- | Writes one preview and reads it back.
writePreview ∷ Font → Preview → Aff Unit
writePreview font preview = either refuse write (documentOf font preview)
  where
  refuse reason = fail (preview.name <> ": " <> reason)
  write document = do
    liftEffect (writeTextFile UTF8 (pathOf preview) document)
    written ← liftEffect (readTextFile UTF8 (pathOf preview))
    written `shouldEqual` document

-- | The committed preview is the document drawn now.
matchesCommitted ∷ Font → Preview → Aff Unit
matchesCommitted font preview = do
  committed ← liftEffect (readTextFile UTF8 committedPath)
  { name: preview.name, document: Right committed }
    `shouldEqual` { name: preview.name, document: documentOf font preview }
  where
  committedPath = "docs/previews/" <> preview.name <> ".svg"

-- | The preview drawn without the font is the one the base of P2-T04c
-- | drew, written from that revision's committed SVG (round 1, F3).
matchesPlainBefore ∷ Font → Preview → Aff Unit
matchesPlainBefore font preview = do
  before ← liftEffect (readTextFile UTF8 beforePath)
  { name: preview.name, document: Right before }
    `shouldEqual` { name: preview.name, document: drawn }
  where
  drawn = plainDocumentOf font preview
  beforePath = plainBeforeDirectory <> "/" <> preview.name <> ".svg"

-- | Where the plain previews are kept.
plainBeforeDirectory ∷ String
plainBeforeDirectory = "test/fixtures/p2-t04c-plain/previews"

-- | The first alternative's document, as `pinnule render` writes it
-- | without `--embed-font`.
plainDocumentOf ∷ Font → Preview → Either String String
plainDocumentOf font preview = lmap (joinWith "; ") do
  drawer ← drawerFor "eb-garamond" font.metrics
  valid ← checkedAnalysis preview.json
  NonEmptyArray.head <$> documentsFor drawer valid

pathOf ∷ Preview → String
pathOf preview = previewDirectory <> "/" <> preview.name <> ".svg"

-- | The first alternative's document, as `pinnule render --embed-font`
-- | writes it.
documentOf ∷ Font → Preview → Either String String
documentOf font preview = lmap (joinWith "; ") do
  measured ← drawerFor "eb-garamond" font.metrics
  drawer ← withEmbeddedFont font.description font.bytes measured
  valid ← checkedAnalysis preview.json
  NonEmptyArray.head <$> documentsFor drawer valid

-- | Every bounds and clearance fault of every given preview's drawings.
faultsIn ∷ Array Preview → TextMetrics → Either String (Array String)
faultsIn every metrics = join <$> traverse (faultsOf metrics) every

-- | Every bounds and clearance fault of every alternative of an analysis
-- | given as JSON, drawn as the command line draws it.
faultsOf ∷ TextMetrics → Preview → Either String (Array String)
faultsOf metrics preview = do
  valid ← lmap (joinWith "; ") (checkedAnalysis preview.json)
  style ← lmap show (checkedStyle metrics)
  drawings ← traverse (drawnWith style) (alternatives valid)
  pure (join (map (checksOf metrics) drawings))
  where
  alternatives valid = NonEmptyArray.toArray (diagrams valid)
  drawnWith style diagram =
    lmap show
      (layoutCrossings style diagram ∷ Either (Variant LayoutErrors) Crossed)

-- | Bounds, clearance and dashed-line faults, each oracle told the
-- | crossings layout recorded.
checksOf ∷ TextMetrics → Crossed → Array String
checksOf metrics = drawingFaults metrics (previewSettings unit).textGap

checkedStyle ∷ TextMetrics → Either (Variant (StyleErrors ())) Style
checkedStyle metrics = mkStyle metrics (previewSettings unit)

-- | The reference settings at 1600, naming EB Garamond first, made when a
-- | check asks for them.
previewSettings ∷ Unit → Settings
previewSettings _ = (settingsAt (fromInt 1600))
  { fontFamily = fontFamilyFor "EB Garamond" }
