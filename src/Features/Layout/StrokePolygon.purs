-- | The exact rectangle a butt-capped stroke covers, in tenths of a unit,
-- | for the directions layout draws: upright (dividers), level (legs; the
-- | baseline occupies no band) and along (3, 4) (slants). Each corner
-- | lies half the width from an end, at right angles to the stroke; in
-- | tenths that is (±5 w, 0) for an upright stroke of width w, (0, ±5 w)
-- | for a level one, and ±(-4 w, 3 w) for one along (3, 4), whose unit
-- | normal is (-4, 3) / 5. Tenths keep the half of an odd width exact
-- | (T03 F3).
module Features.Layout.StrokePolygon
  ( uprightPolygon
  , levelPolygon
  , slantPolygon
  ) where

import Prelude

import Domain.Extent (TenthPoint)
import Domain.Geometry (toBigInt)
import Domain.Primitive (Segment, strokeWidth)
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
