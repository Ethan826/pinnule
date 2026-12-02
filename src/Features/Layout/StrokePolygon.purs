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
-- | (a phrase's junction, owner ruling R6), the mitred join adds the
-- | quadrilateral between the corner, the slant's outer end corner,
-- | (-4 w, 3 w) in tenths, the horizontal's lower-left corner, (0, 5 w),
-- | and the mitre's tip, where the two outer edges meet: half a width
-- | below the corner and a quarter of a width left of it, (-2.5 w, 5 w).
-- | A quarter of an odd width is not a whole tenth, so the tip is taken
-- | half a tenth further left, which only enlarges the shape.
module Features.Layout.StrokePolygon
  ( uprightPolygon
  , levelPolygon
  , slantPolygon
  , acrossPolygon
  , levelJoinPolygon
  ) where

import Prelude

import Domain.Extent (TenthPoint)
import Domain.Geometry (Point, toBigInt)
import Domain.Primitive (Segment, Stroke, strokeWidth)
import Features.Layout.TextBox (inTenths, slopeFall, slopeRun)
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

-- | A segment along (-4, 3)'s stroke, at right angles to the slants.
acrossPolygon ∷ Segment → Array TenthPoint
acrossPolygon segment = rectangleAround segment
  { x: scaledWidth slopeRun segment
  , y: scaledWidth slopeFall segment
  }

-- | The mitred join at the corner where a slant along (3, 4) of the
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

opposite ∷ TenthPoint → TenthPoint
opposite side = { x: negate side.x, y: negate side.y }
