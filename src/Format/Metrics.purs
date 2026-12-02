-- | A configured font's `metrics.json` decoded (T04 ruling 2): the CSS
-- | family, the units per em, the ascender and descender, and each code
-- | point's advance, all in font units, and from `builtFrom` the instance
-- | of the font they were measured at (T04 round 3, F10). The ascender
-- | and the advances are refused where `scripts/fonts.mjs` refuses them:
-- | an ascender below one, an object of no advances (F11). `id` and
-- | `builtFrom`'s hashes record where the table came from
-- | (`tools/fonts/build.py`): `id` is allowed, the hashes are required,
-- | and none is read. Any other field is refused. An instance's
-- | coordinates may be fractional, as the font builder allows (T04 round
-- | 4, F13).
module Format.Metrics
  ( MetricsErrors
  , decodeMetrics
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Int as Int
import Data.Map as Map
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant, inj)
import Domain.Font (FontTable, fontTable)
import Domain.FontInstance
  ( AxisTag
  , AxisValue
  , FontInstance
  , FontWeight
  , mkAxisTag
  , mkAxisValue
  , mkFontWeight
  , weightTag
  )
import Domain.Geometry (fromInt)
import Domain.TextMetrics (Length, Positive, mkLength, mkPositive)
import Format.Json
  ( DecodeFailure
  , Decoder
  , atLeastOne
  , decodeText
  , entriesOf
  , field
  , fieldsBy
  , mapDecoder
  , number
  , objectOf
  , refined
  , refuseAt
  , string
  , wholeNumber
  )
import Type.Proxy (Proxy(..))

type MetricsErrors r =
  (undecodableMetrics ∷ NonEmptyArray DecodeFailure | r)

-- | One axis of an instance: the weight, or another axis by its tag.
data Axis = WeightAxis FontWeight | OtherAxis AxisTag AxisValue

-- | The greatest Unicode code point, U+10FFFF.
lastCodePoint ∷ Int
lastCodePoint = 0x10FFFF

-- | The fields a table may hold.
knownFields ∷ Array String
knownFields =
  [ "advances"
  , "ascender"
  , "builtFrom"
  , "descender"
  , "family"
  , "id"
  , "unitsPerEm"
  ]

table ∷ Decoder FontTable
table = objectOf knownFields fieldsOf
  where
  fieldsOf fields = ado
    family ← field "family" string fields
    unitsPerEm ← field "unitsPerEm" positive fields
    ascender ← field "ascender" positive fields
    descender ← field "descender" fontUnits fields
    advances ← field "advances" advanceTable fields
    fontInstance ← field "builtFrom" builtFrom fields
    in
      fontTable
        { family, unitsPerEm, ascender, descender, advances, fontInstance }

-- | Where the table came from: the font file's and the license's hashes,
-- | which `scripts/fonts.mjs` checks against the source, and the instance
-- | the font was measured at, which a drawing must ask for.
builtFrom ∷ Decoder FontInstance
builtFrom = objectOf [ "font", "instance", "licenseFile" ] fieldsOf
  where
  fieldsOf fields = ado
    _ ← field "font" string fields
    fontInstance ← field "instance" instanceAxes fields
    _ ← field "licenseFile" string fields
    in fontInstance

-- | Each axis of the instance, by its tag. JSON names each tag once, so
-- | there is at most one weight.
instanceAxes ∷ Decoder FontInstance
instanceAxes = mapDecoder instanceOf (fieldsBy axisFor)

-- | The weight axis.
weightAxis ∷ Decoder Axis
weightAxis = mapDecoder WeightAxis
  (refined "a number from 1 to 1000" mkFontWeight number)

-- | One advance or more, as `scripts/fonts.mjs` requires: a font that
-- | measures nothing is a broken font, not an analysis it cannot draw.
advanceTable ∷ Decoder (NonEmptyArray (Tuple Int Length))
advanceTable = atLeastOne "an object of one advance or more"
  (entriesOf "a code point in decimal" codePointOf fontUnits)

-- | A distance in font units, zero or more.
fontUnits ∷ Decoder Length
fontUnits = refined "a whole number of zero or more" (mkLength <<< fromInt)
  wholeNumber

positive ∷ Decoder Positive
positive = refined "a whole number of one or more" mkPositive wholeNumber

-- | The table, or every failure in the text.
decodeMetrics ∷ ∀ r. String → Either (Variant (MetricsErrors r)) FontTable
decodeMetrics text = lmap refuse (decodeText table text)
  where
  refuse failures = inj (Proxy ∷ Proxy "undecodableMetrics") failures

-- | The weight axis, or another axis by a valid tag.
axisFor ∷ String → Decoder Axis
axisFor name
  | name == weightTag = weightAxis
  | otherwise = taggedAxis name

-- | The axis by its tag, or a refusal for a name that is no tag.
taggedAxis ∷ String → Decoder Axis
taggedAxis name = maybe (notATag name) otherAxis (mkAxisTag name)

otherAxis ∷ AxisTag → Decoder Axis
otherAxis tag = mapDecoder (OtherAxis tag)
  (refined coordinateRange mkAxisValue number)
  where
  coordinateRange = "a number of at least -32768 and below 32768"

-- | A decoder that refuses whatever it meets, for a name that is no tag.
notATag ∷ ∀ a. String → Decoder a
notATag name = { expected, decode }
  where
  expected = "an OpenType axis tag: an ASCII letter, then three ASCII"
    <> " letters, digits or trailing spaces"
  decode path _ = refuseAt path expected (show name)

instanceOf ∷ Array Axis → FontInstance
instanceOf axes =
  { weight: Array.head (Array.mapMaybe weightOf axes)
  , axes: Map.fromFoldable (Array.mapMaybe taggedOf axes)
  }
  where
  weightOf axis = case axis of
    WeightAxis value → Just value
    OtherAxis _ _ → Nothing
  taggedOf axis = case axis of
    WeightAxis _ → Nothing
    OtherAxis tag value → Just (Tuple tag value)

-- | A code point written in decimal with no sign and no leading zero.
codePointOf ∷ String → Maybe Int
codePointOf key = Int.fromString key >>= kept
  where
  kept codePoint = if canonical codePoint then Just codePoint else Nothing
  canonical codePoint = show codePoint == key
    && codePoint >= 0
    && codePoint <= lastCodePoint
