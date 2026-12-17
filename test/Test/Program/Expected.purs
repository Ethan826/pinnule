-- | What the command line should print, assembled in the test from the
-- | library's own steps (decode, validate, check the style against EB
-- | Garamond at 16000 units, lay out, serialize) with the settings written
-- | out by hand, not computed by the code under test.
module Test.Program.Expected
  ( expectedLoveConquers
  , expectedDocuments
  , usageLine
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.String (joinWith)
import Data.Traversable (traverse)
import Data.Bifunctor (lmap)
import Data.Either (Either, either, note)
import Data.Map as Map
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Font (FontTable, fontMetrics)
import Domain.FontInstance (FontWeight, mkFontWeight)
import Domain.Geometry (fromInt)
import Domain.Primitive (Pattern(..))
import Domain.TextMetrics (MeasureErrors, mkLength)
import Effect.Aff (Aff)
import Features.Layout (layout)
import Features.Layout.Failure (PlacementErrors)
import Features.Layout.Style (Settings, StyleErrors, mkStyle)
import Features.Notation (diagrams)
import Features.Validate (ValidationErrors, validate)
import Format.Analysis (AnalysisErrors, decodeAnalysis)
import Format.Svg (Style, SvgErrors, serialize)
import Test.AnalysisJson (loveConquersJson)
import Test.Fonts (ebGaramond)

type Errors = Variant (AnalysisErrors (ValidationErrors DrawErrors))

type DrawErrors =
  StyleErrors (MeasureErrors (PlacementErrors (SvgErrors ())))

-- | The usage the command prints after an argument error.
usageLine ∷ String
usageLine =
  "usage: pinnule render <analysis.json> [--font <id>] [--out-dir <dir>]\n"
    <> "                      [--embed-font] [--from json|conllu]\n"
    <> "       pinnule check <analysis.json> [--from json|conllu]\n"
    <> "A .conllu file is read as CoNLL-U; - reads standard input.\n"

-- | EB Garamond's settings at 16000 units, written out by hand from T04b
-- | rulings 1 and 2: textGap 1500 / 2 + 16000 / 16 = 1750, hangGap 1500 / 2
-- | + 3 × 16000 / 8 = 6750, each other spacing its fraction of 16000, and
-- | the family named first.
settings ∷ Settings
settings =
  { fontSize: fromInt 16000
  , fontFamily: "\"EB Garamond\", \"Iowan Old Style\", "
      <> "\"Palatino Linotype\", Palatino, \"Book Antiqua\", Georgia, serif"
  , textGap: fromInt 1750
  , hangGap: fromInt 6750
  , slotGap: fromInt 8000
  , wordPadding: fromInt 4000
  , subjectDividerRise: fromInt 14000
  , subjectDividerDrop: fromInt 14000
  , objectDividerRise: fromInt 14000
  , attachmentGap: fromInt 8000
  , slantExtension: fromInt 4000
  , possessiveLeg: fromInt 24000
  , bandHeight: fromInt 4000
  , margin: fromInt 10000
  , lines:
      { primary: { width: fromInt 1500, pattern: Solid }
      , secondary: { width: fromInt 750, pattern: Solid }
      , connector: { width: fromInt 750, pattern: Dotted }
      }
  }

-- | "Love conquers." as SVG in EB Garamond, or why it could not be drawn.
expectedLoveConquers ∷ Aff String
expectedLoveConquers = joinWith "" <$> expectedDocuments loveConquersJson

-- | Each alternative of the analysis as SVG in EB Garamond, in order, or
-- | why they could not be drawn, as the only element.
expectedDocuments ∷ String → Aff (Array String)
expectedDocuments json = documentsOrFailure <$> ebGaramond
  where
  documentsOrFailure decoded =
    either Array.singleton identity (decoded >>= svgsOf json)

svgsOf ∷ String → FontTable → Either String (Array String)
svgsOf json table = do
  size ← note "16000 refused" (mkLength (fromInt 16000))
  weight ← note "400 refused" (mkFontWeight 400.0)
  lmap show (documentsOf weight (fontMetrics table size))
  where
  documentsOf weight metrics = do
    analysis ← decodeAnalysis json
    valid ← validate analysis
    style ← mkStyle metrics settings
    traverse (documentOf weight style)
      (NonEmptyArray.toArray (diagrams valid))
  documentOf weight style diagram = do
    drawing ← layout style diagram
    serialize (svgStyle weight) drawing ∷ Either Errors String

-- | EB Garamond's family, its source's instance (wght 400, from
-- | `assets/fonts/eb-garamond/source.json`) and the margin, by hand.
svgStyle ∷ FontWeight → Style
svgStyle weight =
  { fontFamily: settings.fontFamily
  , fontInstance: { weight: Just weight, axes: Map.empty }
  , margin: settings.margin
  , embeddedFont: Nothing
  }
