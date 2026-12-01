-- | The pipeline the command line runs, without its effects: an analysis
-- | from text to valid, a configured font to a checked style, and each
-- | alternative to an SVG document. A failure is a list of message lines.
module Program.Render
  ( Drawer
  , checkedAnalysis
  , drawerFor
  , documentsFor
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either, note)
import Data.Maybe (Maybe(..))
import Data.Traversable (sequence)
import Data.Variant (Variant, match)
import Domain.Diagram (Diagram)
import Domain.Font (FontTable, familyOf, fontInstanceOf, fontMetrics)
import Domain.FontInstance (FontInstance)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (MeasureErrors, TextMetrics, lengthUnits, mkLength)
import Features.Layout (layout)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , StyleFailure(..)
  , fontFamilyFor
  , mkStyle
  , referenceFontSize
  , settingsAt
  )
import Features.Notation (diagrams)
import Features.Validate (ValidAnalysis, ValidationErrors, validate)
import Format.Analysis (AnalysisErrors, decodeAnalysis)
import Format.Json (DecodeFailure)
import Format.Metrics (MetricsErrors, decodeMetrics)
import Format.Svg (SvgErrors, serialize)
import Program.Messages
  ( decodeLine
  , styleLine
  , svgLine
  , unmeasurableLine
  , validationLine
  )

-- | A font's id, its checked style, the settings that style holds, and
-- | the instance the font was measured at.
type Drawer =
  { font ∷ String
  , style ∷ Style
  , settings ∷ Settings
  , fontInstance ∷ FontInstance
  }

-- | The analysis decoded and validated, or every failure, one a line.
checkedAnalysis ∷ String → Either (Array String) ValidAnalysis
checkedAnalysis text = either (Left <<< analysisLines) Right (valid text)

-- | The font's own settings at the reference size (owner ruling R1, T04
-- | ruling 5), checked against its metrics there, or every failure, one a
-- | line.
drawerFor ∷ String → String → Either (Array String) Drawer
drawerFor font text = do
  table ← either (Left <<< metricsLines font) Right (decodedMetrics text)
  size ← note [ styleLine font (Negative "fontSize") ]
    (mkLength referenceFontSize)
  drawerWith font table (fontMetrics table size)

-- | One document per alternative, in order, or every alternative's
-- | failure, one a line.
documentsFor
  ∷ Drawer → ValidAnalysis → Either (Array String) (NonEmptyArray String)
documentsFor drawer analysis = case failures of
  [] → allDrawn drawn
  _ → Left failures
  where
  drawn = NonEmptyArray.mapWithIndex (documentOf drawer) (diagrams analysis)
  failures = Array.mapMaybe failureOf (NonEmptyArray.toArray drawn)
  failureOf result = either Just (const Nothing) result

-- | The settings R1 derives for the metrics, the style they check to.
drawerWith
  ∷ String → FontTable → TextMetrics → Either (Array String) Drawer
drawerWith font table metrics = either (Left <<< styleLines font) toDrawer
  (checkedStyle metrics settings)
  where
  settings = settingsFor table metrics
  toDrawer style =
    Right { font, style, settings, fontInstance: fontInstanceOf table }

-- | The settings at the reference size for the font's descent there,
-- | naming the font's family first.
settingsFor ∷ FontTable → TextMetrics → Settings
settingsFor table metrics = scaled
  { fontFamily = fontFamilyFor (familyOf table) }
  where
  scaled = settingsAt
    { fontSize: referenceFontSize, descent: lengthUnits metrics.descent }

documentOf ∷ Drawer → Int → Diagram → Either String String
documentOf drawer alternative diagram = do
  drawing ← either (Left <<< unmeasured) Right (laidOut drawer.style diagram)
  either (Left <<< svgLine alternative) Right (written drawer drawing)
  where
  unmeasured = match
    { unmeasurable: unmeasurableLine drawer.font alternative }

allDrawn
  ∷ NonEmptyArray (Either String String)
  → Either (Array String) (NonEmptyArray String)
allDrawn drawn = either (Left <<< Array.singleton) Right (sequence drawn)

analysisLines
  ∷ Variant (AnalysisErrors (ValidationErrors ())) → Array String
analysisLines = match
  { undecodableAnalysis: map decodeLine <<< NonEmptyArray.toArray
  , invalidAnalysis: map validationLine <<< NonEmptyArray.toArray
  }

metricsLines ∷ String → Variant (MetricsErrors ()) → Array String
metricsLines font = match
  { undecodableMetrics: map (metricsLine font) <<< NonEmptyArray.toArray }

metricsLine ∷ String → DecodeFailure → String
metricsLine font failure =
  "font " <> font <> ": metrics.json: " <> decodeLine failure

styleLines ∷ String → Variant (StyleErrors ()) → Array String
styleLines font = match
  { invalidStyle: map (styleLine font) <<< NonEmptyArray.toArray }

valid
  ∷ String
  → Either (Variant (AnalysisErrors (ValidationErrors ()))) ValidAnalysis
valid text = decodeAnalysis text >>= validate

decodedMetrics ∷ String → Either (Variant (MetricsErrors ())) FontTable
decodedMetrics = decodeMetrics

checkedStyle
  ∷ TextMetrics → Settings → Either (Variant (StyleErrors ())) Style
checkedStyle = mkStyle

laidOut ∷ Style → Diagram → Either (Variant (MeasureErrors ())) Drawing
laidOut = layout

-- | The drawing in the drawer's family, at the instance its font was
-- | measured at.
written ∷ Drawer → Drawing → Either (Variant (SvgErrors ())) String
written drawer = serialize
  { fontFamily: drawer.settings.fontFamily
  , fontInstance: drawer.fontInstance
  , margin: drawer.settings.margin
  }
