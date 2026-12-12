-- | How far one convex polygon must move right, along the x axis, for its
-- | interior to clear another's, exactly, height by height: the greatest,
-- | over the heights both share, of the first's greatest x there less the
-- | second's least. A convex polygon's greatest x is concave in the
-- | height and its least x convex, so the difference is concave and
-- | peaks at a vertex of one or the other (the contour comparison of
-- | Reingold and Tilford's tidy drawing, "Tidier Drawings of Trees",
-- | 1981, and Kennedy's "Drawing Trees", 1996, taken at every vertex
-- | height instead of a band's). Each height's x comes from `Domain.Clip`.
module Domain.Separation (leastShift) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe(..))
import Domain.Clip (Fraction, Vertex, roundedUp, xsWithin)
import JS.BigInt (BigInt)

-- | The least whole number of `scale`s the second polygon must move right
-- | for no interior point of it to lie in the first's, given in the same
-- | whole scale as their vertices; nothing if they share no height of
-- | positive extent, where no move makes them meet. A negative result is
-- | a move left the second may make.
leastShift ∷ BigInt → Array Vertex → Array Vertex → Maybe BigInt
leastShift scale fixed moving = do
  low ← max <$> highestOf fixed <*> highestOf moving
  high ← min <$> lowestOf fixed <*> lowestOf moving
  shared low high
  where
  shared low high
    | low < high = greatestBetween low high
    | otherwise = Nothing
  greatestBetween low high = maximum
    ( Array.concatMap (shiftAt scale fixed moving)
        (heightsWithin low high (fixed <> moving))
    )

-- | The rounded-up distance, at the height given, from each x of the
-- | moving polygon there to each x of the fixed one there; their greatest
-- | is the fixed one's greatest less the moving one's least.
shiftAt ∷ BigInt → Array Vertex → Array Vertex → BigInt → Array BigInt
shiftAt scale fixed moving height = do
  right ← xsWithin height height fixed
  left ← xsWithin height height moving
  pure (roundedUp scale (difference right left))

-- | Every vertex's height from `low` to `high`, and both ends.
heightsWithin ∷ BigInt → BigInt → Array Vertex → Array BigInt
heightsWithin low high polygon = [ low, high ]
  <> Array.filter within (map _.y polygon)
  where
  within height = low <= height && height <= high

-- | One fraction less another, the denominator positive.
difference ∷ Fraction → Fraction → Fraction
difference first second =
  { numerator: first.numerator * second.denominator
      - second.numerator * first.denominator
  , denominator: first.denominator * second.denominator
  }

-- | The least y of the polygon, its top (y grows downward).
highestOf ∷ Array Vertex → Maybe BigInt
highestOf polygon = minimum (map _.y polygon)

-- | The greatest y of the polygon, its bottom.
lowestOf ∷ Array Vertex → Maybe BigInt
lowestOf polygon = maximum (map _.y polygon)
