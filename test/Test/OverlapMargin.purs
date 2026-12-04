-- | Whether two convex polygons keep a margin apart, for the descender
-- | checks (P2-T04d rulings 3 and 6): their projections onto the level,
-- | upright, along-(3, 4) or across-(3, 4) axis lie at least the margin
-- | apart, in either order, and a gap equal to the margin is apart. The
-- | polygons are in tenths of a unit and the margin in units; the axes
-- | have lengths 1, 1, 5 and 5, so a gap of projections along one is
-- | compared with ten times the margin times its length. All arithmetic
-- | is on `BigInt`. This module is an oracle written apart from layout's
-- | margin test (`Features.Layout.Clearance`, `Features.Layout.Descenders`).
module Test.OverlapMargin (apartBy) where

import Prelude

import Data.Foldable (any, maximum, minimum)
import Data.Maybe (fromMaybe)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Overlap (Polygon, Vertex)

-- | An axis and its length.
type Axis = { axis ∷ Vertex, length ∷ BigInt }

-- | Level, upright, along (3, 4) and across it, along (-4, 3).
marginAxes ∷ Array Axis
marginAxes =
  [ { axis: { x: one, y: zero }, length: one }
  , { axis: { x: zero, y: one }, length: one }
  , { axis: { x: three, y: four }, length: five }
  , { axis: { x: negate four, y: three }, length: five }
  ]
  where
  three = BigInt.fromInt 3
  four = BigInt.fromInt 4
  five = BigInt.fromInt 5

ten ∷ BigInt
ten = BigInt.fromInt 10

-- | Whether the polygons lie at least `margin` units apart along one of
-- | the four axes.
apartBy ∷ BigInt → Polygon → Polygon → Boolean
apartBy margin a b = any separatedAlong marginAxes
  where
  separatedAlong { axis, length } =
    gapAlong axis a b >= ten * margin * length
      || gapAlong axis b a >= ten * margin * length

-- | How far the second polygon's projection onto the axis starts after
-- | the first's ends; negative when they overlap.
gapAlong ∷ Vertex → Polygon → Polygon → BigInt
gapAlong axis a b = least b - greatest a
  where
  projections polygon = map project polygon
  project vertex = axis.x * vertex.x + axis.y * vertex.y
  greatest polygon = fromMaybe zero (maximum (projections polygon))
  least polygon = fromMaybe zero (minimum (projections polygon))
