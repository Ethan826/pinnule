-- | A configured font's metrics table (T04 ruling 2), and the measuring
-- | capability it gives at a font size. A string's advance is
-- | ceil(Σ advance(codePoint) × size / unitsPerEm): the advances are summed
-- | exactly and rounded once. The ascent and descent are the table's
-- | ascender and descender scaled the same way, each rounded up. There is
-- | no kerning. A code point the table lacks makes the string
-- | unmeasurable; nothing stands in for it. The table keeps the instance
-- | of the font it was measured at, for a drawing to ask for.
module Domain.Font
  ( FontTable
  , FontFields
  , fontTable
  , familyOf
  , fontInstanceOf
  , codePointsOf
  , fontMetrics
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Char (toCharCode)
import Data.Either (Either, note)
import Data.Foldable (sum, traverse_)
import Data.Map (Map)
import Data.Map as Map
import Data.String (Pattern(..), split)
import Data.String.CodePoints (CodePoint, singleton, toCodePointArray)
import Data.String.CodeUnits (toCharArray)
import Data.Traversable (traverse)
import Data.Tuple (Tuple)
import Domain.FontInstance (FontInstance)
import Domain.TextMetrics
  ( Length
  , Positive
  , TextMetrics
  , Unmeasurable
  , positiveLength
  , scaledLength
  , sumLengths
  )

-- | A font's metrics. Every field is valid by its type, so `fontTable`
-- | checks nothing.
newtype FontTable = FontTable Table

-- | The CSS family name, the units per em, the ascender (one or more, as
-- | `scripts/fonts.mjs` requires) and the descender (zero or more), each
-- | a distance from the baseline, and each code point's advance, one or
-- | more of them, all in font units.
type FontFields =
  { family ∷ String
  , unitsPerEm ∷ Positive
  , ascender ∷ Positive
  , descender ∷ Length
  , advances ∷ NonEmptyArray (Tuple Int Length)
  , fontInstance ∷ FontInstance
  }

-- | The fields as measuring reads them: the advances by code point.
type Table =
  { family ∷ String
  , unitsPerEm ∷ Positive
  , ascender ∷ Positive
  , descender ∷ Length
  , advances ∷ Map Int Length
  , fontInstance ∷ FontInstance
  }

-- | The first high surrogate, the first low surrogate, and the first code
-- | point past the Basic Multilingual Plane (Unicode 15.0, section 3.9,
-- | D91, and table 3-5).
highSurrogateStart ∷ Int
highSurrogateStart = 0xD800

lowSurrogateStart ∷ Int
lowSurrogateStart = 0xDC00

supplementaryStart ∷ Int
supplementaryStart = 0x10000

-- | 2^10: each surrogate carries ten bits of the code point.
surrogateSpan ∷ Int
surrogateSpan = 0x400

-- | The table. A JSON object, where the advances come from, holds each
-- | code point once; were one given twice, the later advance would stand.
fontTable ∷ FontFields → FontTable
fontTable fields = FontTable
  { family: fields.family
  , unitsPerEm: fields.unitsPerEm
  , ascender: fields.ascender
  , descender: fields.descender
  , advances: Map.fromFoldable fields.advances
  , fontInstance: fields.fontInstance
  }

familyOf ∷ FontTable → String
familyOf (FontTable table) = table.family

-- | The instance the advances were measured at.
fontInstanceOf ∷ FontTable → FontInstance
fontInstanceOf (FontTable table) = table.fontInstance

-- | The string's code points, each surrogate pair joined into one. A lone
-- | surrogate stands for itself, and no font maps it.
codePointsOf ∷ String → Array Int
codePointsOf text = codePointValue <$> toCodePointArray text

-- | The capability at a font size, in units.
fontMetrics ∷ FontTable → Length → TextMetrics
fontMetrics (FontTable table) size =
  { advance: advanceOf table size
  , ascent: scaledLength (positiveLength table.ascender) size
      table.unitsPerEm
  , descent: scaledLength table.descender size table.unitsPerEm
  }

-- | The advance of the whole text, or the first code point missing from
-- | the table, named with the space-separated word that holds it. Only a
-- | missing space is named with the whole text.
advanceOf ∷ Table → Length → String → Either Unmeasurable Length
advanceOf table size text = do
  traverse_ (advancesOf table) (split (Pattern " ") text)
  advances ← advancesOf table text
  pure (scaledLength (sumLengths advances) size table.unitsPerEm)

-- | Each code point's advance in font units, or the first one missing,
-- | named with the given word.
advancesOf ∷ Table → String → Either Unmeasurable (Array Length)
advancesOf table word = traverse advanceFor (toCodePointArray word)
  where
  advanceFor codePoint = note (missing codePoint)
    (Map.lookup (codePointValue codePoint) table.advances)
  missing codePoint =
    { character: singleton codePoint
    , codePoint: codePointValue codePoint
    , word
    }

-- | A code point's number from its UTF-16 code units: a surrogate pair is
-- | joined, and a single unit, the sum of the one, is its own number.
codePointValue ∷ CodePoint → Int
codePointValue codePoint = case codeUnits of
  [ high, low ] → fromSurrogates high low
  _ → sum codeUnits
  where
  codeUnits = toCharCode <$> toCharArray (singleton codePoint)

fromSurrogates ∷ Int → Int → Int
fromSurrogates high low = supplementaryStart
  + (high - highSurrogateStart) * surrogateSpan
  + (low - lowSurrogateStart)
