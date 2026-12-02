-- | The fixed metric of T03 ruling 3: each code point advances 0.6 of the
-- | font size, and a string's advance is the ceiling of
-- | codePoints × 6 × fontSize / 10; the ascent is 0.8 of the font size and
-- | the descent 0.2, each rounded up. At 1600 units a code point advances
-- | 960, the ascent is 1280 and the descent 320. The products are taken in
-- | exact units, so no length of string overflows. It measures every
-- | string.
module Test.Metrics
  ( fixedMetrics
  , referenceMetrics
  , oneLongWord
  , advanceIn
  ) where

import Prelude

import Data.Either (Either(..), hush)
import Data.Maybe (Maybe, fromMaybe)
import Data.String as String
import Domain.Geometry (Units, divideRoundingUp, fromInt, times, toBigInt)
import Domain.TextMetrics (Length, TextMetrics, lengthUnits, mkLength, noLength)
import JS.BigInt (BigInt)

-- | The fixed metric at a font size of zero or more. Each measure is a
-- | count of code points times the font size times a positive factor,
-- | rounded up, so it is never negative; a negative font size, which no
-- | spec uses, would measure zero.
fixedMetrics ∷ Int → TextMetrics
fixedMetrics fontSize =
  { advance
  , ascent: tenthsRoundedUp (times 8 size)
  , descent: tenthsRoundedUp (times 2 size)
  }
  where
  size = fromInt fontSize
  advance text = Right
    (tenthsRoundedUp (times (String.length text) (times 6 size)))

-- | The fixed metric at ruling 7's font size, 1600 units.
referenceMetrics ∷ TextMetrics
referenceMetrics = fixedMetrics 1600

-- | A metric with the ascent given, a descent of 0, the advance given for
-- | the word given and 10 for any other text.
oneLongWord ∷ Int → String → Int → TextMetrics
oneLongWord ascent long advance =
  { advance: advanceOf, ascent: whole ascent, descent: whole 0 }
  where
  advanceOf text = Right (whole (if text == long then advance else 10))
  whole count = fromMaybe noLength (mkLength (fromInt count))

-- | A text's advance in units, if the metrics can measure it.
advanceIn ∷ TextMetrics → String → Maybe BigInt
advanceIn metrics text =
  toBigInt <<< lengthUnits <$> hush (metrics.advance text)

tenthsRoundedUp ∷ Units → Length
tenthsRoundedUp length = fromMaybe noLength
  (mkLength (divideRoundingUp length 10))
