-- | Whether two convex polygons keep a margin apart, for the descender
-- | checks (P2-T04d rulings 3 and 6): their projections onto the level,
-- | upright, along-(33, 56) or across-(33, 56) axis lie at least the margin
-- | apart, in either order, and a gap equal to the margin is apart. The
-- | polygons are in oracle parts and the margin in units; the axes
-- | have lengths 1, 1, 65 and 65, so a gap of projections along one is
-- | compared with the scale times the margin times its length. All arithmetic
-- | is on `BigInt`. This module is an oracle written apart from layout's
-- | margin test (`Features.Layout.Clearance`, `Features.Layout.Descenders`).
module Test.OverlapMargin (apartBy, apartByFigure) where

import Prelude

import Data.Foldable (any, maximum, minimum)
import Data.Maybe (fromMaybe)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Overlap (Polygon, Vertex, partsPerUnit)

-- | An axis and its length.
type Axis = { axis ∷ Vertex, length ∷ BigInt }

-- | Level, upright, along (33, 56) and across it, along (-56, 33).
marginAxes ∷ Array Axis
marginAxes =
  [ { axis: { x: one, y: zero }, length: one }
  , { axis: { x: zero, y: one }, length: one }
  , { axis: { x: run, y: fall }, length: diagonal }
  , { axis: { x: negate fall, y: run }, length: diagonal }
  ]
  where
  run = BigInt.fromInt 33
  fall = BigInt.fromInt 56
  diagonal = BigInt.fromInt 65

-- | Whether the polygons lie at least `margin` units apart along one of
-- | the four axes.
apartBy ∷ BigInt → Polygon → Polygon → Boolean
apartBy = apartAlongAxes marginAxes

-- | The additional normals for a figure's rising (20, -21) side.
apartByFigure ∷ BigInt → Polygon → Polygon → Boolean
apartByFigure = apartAlongAxes (marginAxes <> figureAxes)
  where
  figureAxes =
    [ { axis: { x: BigInt.fromInt 20, y: BigInt.fromInt (-21) }
      , length: BigInt.fromInt 29
      }
    , { axis: { x: BigInt.fromInt 21, y: BigInt.fromInt 20 }
      , length: BigInt.fromInt 29
      }
    ]

apartAlongAxes ∷ Array Axis → BigInt → Polygon → Polygon → Boolean
apartAlongAxes axes margin a b = any separatedAlong axes
  where
  separatedAlong { axis, length } =
    gapAlong axis a b >= partsPerUnit * margin * length
      || gapAlong axis b a >= partsPerUnit * margin * length

-- | How far the second polygon's projection onto the axis starts after
-- | the first's ends; negative when they overlap.
gapAlong ∷ Vertex → Polygon → Polygon → BigInt
gapAlong axis a b = least b - greatest a
  where
  projections polygon = map project polygon
  project vertex = axis.x * vertex.x + axis.y * vertex.y
  greatest polygon = fromMaybe zero (maximum (projections polygon))
  least polygon = fromMaybe zero (minimum (projections polygon))
