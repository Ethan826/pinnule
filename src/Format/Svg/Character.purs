-- | The characters XML 1.0 allows ("Characters", production 2):
-- | `#x9 | #xA | #xD | [#x20-#xD7FF] | [#xE000-#xFFFD] |
-- | [#x10000-#x10FFFF]`. Escaping cannot repair any other, so a string
-- | holding one is refused.
module Format.Svg.Character (firstForbidden) where

import Prelude

import Data.Array as Array
import Data.Char (toCharCode)
import Data.Maybe (Maybe)
import Data.String.CodePoints (CodePoint, singleton, toCodePointArray)
import Data.String.CodeUnits (toCharArray)

tab ∷ Int
tab = 0x9

lineFeed ∷ Int
lineFeed = 0xA

carriageReturn ∷ Int
carriageReturn = 0xD

space ∷ Int
space = 0x20

lastBeforeSurrogates ∷ Int
lastBeforeSurrogates = 0xD7FF

privateUseStart ∷ Int
privateUseStart = 0xE000

lastBeforeNonCharacters ∷ Int
lastBeforeNonCharacters = 0xFFFD

-- | The first character of a string that XML forbids, if any.
firstForbidden ∷ String → Maybe String
firstForbidden text =
  singleton <$> Array.find forbidden (toCodePointArray text)

forbidden ∷ CodePoint → Boolean
forbidden codePoint = not (allowed codePoint)

-- | A code point that takes two UTF-16 units is a valid surrogate pair, in
-- | the range U+10000 to U+10FFFF, which XML allows. A lone surrogate takes
-- | one unit, and the ranges for one unit refuse it.
allowed ∷ CodePoint → Boolean
allowed codePoint = case toCharArray (singleton codePoint) of
  [ codeUnit ] → allowedUnit (toCharCode codeUnit)
  _ → true

allowedUnit ∷ Int → Boolean
allowedUnit code = code == tab || code == lineFeed
  || code == carriageReturn
  || between space lastBeforeSurrogates code
  || between privateUseStart lastBeforeNonCharacters code
