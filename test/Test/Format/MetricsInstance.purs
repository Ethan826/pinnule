-- | Decoding the instance a font's metrics were measured at (T04 round 3,
-- | F10), fractional coordinates included (round 4, F13), and the small
-- | metrics tables the decoding specs build.
module Test.Format.MetricsInstance
  ( Outcome
  , instanceDecodingSpec
  , tableOf
  , builtFromInstance
  , decoded
  , refused
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Variant (Variant, inj)
import Domain.Font (fontInstanceOf)
import Domain.FontInstance (FontInstance)
import Format.Json (DecodeFailure)
import Format.Metrics (MetricsErrors, MetricsTable, decodeMetrics)
import Test.Deferred (deferred)
import Test.Fonts (ebGaramond)
import Test.Spec (Spec, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

type Outcome = Either (Variant (MetricsErrors ())) String

instanceDecodingSpec ∷ Spec Unit
instanceDecodingSpec = do
  it "decodes the committed eb-garamond instance: wght 400 only" do
    table ← ebGaramond
    map (shownInstance <<< fontInstanceOf) table
      `shouldEqual` Right "(Just (FontWeight 400)) (fromFoldable [])"
  it "decodes a weight of 700 and another axis" $ deferred \_ → do
    decodedInstance (tableAt """{ "wght": 700, "opsz": 12 }""")
      `shouldEqual` Right
        ( "(Just (FontWeight 700))"
            <> " (fromFoldable [(Tuple (AxisTag \"opsz\") (AxisValue 12))])"
        )
  it "decodes a fractional weight and opsz as written: 425.5 and 10.5"
    (deferred decodesFractional)
  it "decodes an instance with no axes as naming none" $ deferred \_ → do
    decodedInstance (tableAt "{}")
      `shouldEqual` Right "Nothing (fromFoldable [])"
  it "refuses a weight and a coordinate out of range, and a bad tag"
    (deferred refusesOutOfRange)
  it "refuses a table with no instance, and one with no builtFrom"
    (deferred refusesMissing)
  where
  decodesFractional _ =
    decodedInstance (tableAt """{ "wght": 425.5, "opsz": 10.5 }""")
      `shouldEqual` Right
        ( "(Just (FontWeight 425.5))"
            <> " (fromFoldable [(Tuple (AxisTag \"opsz\") (AxisValue 10.5))])"
        )
  refusesOutOfRange _ =
    decodedInstance (tableAt """{ "wght": 0, "wd h": 1, "slnt": 32768 }""")
      `shouldEqual` refused
        { path: "builtFrom.instance.wght"
        , expected: "a number from 1 to 1000"
        , found: "0"
        }
        [ { path: "builtFrom.instance[\"wd h\"]"
          , expected: "an OpenType axis tag: an ASCII letter, then three"
              <> " ASCII letters, digits or trailing spaces"
          , found: "\"wd h\""
          }
        , { path: "builtFrom.instance.slnt"
          , expected: "a number of at least -32768 and below 32768"
          , found: "32768"
          }
        ]
  refusesMissing _ = do
    decoded (tableOf "1000" "800" """{ "76": 1 }""" noInstance)
      `shouldEqual` refused
        { path: "builtFrom.instance", expected: "an object", found: "nothing" }
        []
    decoded withoutBuiltFrom `shouldEqual` refused
      { path: "builtFrom", expected: "an object", found: "nothing" }
      []
  noInstance = """{ "font": "f", "licenseFile": "l" }"""
  withoutBuiltFrom =
    """{ "family": "T", "unitsPerEm": 1000, "ascender": 800,"""
      <> """ "descender": 200, "tallLetter": 700, "advances": { "76": 584 } }"""

-- | A table with the units per em, ascender, advances and `builtFrom`,
-- | its id "t".
tableOf ∷ String → String → String → String → String
tableOf perEm ascender advances built =
  """{ "family": "T", "id": "t", "unitsPerEm": """ <> perEm
    <> """, "ascender": """
    <> ascender
    <> """, "descender": 200, "tallLetter": 700, "advances": """
    <> advances
    <> """, "builtFrom": """
    <> built
    <> " }"

-- | A minimal table built from the instance.
tableAt ∷ String → String
tableAt axes =
  tableOf "1000" "800" """{ "76": 584 }""" (builtFromInstance axes)

builtFromInstance ∷ String → String
builtFromInstance axes =
  """{ "font": "f", "instance": """ <> axes <> """, "licenseFile": "l" }"""

-- | The decoded table's family, or the failures.
decoded ∷ String → Outcome
decoded text = map _.family closed
  where
  closed =
    decodeMetrics text ∷ Either (Variant (MetricsErrors ())) MetricsTable

-- | The decoded table's instance, written out, or the failures.
decodedInstance ∷ String → Outcome
decodedInstance text = map (shownInstance <<< _.fontInstance) closed
  where
  closed =
    decodeMetrics text ∷ Either (Variant (MetricsErrors ())) MetricsTable

-- | The weight, then the other axes, each as `show` writes it.
shownInstance ∷ FontInstance → String
shownInstance chosen = show chosen.weight <> " " <> show chosen.axes

refused ∷ DecodeFailure → Array DecodeFailure → Outcome
refused first rest = Left
  ( inj (Proxy ∷ Proxy "undecodableMetrics")
      (NonEmptyArray.cons' first rest)
  )
