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

wordOverlaps
  ∷ (Label → TextMetrics) → BigInt → Array Segment → Array Label → Array String
wordOverlaps metricsAt textGap segments labels =
  Array.concatMap fault (pairs (map wordOf labels))
  where
  wordOf label =
    { level: label.direction == rightward
    , full: placedText (metricsAt label) label
    , short: placedText (shortMetrics label) label
    , crossers: crossersFor label <$> advanceIn (metricsAt label) label.text
    }
  shortMetrics label = (metricsAt label)
    { ascent = (metricsAt label).tallLetter }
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
