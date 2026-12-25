-- | The fixed metric of T03 ruling 3: each code point advances 0.6 of the
-- | font size, and a string's advance is the ceiling of
-- | codePoints × 6 × fontSize / 10; the ascent is 0.8 of the font size and
-- | the descent 0.2, each rounded up. At 1600 units a code point advances
-- | 960, the ascent is 1280 and the descent 320. The products are taken in
-- | exact units, so no length of string overflows. It measures every
-- | string.
module Test.Metrics
  ( fixedMetrics
  , fixedMetricsAt
  , referenceMetrics
  , oneLongWord
  , advanceIn
  , noDescenders
  , descendingMetrics
  , Ink
  , inkMetrics
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), hush)
import Data.Foldable (lookup, maximum)
import Data.Maybe (Maybe, fromMaybe)
import Data.String as String
import Data.Tuple (Tuple)
import Domain.Geometry (Units, divideRoundingUp, fromInt, times, toBigInt)
import Domain.TextMetrics
  ( DescenderBox
  , Length
  , TextMetrics
  , Unmeasurable
  , lengthUnits
  , mkLength
  , noLength
  )
import JS.BigInt (BigInt)

-- | The fixed metric at a font size of zero or more. Each measure is a
-- | count of code points times the font size times a positive factor,
-- | rounded up, so it is never negative; a negative font size, which no
-- | spec uses, would measure zero.
fixedMetrics ∷ Int → TextMetrics
fixedMetrics = fixedMetricsAt <<< fromInt

-- | The same metric at a size supplied in layout units.
fixedMetricsAt ∷ Units → TextMetrics
fixedMetricsAt size =
  { advance
  , ascent: tenthsRoundedUp (times 8 size)
  , tallLetter: tenthsRoundedUp (times 7 size)
  , descent: tenthsRoundedUp (times 2 size)
  , descenders: noDescenders
  }
  where
  advance text = Right
    (tenthsRoundedUp (times (String.length text) (times 6 size)))

-- | The fixed metric at ruling 7's font size, 1600 units.
referenceMetrics ∷ TextMetrics
referenceMetrics = fixedMetrics 1600

-- | A metric with the ascent given, a descent of 0, the advance given for
-- | the word given and 10 for any other text.
oneLongWord ∷ Int → String → Int → TextMetrics
oneLongWord ascent long advance =
  { advance: advanceOf
  , ascent: whole ascent
  , tallLetter: referenceMetrics.tallLetter
  , descent: whole 0
  , descenders: noDescenders
  }
  where
  advanceOf text = Right (whole (if text == long then advance else 10))
  whole count = fromMaybe noLength (mkLength (fromInt count))

-- | No descender boxes, whatever the text: the fixed metric's glyphs have
-- | no ink below the baseline.
noDescenders ∷ String → Either Unmeasurable (Array DescenderBox)
noDescenders _ = Right []

-- | The fixed metric at 1600 (each code point advancing 960), where each
-- | character named has ink below the baseline: from `left` to `right`
-- | units from its own origin, and `depth` units down. Its box in a
-- | string lies 960 units further on for each code point before it.
descendingMetrics ∷ Array (Tuple String Ink) → TextMetrics
descendingMetrics inks = referenceMetrics { descenders = boxesIn }
  where
  boxesIn text = Right
    (Array.catMaybes (Array.mapWithIndex boxAt (characters text)))
  characters text = map String.singleton (String.toCodePointArray text)
  boxAt index character = placed index character <$> lookup character inks
  placed index character ink =
    { left: fromInt (referenceAdvance * index + ink.left)
    , right: fromInt (referenceAdvance * index + ink.right)
    , depth: fromInt ink.depth
    , character
    }

-- | A glyph's ink below the baseline, in units from its origin.
type Ink = { left ∷ Int, right ∷ Int, depth ∷ Int }

-- | A code point's advance at 1600: 6 × 1600 / 10.
referenceAdvance ∷ Int
referenceAdvance = 960

-- | A text's advance in units, if the metrics can measure it.
advanceIn ∷ TextMetrics → String → Maybe BigInt
advanceIn metrics text =
  toBigInt <<< lengthUnits <$> hush (metrics.advance text)

-- | A closing-fork label's ink box rises one tall letter and falls
-- | to the deepest glyph, independently of layout's label measurement.
inkMetrics ∷ TextMetrics → String → TextMetrics
inkMetrics metrics text = metrics
  { ascent = metrics.tallLetter, descent = inkDepth }
  where
  deepest = hush (metrics.descenders text) >>= maximum <<< map _.depth
  inkDepth = fromMaybe noLength (deepest >>= mkLength)

tenthsRoundedUp ∷ Units → Length
tenthsRoundedUp length = fromMaybe noLength
  (mkLength (divideRoundingUp length 10))
