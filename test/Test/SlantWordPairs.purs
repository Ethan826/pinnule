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
import Test.DrawingShapes (Shape, meetFault, pairs, placedText)
import Test.Metrics (advanceIn)
import Test.OwnLine (Crossers, zoneCrossers)

type Word =
  { level ∷ Boolean
  , full ∷ Shape
  , short ∷ Shape
  , crossers ∷ Maybe Crossers
  }

-- | Each pair of labels that overlap, each label with the metrics it is
-- | compared by.
wordOverlaps
  ∷ BigInt
  → Array Segment
  → Array { label ∷ Label, metrics ∷ TextMetrics }
  → Array String
wordOverlaps textGap segments labels =
  Array.concatMap fault (pairs (map wordOf labels))
  where
  wordOf { label, metrics } =
    { level: label.direction == rightward
    , full: placedText metrics label
    , short: placedText (metrics { ascent = metrics.tallLetter }) label
    , crossers: crossersFor label <$> advanceIn metrics label.text
    }
  crossersFor label advance = zoneCrossers { label, advance, textGap } segments
  fault pair = meetFault " overlaps "
    (comparedWith pair.second pair.first)
    (comparedWith pair.first pair.second)

comparedWith ∷ Word → Word → Shape
comparedWith upper lower
  | upper.level && not lower.level && hangsFrom upper lower =
      lower.short
  | otherwise = lower.full

hangsFrom ∷ Word → Word → Boolean
hangsFrom upper lower = maybe false matches pair
  where
  pair = do
    above ← upper.crossers
    below ← lower.crossers
    carrier ← below.carrier
    pure { above, carrier }
  matches { above, carrier } =
    Array.elem carrier
      (above.hanging <> above.continuing)
