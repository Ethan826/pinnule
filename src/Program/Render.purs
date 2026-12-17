-- | The pipeline the command line runs, without its effects: an analysis
-- | from text to valid, a configured font to a checked style, and each
-- | alternative to an SVG document. A failure is a list of message lines.
module Program.Render
  ( Drawer
  , FontFiles
  , checkedAnalysis
  , drawerFor
  , withEmbeddedFont
  , documentsFor
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap, lmap)
import Data.Either (Either(..), either, note)
import Data.Maybe (Maybe(..))
import Data.Foldable (traverse_)
import Data.Set (Set)
import Data.Traversable (sequence)
import Data.Variant (Variant, match, onMatch)
import Domain.Diagram (Diagram)
import Domain.Diagram.Labels (diagramLabels)
import Domain.Font (FontTable, familyOf, fontInstanceOf, fontMetrics)
import Domain.FontInstance (FontInstance)
import Domain.Primitive (Drawing)
import Domain.TextMetrics (MeasureErrors, TextMetrics, mkLength)
import Features.Layout (layout)
import Features.Layout.Failure (PlacementErrors)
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
import Format.Base64 (encodeBytes)
import Format.Embedding (EmbeddingErrors, decodeEmbedding)
import Format.Json (DecodeFailure)
import Format.Font
  ( DescendersErrors
  , DescendersFailure(..)
  , decodeFont
  )
import Format.Metrics (MetricsErrors)
import Format.Svg (EmbeddedFont, SvgErrors, checkCoverage, serialize)
import Program.Messages
  ( decodeLine
  , decodingLines
  , styleLine
  , svgLine
  , unmeasurableLine
  , unplaceableLine
  , reservedLine
  , validationLine
  )
import Program.Wording (armLine, connectorLine)

-- | A font's id and family, its checked style, the settings that style
-- | holds, the instance the font was measured at, and the font to embed
-- | in each drawing, if any (P2-T04c ruling 1).
type Drawer =
  { font ∷ String
  , family ∷ String
  , style ∷ Style
  , settings ∷ Settings
  , fontInstance ∷ FontInstance
  , embeddedFont ∷ Maybe EmbeddedFont
  }

-- | A font's two tables, each read as text, and the path the descenders
-- | were read from.
type FontFiles =
  { metrics ∷ String, descenders ∷ String, descendersPath ∷ String }

-- | The analysis decoded and validated, or every failure, one a line.
checkedAnalysis ∷ String → Either (Array String) ValidAnalysis
checkedAnalysis text = lmap analysisLines (valid text)

-- | The reference settings naming the font (T04 ruling 5, T04b ruling
-- | 1), checked into a style with its metrics at the reference size, or
-- | every failure, one a line. A failure of the descenders names their
-- | file by the path given (P2-T04d ruling 2).
drawerFor ∷ String → FontFiles → Either (Array String) Drawer
drawerFor font files = do
  table ← lmap (fontLines font files.descendersPath) (decodedFont files)
  size ← note [ styleLine font (Negative "fontSize") ]
    (mkLength referenceFontSize)
  drawerWith font table (fontMetrics table size)

-- | The drawer with its font's `embed.woff` to embed, its bytes, and the
-- | code points that `embed.json` says it covers, or every failure of
-- | that file, one a line.
withEmbeddedFont
  ∷ String → Array Int → Drawer → Either (Array String) Drawer
withEmbeddedFont description bytes drawer =
  bimap (embeddingLines drawer.font) withFont (decodedEmbedding description)
  where
  withFont codePoints = drawer
    { embeddedFont = Just
        { family: drawer.family, woff: encodeBytes bytes, codePoints }
    }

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

-- | The settings for the font, the style they check to with its metrics.
drawerWith
  ∷ String → FontTable → TextMetrics → Either (Array String) Drawer
drawerWith font table metrics =
  bimap (styleLines font) toDrawer (checkedStyle metrics settings)
  where
  settings = settingsFor table
  toDrawer style =
    { font
    , family: familyOf table
    , style
    , settings
    , fontInstance: fontInstanceOf table
    , embeddedFont: Nothing
    }

