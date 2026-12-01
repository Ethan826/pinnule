-- | Decoding a font's metrics (T04 ruling 2), measuring with the committed
-- | EB Garamond table, and the reference style for it (rulings 3 and 4).
module Test.Format.Metrics (metricsDecodingSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Variant (Variant, inj)
import Domain.Font (familyOf)
import Domain.Geometry (Units, fromInt)
import Domain.TextMetrics (TextMetrics, Unmeasurable, lengthUnits)
import Effect.Aff (Aff)
import Features.Layout.Style
  ( Settings
  , StyleErrors
  , StyleFailure(..)
  , mkStyle
  , settingsAt
  )
import Test.Fonts (ebGaramond, ebGaramondMetrics)
import Test.Format.MetricsInstance
  ( builtFromInstance
  , decoded
  , instanceDecodingSpec
  , refused
  , tableOf
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)
import Type.Proxy (Proxy(..))

metricsDecodingSpec ∷ Spec Unit
metricsDecodingSpec = describe "Format.Metrics and EB Garamond" do
  it "decodes the committed eb-garamond metrics" do
    table ← ebGaramond
    map familyOf table `shouldEqual` Right "EB Garamond"
  it "measures Love at 1600 as the sum rounded up once" do
    -- L 584, o 495, v 438, e 390: ceil(1907 × 1600 / 1000) = ceil(3051.2)
    -- = 3052.
    withMetrics \metrics → advanceIn metrics "Love"
      `shouldEqual` Right (fromInt 3052)
  it "rounds the ascent and descent up" do
    -- ceil(1007 × 1.6) = ceil(1611.2) = 1612; ceil(298 × 1.6) = 477.
    withMetrics \metrics → do
      lengthUnits metrics.ascent `shouldEqual` fromInt 1612
      lengthUnits metrics.descent `shouldEqual` fromInt 477
  it "does not round up a sum that lands on a whole unit" do
    -- o: 495 × 1.6 = 792.
    withMetrics \metrics → advanceIn metrics "o"
      `shouldEqual` Right (fromInt 792)
  it "rounds the sum, not each code point: LL is 1869, not 1870" do
    -- L: 584 × 1.6 = 934.4. Rounding each gives 935 + 935 = 1870; the
    -- sum 1168 × 1.6 = 1868.8 gives 1869.
    withMetrics \metrics → advanceIn metrics "LL"
      `shouldEqual` Right (fromInt 1869)
  it "refuses a code point the font lacks, naming it and its word" do
    withMetrics \metrics → advanceIn metrics "Love 中"
      `shouldEqual` Left { character: "中", codePoint: 20013, word: "中" }
  it "accepts the font's own style, and refuses a text gap of 551" do
    -- R1 gives textGap 477 + 75 + 100 = 652. 2 × 552 = 1104 = 2 × 477
    -- + 150: 552 is the least gap the descent of 477 allows beside the
    -- Primary width.
    withMetrics \metrics → do
      (ownSettings metrics).textGap `shouldEqual` fromInt 652
      verdict metrics (ownSettings metrics) `shouldEqual` Right unit
      verdict metrics ((ownSettings metrics) { textGap = fromInt 552 })
        `shouldEqual` Right unit
      verdict metrics ((ownSettings metrics) { textGap = fromInt 551 })
        `shouldEqual` styleRefused "textGap ≥ descent + primary width / 2"
  it "refuses a table with a missing field, naming it" do
    decoded withoutAscender `shouldEqual` refused
      { path: "ascender"
      , expected: "a whole number of one or more"
      , found: "nothing"
      }
      []
  it "refuses an ascender of zero, and accepts one of one" do
    decoded (tableWithAscender "0") `shouldEqual` refused
      { path: "ascender"
      , expected: "a whole number of one or more"
      , found: "0"
      }
      []
    decoded (tableWithAscender "1") `shouldEqual` Right "T"
  it "refuses an empty advances object, and accepts one advance" do
    decoded (tableWith "1000" "{}") `shouldEqual` refused
      { path: "advances"
      , expected: "an object of one advance or more"
      , found: "an empty object"
      }
      []
    decoded (tableWith "1000" """{ "0": 0 }""") `shouldEqual` Right "T"
    decoded (tableWith "1000" "5") `shouldEqual` refused
      { path: "advances"
      , expected: "an object of one advance or more"
      , found: "5"
      }
      []
  it "keeps the failures inside advances, not only the object's" do
    decoded (tableWith "1000" """{ "76": -5 }""") `shouldEqual` refused
      { path: "advances[\"76\"]"
      , expected: "a whole number of zero or more"
      , found: "-5"
      }
      []
  it "refuses a negative advance, at its code point" do
    decoded (tableWith "1000" """{ "76": -5, "111": 495 }""")
      `shouldEqual` refused
        { path: "advances[\"76\"]"
        , expected: "a whole number of zero or more"
        , found: "-5"
        }
        []
  it "refuses units per em of zero and a key that is no code point" do
    decoded (tableWith "0" """{ "x": 5, "076": 5 }""") `shouldEqual` refused
      { path: "unitsPerEm"
      , expected: "a whole number of one or more"
      , found: "0"
      }
      [ { path: "advances.x"
        , expected: "a code point in decimal"
        , found: "\"x\""
        }
      , { path: "advances[\"076\"]"
        , expected: "a code point in decimal"
        , found: "\"076\""
        }
      ]
  instanceDecodingSpec
  it "accepts a minimal table" do
    decoded (tableWith "1000" """{ "76": 584 }""") `shouldEqual` Right "T"
  where
  withoutAscender =
    """{ "family": "T", "unitsPerEm": 1000, "descender": 200,"""
      <> """ "advances": { "76": 584 }, "builtFrom": """
      <> builtFrom
      <> " }"
  tableWith perEm advances = tableOf perEm "800" advances builtFrom
  tableWithAscender ascender =
    tableOf "1000" ascender """{ "76": 584 }""" builtFrom
  builtFrom = builtFromInstance """{ "wght": 400 }"""

-- | Runs the check with EB Garamond at 1600 units, or fails.
withMetrics ∷ (TextMetrics → Aff Unit) → Aff Unit
withMetrics check = ebGaramondMetrics >>= either fail check

advanceIn ∷ TextMetrics → String → Either Unmeasurable Units
advanceIn metrics text = lengthUnits <$> metrics.advance text

-- | The settings R1 derives for the metrics at 1600 units.
ownSettings ∷ TextMetrics → Settings
ownSettings metrics = settingsAt
  { fontSize: fromInt 1600, descent: lengthUnits metrics.descent }

verdict
  ∷ TextMetrics → Settings → Either (Variant (StyleErrors ())) Unit
verdict metrics settings = map (const unit) (mkStyle metrics settings)

styleRefused ∷ String → Either (Variant (StyleErrors ())) Unit
styleRefused relation = Left
  ( inj (Proxy ∷ Proxy "invalidStyle")
      (NonEmptyArray.singleton (Unmet relation))
  )
