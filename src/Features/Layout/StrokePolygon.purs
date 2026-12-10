-- | The exact rectangle a butt-capped stroke covers, in tenths of a unit,
-- | for the directions layout draws: upright (dividers), level (legs; the
-- | baseline occupies no band), along (3, 4) (slants) and along (-4, 3)
-- | (the connector of an adverb of a whole phrase, owner ruling R1). Each
-- | corner lies half the width from an end, at right angles to the
-- | stroke; in tenths that is (±5 w, 0) for an upright stroke of width w,
-- | (0, ±5 w) for a level one, ±(-4 w, 3 w) for one along (3, 4), whose
-- | unit normal is (-4, 3) / 5, and ±(3 w, 4 w) for one along (-4, 3),
-- | whose unit normal is (3, 4) / 5. Tenths keep the half of an odd width
-- | exact (T03 F3).
-- |
-- | Where a slant along (3, 4) ends and the line turns level to the right
-- | (a phrase's junction, owner ruling R6), the mitered join adds the
-- | quadrilateral between the corner, the slant's outer end corner,
-- | (-4 w, 3 w) in tenths, the horizontal's lower-left corner, (0, 5 w),
-- | and the miter's tip, where the two outer edges meet: half a width
-- | below the corner and a quarter of a width left of it, (-2.5 w, 5 w).
-- | A quarter of an odd width is not a whole tenth, so the tip is taken
-- | half a tenth further left, which only enlarges the shape.
module Features.Layout.StrokePolygon
  ( uprightPolygon
  , levelPolygon
  , slantPolygon
  , acrossPolygon
  , risingPolygon
  , levelJoinPolygon
  , miterPolygon
  ) where

import Prelude

import Domain.Extent (TenthPoint)
import Domain.Geometry (Point, toBigInt)
import Domain.Primitive (Corner, Segment, Stroke, strokeWidth)
import Features.Layout.TextBox
  ( inTenths
  , slopeFall
  , slopeLength
  , slopeRun
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | Tenths in half a unit.
tenthsPerHalf ∷ Int
tenthsPerHalf = 5

-- | An upright segment's stroke.
uprightPolygon ∷ Segment → Array TenthPoint
uprightPolygon segment = rectangleAround segment
  { x: scaledWidth tenthsPerHalf segment, y: zero }

-- | A level segment's stroke: a leg (notation reference 2.7).
levelPolygon ∷ Segment → Array TenthPoint
levelPolygon segment = rectangleAround segment
  { x: zero, y: scaledWidth tenthsPerHalf segment }

-- | A segment along (3, 4)'s stroke.
slantPolygon ∷ Segment → Array TenthPoint
slantPolygon segment = rectangleAround segment
  { x: scaledWidth (negate slopeFall) segment
  , y: scaledWidth slopeRun segment
  }

-- | A segment along (3, -4)'s stroke: a fork's arm rising to the right
-- | (P2-T04 ruling 4), whose unit normal is (4, 3) / 5.
risingPolygon ∷ Segment → Array TenthPoint
risingPolygon segment = rectangleAround segment
  { x: scaledWidth slopeFall segment
  , y: scaledWidth slopeRun segment
  }

-- | The mitered join a corner adds to its two strokes, where each runs
-- | level, upright or along a multiple of (3, ±4): the corner, the outer
-- | corners of the two strokes' ends there, and between them the miter's
-- | tip, h (L2 a + L1 b) / (L1 L2 + a · b) from the corner for half width
-- | h and outer normals a and b of lengths L1 and L2 (SVG 1.1,
-- | `stroke-linejoin`), rounded away from the corner, which only enlarges
-- | the shape. A fork's corners turn by the angle between level and
-- | (3, ±4), whose miter reaches 1.12 half widths, inside the miter limit
-- | of 2, so no bevel arises; a corner in line adds nothing.
miterPolygon ∷ Corner → Array TenthPoint
miterPolygon corner = if turn == zero then [] else joinOf corner turn
  where
  turn = crossOf (runInto corner) (runOutOf corner)

-- | A segment along (-4, 3)'s stroke, at right angles to the slants.
acrossPolygon ∷ Segment → Array TenthPoint
acrossPolygon segment = rectangleAround segment
  { x: scaledWidth slopeRun segment
  , y: scaledWidth slopeFall segment
  }

-- | The mitered join at the corner where a slant along (3, 4) of the
-- | stroke given ends and a level stroke leaves it to the right.
levelJoinPolygon ∷ Point → Stroke → Array TenthPoint
levelJoinPolygon corner stroke =
  [ at, moved at slantSide, moved at tip, moved at levelSide ]
  where
  at = inTenths corner
  width = toBigInt (strokeWidth stroke)
  half = BigInt.fromInt tenthsPerHalf * width
  slantSide =
    { x: BigInt.fromInt (negate slopeFall) * width
    , y: BigInt.fromInt slopeRun * width
    }
  tip = { x: negate ((half + one) / BigInt.fromInt 2), y: half }
  levelSide = { x: zero, y: half }

-- | The segment's ends moved by `side` and by its opposite, in order
-- | around the rectangle.
rectangleAround ∷ Segment → TenthPoint → Array TenthPoint
rectangleAround segment side =
  [ moved from side
  , moved to side
  , moved to (opposite side)
  , moved from (opposite side)
  ]
  where
  from = inTenths segment.from
  to = inTenths segment.to

scaledWidth ∷ Int → Segment → BigInt
scaledWidth factor segment =
  BigInt.fromInt factor * toBigInt (strokeWidth segment.stroke)

moved ∷ TenthPoint → TenthPoint → TenthPoint
moved point side = { x: point.x + side.x, y: point.y + side.y }

-- | The join's quadrilateral at a corner turning the way given.
joinOf ∷ Corner → BigInt → Array TenthPoint
joinOf corner turn =
  map (moved at) [ { x: zero, y: zero }, first.side, tip, second.side ]
  where
  at = inTenths corner.corner
  half = BigInt.fromInt tenthsPerHalf * toBigInt (strokeWidth corner.stroke)
  first = outerEdge half turn (runInto corner)
  second = outerEdge half turn (runOutOf corner)
  tip = tipOf half first.normal second.normal first.length second.length

-- | A stroke's outer normal, its length, and the stroke's outer corner
-- | at the join.
outerEdge
  ∷ BigInt
  → BigInt
  → TenthPoint
  → { normal ∷ TenthPoint, length ∷ BigInt, side ∷ TenthPoint }
outerEdge half turn run = { normal, length, side: scaledBy half normal length }
  where
  normal = outerNormal turn run
  length = lengthOf run

-- | The run into the corner and out of it, in tenths.
runInto ∷ Corner → TenthPoint
runInto corner = difference (inTenths corner.corner) (inTenths corner.from)

runOutOf ∷ Corner → TenthPoint
runOutOf corner = difference (inTenths corner.to) (inTenths corner.corner)

crossOf ∷ TenthPoint → TenthPoint → BigInt
crossOf a b = a.x * b.y - a.y * b.x

difference ∷ TenthPoint → TenthPoint → TenthPoint
difference to from = { x: to.x - from.x, y: to.y - from.y }

-- | The normal on the outer side of a turn: (-y, x) for a negative cross
-- | product, (y, -x) otherwise.
outerNormal ∷ BigInt → TenthPoint → TenthPoint
outerNormal turn direction
  | turn < zero = { x: negate direction.y, y: direction.x }
  | otherwise = { x: direction.y, y: negate direction.x }

-- | The length of a level or upright vector, or of a multiple of (3, 4)
-- | or (4, 3) in any quadrant, the only directions a fork draws.
lengthOf ∷ TenthPoint → BigInt
lengthOf vector
  | vector.y == zero = absolute vector.x
  | vector.x == zero = absolute vector.y
  | otherwise = threeFourLength vector

-- | 5k for k (±3, ±4) or k (±4, ±3): the larger part times 5 / 4.
threeFourLength ∷ TenthPoint → BigInt
threeFourLength vector = BigInt.fromInt slopeLength * larger
  / BigInt.fromInt slopeFall
  where
  larger = max (absolute vector.x) (absolute vector.y)

absolute ∷ BigInt → BigInt
absolute value = if value < zero then negate value else value

-- | h n / L, exact for the directions a fork draws.
scaledBy ∷ BigInt → TenthPoint → BigInt → TenthPoint
scaledBy half normal length =
  { x: half * normal.x / length, y: half * normal.y / length }

-- | h (L2 a + L1 b) / (L1 L2 + a · b), each part rounded away from zero.
tipOf
  ∷ BigInt → TenthPoint → TenthPoint → BigInt → BigInt → TenthPoint
tipOf half a b firstLength secondLength =
  { x: awayFromZero (half * (secondLength * a.x + firstLength * b.x))
      denominator
  , y: awayFromZero (half * (secondLength * a.y + firstLength * b.y))
      denominator
  }
  where
  denominator = firstLength * secondLength + a.x * b.x + a.y * b.y

-- | A quotient rounded away from zero, for a positive divisor.
awayFromZero ∷ BigInt → BigInt → BigInt
awayFromZero numerator divisor =
  if numerator < zero then negate below else roundedUp numerator divisor
  where
  below = roundedUp (negate numerator) divisor

roundedUp ∷ BigInt → BigInt → BigInt
roundedUp numerator divisor = negate (negate numerator / divisor)

opposite ∷ TenthPoint → TenthPoint
opposite side = { x: negate side.x, y: negate side.y }