-- | The settings at the reference size, the same for every font (T04b
-- | ruling 1), naming the font's family first.
settingsFor ∷ FontTable → Settings
settingsFor table = (settingsAt referenceFontSize)
  { fontFamily = fontFamilyFor (familyOf table) }

-- | The alternative's document. With a font to embed, every label layout
-- | will measure, an understood joiner's included, is checked against
-- | the font's code points first, so a label the metrics lack too is
-- | refused as uncovered (P2-T04c ruling 2, round 2 F4); without one,
-- | layout's refusal stands.
documentOf ∷ Drawer → Int → Diagram → Either String String
documentOf drawer alternative diagram = do
  lmap (svgLine alternative)
    (traverse_ (checkCoverage (diagramLabels diagram)) drawer.embeddedFont)
  drawing ← lmap unmeasured (laidOut drawer.style diagram)
  lmap (svgLine alternative) (written drawer drawing)
  where
  unmeasured = match
    { unmeasurable: unmeasurableLine drawer.font alternative
    , unplaceable: unplaceableLine alternative
    , reservedCrossed: reservedLine alternative
    , connector: connectorLine alternative
    , unsupportedArm: armLine alternative
    }

allDrawn
  ∷ NonEmptyArray (Either String String)
  → Either (Array String) (NonEmptyArray String)
allDrawn drawn = lmap Array.singleton (sequence drawn)

analysisLines
  ∷ Variant (AnalysisErrors (ValidationErrors ())) → Array String
analysisLines = onMatch
  { invalidAnalysis: map validationLine <<< NonEmptyArray.toArray }
  decodingLines

fontLines
  ∷ String
  → String
  → Variant (MetricsErrors (DescendersErrors ()))
  → Array String
fontLines font path = match
  { undecodableMetrics: map (metricsLine font) <<< NonEmptyArray.toArray
  , unusableDescenders: descendersLines font path
  }

metricsLine ∷ String → DecodeFailure → String
metricsLine font failure =
  "font " <> font <> ": metrics.json: " <> decodeLine failure

-- | Each failure of the descenders, named with the font and their path.
descendersLines ∷ String → String → DescendersFailure → Array String
descendersLines font path failure = map named (lines failure)
  where
  named line = "font " <> font <> ": " <> path <> ": " <> line
  lines = case _ of
    UndecodableDescenders failures →
      map decodeLine (NonEmptyArray.toArray failures)
    MismatchedDescenders mismatches → NonEmptyArray.toArray mismatches

embeddingLines ∷ String → Variant (EmbeddingErrors ()) → Array String
embeddingLines font = match
  { undecodableEmbedding: map (embeddingLine font) <<< NonEmptyArray.toArray
  }

embeddingLine ∷ String → DecodeFailure → String
embeddingLine font failure =
  "font " <> font <> ": embed.json: " <> decodeLine failure

styleLines ∷ String → Variant (StyleErrors ()) → Array String
styleLines font = match
  { invalidStyle: map (styleLine font) <<< NonEmptyArray.toArray }

valid
  ∷ String
  → Either (Variant (AnalysisErrors (ValidationErrors ()))) ValidAnalysis
valid text = decodeAnalysis text >>= validate

decodedFont
  ∷ FontFiles
  → Either (Variant (MetricsErrors (DescendersErrors ()))) FontTable
decodedFont files =
  decodeFont { metrics: files.metrics, descenders: files.descenders }

decodedEmbedding ∷ String → Either (Variant (EmbeddingErrors ())) (Set Int)
decodedEmbedding = decodeEmbedding

checkedStyle
  ∷ TextMetrics → Settings → Either (Variant (StyleErrors ())) Style
checkedStyle = mkStyle

laidOut
  ∷ Style
  → Diagram
  → Either (Variant (MeasureErrors (PlacementErrors ()))) Drawing
laidOut = layout

-- | The drawing in the drawer's family, at the instance its font was
-- | measured at, with the font embedded if the drawer has one.
written ∷ Drawer → Drawing → Either (Variant (SvgErrors ())) String
written drawer = serialize
  { fontFamily: drawer.settings.fontFamily
  , fontInstance: drawer.fontInstance
  , margin: drawer.settings.margin
  , embeddedFont: drawer.embeddedFont
  }
