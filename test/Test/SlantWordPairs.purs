-- | Text pairs use full boxes except a slanted label carried by a slant
-- | hanging from a level label's line (G2b ruling 10). For that pair the
-- | lower label uses a tall-letter box. Carrier relationships are read
-- | from the drawing, independently of layout.
module Test.SlantWordPairs (wordOverlaps) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe, maybe)
import Domain.Primitive (Label, Segment, rightward)
import Domain.TextMetrics (TextMetrics)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.ForkReading (xOf, yOf)
import Test.DrawingShapes (Shape, meetFault, pairs, placedText)
import Test.Metrics (advanceIn)
import Test.OwnLine (Crossers, zoneCrossers)

type Word =
  { level ∷ Boolean
  , full ∷ Shape
  , short ∷ Shape
  , crossers ∷ Maybe Crossers
  }

wordOverlaps ∷ TextMetrics → BigInt → Array Segment → Array Label → Array String
wordOverlaps metrics textGap segments labels =
  Array.concatMap fault (pairs (map wordOf labels))
  where
  wordOf label =
    { level: label.direction == rightward
    , full: placedText metrics label
    , short: placedText (metrics { ascent = metrics.tallLetter }) label
    , crossers: crossersFor label <$> advanceIn metrics label.text
    }
  crossersFor label advance = zoneCrossers { label, advance, textGap } segments
  fault pair = meetFault " overlaps "
    (comparedWith segments pair.second pair.first)
    (comparedWith segments pair.first pair.second)

comparedWith ∷ Array Segment → Word → Word → Shape
comparedWith segments upper lower
  | upper.level && not lower.level && hangsFrom segments upper lower =
      lower.short
  | otherwise = lower.full

hangsFrom ∷ Array Segment → Word → Word → Boolean
hangsFrom segments upper lower = maybe false matches pair
  where
  pair = do
    above ← upper.crossers
    below ← lower.crossers
    carrier ← below.carrier
    pure { above, carrier }
  matches { above, carrier } =
    Array.elem carrier
      (above.hanging <> above.continuing)
      || maybe false (joinedAt carrier) above.carrier
  joinedAt lowerIndex upperIndex = maybe false beside points
    where
    points = ado
      lowerSlant ← Array.index segments lowerIndex
      upperLine ← Array.index segments upperIndex
      in { lowerSlant, upperLine }
    beside { lowerSlant, upperLine } = Array.any (bridge lowerSlant upperLine)
      segments

-- | A whole-phrase adverb may hang from an across-slant connector at the
-- | opening corner of its object's line (G2b ruling 11).
bridge ∷ Segment → Segment → Segment → Boolean
bridge lowerSlant upperLine connector =
  connector.from == upperLine.from && connector.to == lowerSlant.from
    && left > zero
    && BigInt.fromInt 33 * left == BigInt.fromInt 56 * down
  where
  left = xOf connector.from - xOf connector.to
  down = yOf connector.to - yOf connector.from
