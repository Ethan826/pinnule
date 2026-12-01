-- | Text measurement as a capability: layout asks for it as a record
-- | argument and never measures text itself, so the core needs no font
-- | file and no browser (vision, "Drawing primitives and rendering"). The
-- | caller builds it for the one font and size the style names.
-- |
-- | Every measure is a `Length`, which cannot be negative: a capability
-- | that would measure a negative advance, ascent or descent cannot be
-- | built, so layout never draws a slant backwards (T03 round 4, F5).
module Domain.TextMetrics
  ( TextMetrics
  , Length
  , mkLength
  , lengthUnits
  , noLength
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import Domain.Geometry (Units, fromInt)

-- | How far a string advances along its baseline, and how far the font
-- | rises above and falls below the baseline.
type TextMetrics =
  { advance ∷ String → Length, ascent ∷ Length, descent ∷ Length }

-- | A length of zero or more units. Built by `mkLength`.
newtype Length = Length Units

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
