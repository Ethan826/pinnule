-- | A configured font's `descenders.json` decoded (P2-T04d ruling 2): the
-- | font's id and units per em, the font file's hash and the instance it
-- | was measured at (`builtFrom`), and one record for each code point
-- | whose glyph has ink below the baseline: its code point, `left` and
-- | `right`, whole font units from the glyph's origin with `left` at most
-- | `right`, and `depth`, a whole number of one or more. Each bound is
-- | read exactly across the safe integers, at most 2^53 - 1 from zero
-- | (ECMAScript's `Number.MAX_SAFE_INTEGER`), the range the fonts gate
-- | accepts (ruling 9), not only an `Int`'s 32 bits. The records are
-- | sorted by code point, each named once; a record out of order or named
-- | twice is refused where it stands. Any other field is refused.
-- | `Format.Font` matches the table against `metrics.json`.
module Format.Descenders
  ( DescenderTable
  , decodeDescenders
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Either (Either)
import Data.Foldable (sequence_)
import Data.Maybe (Maybe(..))
import Data.Number (abs)
import Data.Tuple (Tuple(..))
import Domain.Font (Depth, Descender, mkDepth)
import Domain.FontInstance (FontInstance)
import Domain.Geometry (Units, fromBigInt, toBigInt)
import Domain.TextMetrics (Positive)
import JS.BigInt as BigInt
import Format.Json
  ( DecodeFailure
  , Decoded
  , Decoder
  , Path
  , andThen
  , arrayOf
  , atField
  , atIndex
  , decodeText
  , field
  , number
  , objectOf
  , refined
  , refuseAt
  , string
  , wholeNumber
  )
import Format.Metrics (instanceAxes, lastCodePoint, positive)

-- | The file's fields: where it came from, and the records in order.
type DescenderTable =
  { id ∷ String
  , unitsPerEm ∷ Positive
  , font ∷ String
  , fontInstance ∷ FontInstance
  , descenders ∷ Array (Tuple Int Descender)
  }

-- | A record before its bounds are checked against each other.
type Unchecked =
  { codePoint ∷ Int, left ∷ Units, right ∷ Units, depth ∷ Depth }

-- | The greatest safe integer, 2^53 - 1: past it a JSON number no longer
-- | names one whole number.
largestSafe ∷ Number
largestSafe = 9007199254740991.0

-- | The first and last surrogate code points, which are no Unicode
-- | scalar value (Unicode 15.0, section 3.9, D76).
firstSurrogate ∷ Int
firstSurrogate = 0xD800

lastSurrogate ∷ Int
lastSurrogate = 0xDFFF

increasing ∷ String
increasing = "a code point greater than the record's before it"

atLeastLeft ∷ String
atLeastLeft = "a whole number at least the record's left"

table ∷ Decoder DescenderTable
table = objectOf [ "builtFrom", "descenders", "id", "unitsPerEm" ] fieldsOf
  where
  fieldsOf fields = ado
    origin ← field "builtFrom" builtFrom fields
    descenders ← field "descenders" records fields
    id ← field "id" string fields
    unitsPerEm ← field "unitsPerEm" positive fields
    in
      { id
      , unitsPerEm
      , font: origin.font
      , fontInstance: origin.fontInstance
      , descenders
      }

-- | The font file's hash and the instance it was measured at.
builtFrom ∷ Decoder { font ∷ String, fontInstance ∷ FontInstance }
builtFrom = objectOf [ "font", "instance" ] fieldsOf
  where
  fieldsOf fields = ado
    font ← field "font" string fields
    fontInstance ← field "instance" instanceAxes fields
    in { font, fontInstance }

-- | The records, each decoded at its index, then each checked to follow
-- | the one before.
records ∷ Decoder (Array (Tuple Int Descender))
records = inner { decode = decode }
  where
  inner = arrayOf record
  decode path json = andThen (ordered path) (inner.decode path json)

-- | A record whose `left` is at most its `right`, or a failure at its
-- | `right`.
record ∷ Decoder (Tuple Int Descender)
record = { expected: unchecked.expected, decode }
  where
  decode path json = andThen (boundedAt path) (unchecked.decode path json)
  boundedAt path checked
    | checked.left <= checked.right = pure (paired checked)
    | otherwise = rightBeforeLeft path checked

unchecked ∷ Decoder Unchecked
unchecked = objectOf [ "codePoint", "depth", "left", "right" ] fieldsOf
  where
  fieldsOf fields = ado
    codePoint ← field "codePoint" scalarValue fields
    depth ← field "depth" depthUnits fields
    left ← field "left" safeWhole fields
    right ← field "right" safeWhole fields
    in { codePoint, left, right, depth }

-- | A safe integer: a whole number at most 2^53 - 1 from zero.
safeWhole ∷ Decoder Units
safeWhole = refined "a whole number" safeUnits number

-- | A safe integer of one or more.
depthUnits ∷ Decoder Depth
depthUnits = refined "a whole number of one or more" mkDepth safeWhole

-- | A Unicode scalar value: a code point that is no surrogate.
scalarValue ∷ Decoder Int
scalarValue = refined "a Unicode scalar value" scalar wholeNumber
  where
  scalar codePoint
    | codePoint < 0 || codePoint > lastCodePoint = Nothing
    | codePoint >= firstSurrogate && codePoint <= lastSurrogate = Nothing
    | otherwise = Just codePoint

-- | The table, or every failure in the text.
decodeDescenders
  ∷ String → Either (NonEmptyArray DecodeFailure) DescenderTable
decodeDescenders text = decodeText table text

paired ∷ Unchecked → Tuple Int Descender
paired checked = Tuple checked.codePoint
  { left: checked.left, right: checked.right, depth: checked.depth }

-- | The number as units, if it is a safe integer.
safeUnits ∷ Number → Maybe Units
safeUnits value
  | abs value > largestSafe = Nothing
  | otherwise = wholeUnits value

-- | The number as units, if it has no fractional part.
wholeUnits ∷ Number → Maybe Units
wholeUnits value = fromBigInt <$> BigInt.fromNumber value

-- | The records, if each names a greater code point than the one before;
-- | otherwise a failure at each that does not.
ordered
  ∷ Path
  → Array (Tuple Int Descender)
  → Decoded (Array (Tuple Int Descender))
ordered path entries = entries <$ sequence_
  (Array.mapWithIndex followsAt (Array.zip entries (Array.drop 1 entries)))
  where
  followsAt index (Tuple (Tuple before _) (Tuple after _))
    | after > before = pure unit
    | otherwise = outOfOrder path index after

-- | The failure at the record's `right`, which lies before its `left`.
rightBeforeLeft ∷ ∀ a. Path → Unchecked → Decoded a
rightBeforeLeft path checked =
  refuseAt (atField "right" path) atLeastLeft
    (BigInt.toString (toBigInt checked.right))

-- | The failure at the code point of the record after the one at the
-- | index, which does not follow it.
outOfOrder ∷ ∀ a. Path → Int → Int → Decoded a
outOfOrder path index codePoint =
  refuseAt (atField "codePoint" (atIndex (index + 1) path)) increasing
    (show codePoint)
