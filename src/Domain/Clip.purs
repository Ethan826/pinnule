-- | Where a convex polygon lies between two heights, exactly: the x of
-- | each vertex between them and of each point where an edge crosses
-- | either height, as fractions with a positive denominator. The polygon
-- | is convex, so the least and greatest of these are its least and
-- | greatest x there (the clipping `Domain.Extent` does for each band,
-- | and `Domain.Reserve` for the part of a shape past a ray's start).
module Domain.Clip
  ( Fraction
  , Vertex
  , xsWithin
  , roundedDown
  , roundedUp
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import JS.BigInt (BigInt)

-- | A value as a fraction, the denominator positive.
type Fraction = { numerator ∷ BigInt, denominator ∷ BigInt }

-- | A point of the polygon, in whatever whole scale the caller keeps.
type Vertex = { x ∷ BigInt, y ∷ BigInt }

type Edge = { from ∷ Vertex, to ∷ Vertex }

-- | The x of every vertex from `top` to `bottom`, both included, and of
-- | every point where an edge crosses either.
xsWithin ∷ BigInt → BigInt → Array Vertex → Array Fraction
xsWithin top bottom polygon = verticesWithin top bottom polygon
  <> edgeCrossings top bottom polygon

-- | The fraction over `scale`, rounded down to a whole number (`div` on
-- | `BigInt` rounds down for a positive divisor).
roundedDown ∷ BigInt → Fraction → BigInt
roundedDown scale value = value.numerator / (value.denominator * scale)

-- | The fraction over `scale`, rounded up to a whole number.
roundedUp ∷ BigInt → Fraction → BigInt
roundedUp scale value = negate
  (negate value.numerator / (value.denominator * scale))

verticesWithin ∷ BigInt → BigInt → Array Vertex → Array Fraction
verticesWithin top bottom polygon = map whole
  (Array.filter within polygon)
  where
  within vertex = top <= vertex.y && vertex.y <= bottom
  whole vertex = { numerator: vertex.x, denominator: one }

edgeCrossings ∷ BigInt → BigInt → Array Vertex → Array Fraction
edgeCrossings top bottom polygon = do
  edge ← edgesOf polygon
  level ← [ top, bottom ]
  Array.fromFoldable (crossingAt level edge)

-- | Each edge, the last joining the last vertex to the first.
edgesOf ∷ Array Vertex → Array Edge
edgesOf polygon = Array.zipWith edgeOf polygon
  (Array.drop 1 polygon <> Array.take 1 polygon)
  where
  edgeOf from to = { from, to }

-- | Where a slanted or upright edge crosses the line y = level, if it
-- | does: x = from.x + (level - from.y) (to.x - from.x) / (to.y - from.y).
crossingAt ∷ BigInt → Edge → Maybe Fraction
crossingAt level edge
  | edge.from.y == edge.to.y = Nothing
  | spans level edge = Just (crossingOf level edge)
  | otherwise = Nothing

spans ∷ BigInt → Edge → Boolean
spans level { from, to } = min from.y to.y <= level
  && level <= max from.y to.y

crossingOf ∷ BigInt → Edge → Fraction
crossingOf level { from, to } = positiveFraction numerator (to.y - from.y)
  where
  numerator = from.x * (to.y - from.y) + (level - from.y) * (to.x - from.x)

positiveFraction ∷ BigInt → BigInt → Fraction
positiveFraction numerator denominator
  | denominator < zero = negatedFraction numerator denominator
  | otherwise = { numerator, denominator }

-- | The same value with both parts negated.
negatedFraction ∷ BigInt → BigInt → Fraction
negatedFraction numerator denominator =
  { numerator: negate numerator, denominator: negate denominator }
