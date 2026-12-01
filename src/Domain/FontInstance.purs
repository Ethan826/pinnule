-- | The instance of a variable font a table was measured at (T04 round 3,
-- | F10): `tools/fonts/build.py` measures the font at the axis values its
-- | source names, so a drawing must ask a renderer for the same ones. The
-- | weight axis, `wght`, is kept apart, since CSS selects it by
-- | `font-weight`; every other axis is kept by its tag.
-- |
-- | A coordinate may be fractional (T04 round 4, F13): it is kept as the
-- | number decoded and written as its shortest decimal text, so a drawing
-- | asks for exactly the coordinate the font was measured at.
module Domain.FontInstance
  ( FontInstance
  , FontWeight
  , mkFontWeight
  , weightText
  , AxisTag
  , mkAxisTag
  , axisTagText
  , AxisValue
  , mkAxisValue
  , axisValueText
  , weightTag
  , defaultInstance
  ) where

import Prelude

import Data.Array as Array
import Data.Map (Map)
import Data.Map as Map
import Data.Maybe (Maybe(..), maybe)
import Data.Number.Format (toString)
import Data.String.CodeUnits (toCharArray)

-- | The weight, if the instance names one, and every other axis's value.
-- | No other axis can be `wght`, so the weight is named once.
type FontInstance =
  { weight ∷ Maybe FontWeight, axes ∷ Map AxisTag AxisValue }

-- | A weight from 1 to 1000, whole or not, the range of both the OpenType
-- | `wght` axis (OpenType 1.9, "Design-variation axis tag registry",
-- | `wght`) and the CSS `font-weight` number (CSS Fonts Level 4, section
-- | 2.2). Built by `mkFontWeight`.
newtype FontWeight = FontWeight Number

derive instance Eq FontWeight

instance Show FontWeight where
  show weight = "(FontWeight " <> weightText weight <> ")"

-- | A variation axis tag other than `wght`: four characters, an ASCII
-- | letter then ASCII letters, digits or spaces, a space only padding the
-- | end, as the OpenType `fvar` table allows an axis tag (OpenType 1.9,
-- | "fvar", "Variation axis tags"; T04 round 4, F15). None needs escaping
-- | in a CSS string. Built by `mkAxisTag`.
newtype AxisTag = AxisTag String

derive instance Eq AxisTag
derive instance Ord AxisTag

instance Show AxisTag where
  show (AxisTag tag) = "(AxisTag " <> show tag <> ")"

-- | A coordinate on a variation axis: at least -32768 and below 32768, the
-- | range of the 16.16 fixed-point number the `fvar` table stores it as
-- | (OpenType 1.9, "fvar", "VariationAxisRecord"). Built by `mkAxisValue`.
newtype AxisValue = AxisValue Number

derive instance Eq AxisValue

instance Show AxisValue where
  show value = "(AxisValue " <> axisValueText value <> ")"

lightestWeight ∷ Number
lightestWeight = 1.0

heaviestWeight ∷ Number
heaviestWeight = 1000.0

-- | The magnitude no 16.16 fixed-point number reaches, 2 to the 15th; its
-- | negation is the least such number.
fixedLimit ∷ Number
fixedLimit = 32768.0

tagLength ∷ Int
tagLength = 4

-- | The tag of the weight axis.
weightTag ∷ String
weightTag = "wght"

-- | The instance that names no axis: the font as it is.
defaultInstance ∷ FontInstance
defaultInstance = { weight: Nothing, axes: Map.empty }

-- | The weight, or `Nothing` outside 1 to 1000.
mkFontWeight ∷ Number → Maybe FontWeight
mkFontWeight weight =
  if isWeight weight then Just (FontWeight weight) else Nothing

-- | The weight as its shortest decimal text: `400`, `425.5`.
weightText ∷ FontWeight → String
weightText (FontWeight weight) = toString weight

-- | The tag, or `Nothing` for `wght` or anything but an ASCII letter
-- | followed by three ASCII letters, digits or trailing spaces.
mkAxisTag ∷ String → Maybe AxisTag
mkAxisTag tag
  | tag == weightTag = Nothing
  | isTag tag = Just (AxisTag tag)
  | otherwise = Nothing

axisTagText ∷ AxisTag → String
axisTagText (AxisTag tag) = tag

-- | The coordinate, or `Nothing` outside the fixed-point range.
mkAxisValue ∷ Number → Maybe AxisValue
mkAxisValue value =
  if isFixed value then Just (AxisValue value) else Nothing

-- | The coordinate as its shortest decimal text: `12`, `10.5`, `-8`.
axisValueText ∷ AxisValue → String
axisValueText (AxisValue value) = toString value

isWeight ∷ Number → Boolean
isWeight weight = weight >= lightestWeight && weight <= heaviestWeight

isFixed ∷ Number → Boolean
isFixed value = value >= -fixedLimit && value < fixedLimit

-- | Four characters: an ASCII letter, then ASCII letters, digits or
-- | spaces, where a space may only pad the end.
isTag ∷ String → Boolean
isTag tag = Array.length characters == tagLength
  && maybe false isTagOf (Array.uncons characters)
  where
  characters = toCharArray tag

isTagOf ∷ { head ∷ Char, tail ∷ Array Char } → Boolean
isTagOf { head, tail } = isLetter head
  && Array.all isLetterOrDigit (Array.dropWhile isSpace (Array.reverse tail))

isLetterOrDigit ∷ Char → Boolean
isLetterOrDigit character = isLetter character || between '0' '9' character

isLetter ∷ Char → Boolean
isLetter character = between 'a' 'z' character || between 'A' 'Z' character

isSpace ∷ Char → Boolean
isSpace character = character == ' '
