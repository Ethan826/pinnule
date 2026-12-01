-- | Text measurement as a capability: layout asks for it as a record
-- | argument and never measures text itself, so the core needs no font
-- | file and no browser (vision, "Drawing primitives and rendering"). The
-- | caller builds it for the one font and size the style names.
-- |
-- | Every measure is a `Length`, which cannot be negative: a capability
-- | that would measure a negative advance, ascent or descent cannot be
-- | built, so layout never draws a slant backwards (T03 round 4, F5). A
-- | string holding a character the font lacks has no advance: measuring
-- | it is a failure that names the character, never a guess (T04
-- | ruling 2).
module Domain.TextMetrics
  ( TextMetrics
  , Unmeasurable
  , MeasureErrors
  , Length
  , mkLength
  , lengthUnits
  , noLength
  , Positive
  , mkPositive
  , positiveCount
  , positiveLength
  , sumLengths
  , scaledLength
  ) where

import Prelude

import Data.Either (Either)
import Data.Foldable (foldMap)
import Data.Maybe (Maybe(..))
import Domain.Geometry
  ( Units
  , divideRoundingUp
  , fromBigInt
  , fromInt
  , toBigInt
  )

-- | How far a string advances along its baseline, and how far the font
-- | rises above and falls below the baseline.
type TextMetrics =
  { advance ∷ String → Either Unmeasurable Length
  , ascent ∷ Length
  , descent ∷ Length
  }

-- | A character the font cannot measure, its code point, and the word
-- | that holds it.
type Unmeasurable = { character ∷ String, codePoint ∷ Int, word ∷ String }

type MeasureErrors r = (unmeasurable ∷ Unmeasurable | r)

-- | A length of zero or more units. Built by `mkLength`.
newtype Length = Length Units

-- | A whole number of one or more, such as a font's units per em. Built
-- | by `mkPositive`.
newtype Positive = Positive Int

-- | The length of zero units, the advance of the empty string.
noLength ∷ Length
noLength = Length (fromInt 0)

-- | The length, or `Nothing` for a negative one.
mkLength ∷ Units → Maybe Length
mkLength units
  | units < fromInt 0 = Nothing
  | otherwise = Just (Length units)

lengthUnits ∷ Length → Units
lengthUnits (Length units) = units

-- | The count, or `Nothing` for one below one.
mkPositive ∷ Int → Maybe Positive
mkPositive count
  | count < 1 = Nothing
  | otherwise = Just (Positive count)

positiveCount ∷ Positive → Int
positiveCount (Positive count) = count

-- | The count as a length in units: one or more, so zero or more.
positiveLength ∷ Positive → Length
positiveLength (Positive count) = Length (fromInt count)

-- | The exact sum, a length since no term is negative.
sumLengths ∷ Array Length → Length
sumLengths lengths = Length (foldMap lengthUnits lengths)

-- | ceil(length × factor / divisor), computed exactly and rounded once:
-- | a length, since both factors are lengths and the divisor is positive.
scaledLength ∷ Length → Length → Positive → Length
scaledLength (Length length) (Length factor) (Positive divisor) =
  Length (divideRoundingUp product divisor)
  where
  product = fromBigInt (toBigInt length * toBigInt factor)
