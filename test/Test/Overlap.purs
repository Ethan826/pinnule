-- | Exact overlap of convex polygons for the clearance tests. One unit
-- | has 9490 parts, twice the LCM of 5, 65 and 73. Half a stroke width
-- | along any of the three print slopes has whole coordinates at this scale,
-- | never rounded (T03 F3). The decision is the separating axis test
-- | (de Berg et al., Computational Geometry, 3rd ed., 2008; Gottschalk,
-- | Lin and Manocha, "OBBTree", SIGGRAPH 1996): two convex polygons are
-- | apart exactly when, along the normal of some edge of either, their
-- | projections do not overlap. All arithmetic is on `BigInt`, so no
-- | comparison rounds. This module is an oracle written apart from
-- | layout's own polygons (`Features.Layout.StrokePolygon`).
module Test.Overlap
  ( Vertex
  , Polygon
  , TextPlacement
  , interiorsMeet
  , strokeRectangle
  , miterJoin
  , textQuadrilateral
  , inParts
  , partsPerUnit
  , unitAtScale
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (any, maximum, minimum)
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive
  ( Corner
  , Direction
  , Segment
  , directionX
  , directionY
  , strokeWidth
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

type Vertex = { x ∷ BigInt, y ∷ BigInt }

-- | A convex polygon, its vertices in order around it.
type Polygon = Array Vertex

-- | Text whose baseline starts at `start` and reads along `direction` for
-- | `advance` units, reaching `above` units before the baseline and
-- | `below` after it, measured at right angles to it.
type TextPlacement =
  { start ∷ Point
  , direction ∷ Direction
  , advance ∷ BigInt
  , above ∷ BigInt
  , below ∷ BigInt
  }

-- | Whether the interiors of two convex polygons meet. Polygons that only
-- | touch, along an edge or at a single corner, do not: touching is not
-- | crossing.
interiorsMeet ∷ Polygon → Polygon → Boolean
interiorsMeet a b = not (any separates (edgeNormals a <> edgeNormals b))
  where
  separates axis = apartAlong axis a b

-- | The rectangle a butt-capped stroke covers, or no rectangle for a
-- | stroke outside the known directions.
strokeRectangle ∷ Segment → Maybe Polygon
strokeRectangle segment = rectangleOf <$> sideOffset width along
  where
  from = inParts segment.from
  to = inParts segment.to
  along = { x: to.x - from.x, y: to.y - from.y }
  width = toBigInt (strokeWidth segment.stroke)
  rectangleOf side =
    [ shift from side
    , shift to side
    , shift to (opposite side)
    , shift from (opposite side)
    ]

-- | The join a corner adds to its strokes' rectangles: the
-- | corner, the outer corners of the two strokes' ends there, and between
-- | them the miter's tip (SVG 1.1, `stroke-linejoin`), h (L2 a + L1 b) /
-- | (L1 L2 + a · b) from the corner for half width h and outer normals
-- | a and b of lengths L1 and L2, rounded away from the corner; the bevel
-- | past the miter limit of 2, or no join for a straight line.
miterJoin ∷ Corner → Maybe Polygon
miterJoin corner = do
  firstLength ← exactLength first
  secondLength ← exactLength second
  firstSide ← sideOffset width first
  secondSide ← sideOffset width second
  let
    turn = first.x * second.y - first.y * second.x
    outer side = if turn < zero then side else opposite side
    tip = tipOffset width (outerNormal turn first) (outerNormal turn second)
      firstLength
      secondLength
    join = shift at <$> [ outer firstSide, tip, outer secondSide ]
    bevel = shift at <$> [ outer firstSide, outer secondSide ]
    ends = if withinWidth width tip then join else bevel
    outline = Just ([ at ] <> ends)
  if turn == zero then Nothing else outline
  where
  at = inParts corner.corner
  from = inParts corner.from
  to = inParts corner.to
  first = { x: at.x - from.x, y: at.y - from.y }
  second = { x: to.x - at.x, y: to.y - at.y }
  width = toBigInt (strokeWidth corner.stroke)

-- | The normal away from a turn: (-y, x) for a negative cross product.
outerNormal ∷ BigInt → Vertex → Vertex
outerNormal turn direction
  | turn < zero = { x: negate direction.y, y: direction.x }
  | otherwise = { x: direction.y, y: negate direction.x }

-- | The miter tip is half the scaled width times (L2 a + L1 b) /
-- | (L1 L2 + a · b), rounded away from zero.
tipOffset ∷ BigInt → Vertex → Vertex → BigInt → BigInt → Vertex
tipOffset width a b firstLength secondLength =
  { x: awayFromZero (scaled (secondLength * a.x + firstLength * b.x))
  , y: awayFromZero (scaled (secondLength * a.y + firstLength * b.y))
  }
  where
  denominator = firstLength * secondLength + dot a b
  scaled value = { numerator: halfParts * width * value, denominator }

awayFromZero ∷ { numerator ∷ BigInt, denominator ∷ BigInt } → BigInt
awayFromZero { numerator, denominator } =
  if numerator < zero then leftOrUp else ceilingOf numerator
  where
  leftOrUp = negate (ceilingOf (negate numerator))
  ceilingOf value = negate (negate value / denominator)

withinWidth ∷ BigInt → Vertex → Boolean
withinWidth width tip = dot tip tip <= partsPerUnit * width * partsPerUnit *
  width

-- | The text's box as a quadrilateral, for a known direction.
textQuadrilateral ∷ TextPlacement → Maybe Polygon
textQuadrilateral label = corners <$> unitAtScale direction
  where
  start = inParts label.start
  direction =
    { x: BigInt.fromInt (directionX label.direction)
    , y: BigInt.fromInt (directionY label.direction)
    }
  corners unit =
    [ corner unit zero (negate label.above)
    , corner unit label.advance (negate label.above)
    , corner unit label.advance label.below
    , corner unit zero label.below
    ]
  corner unit along across =
    { x: start.x + along * unit.x - across * unit.y
    , y: start.y + along * unit.y + across * unit.x
    }

-- | A point in the oracle's polygon coordinate scale.
inParts ∷ Point → Vertex
inParts (Point point) =
  { x: partsPerUnit * toBigInt point.x, y: partsPerUnit * toBigInt point.y }

-- | Twice the least common multiple of the three print slope lengths.
partsPerUnit ∷ BigInt
partsPerUnit = BigInt.fromInt 9490

halfParts ∷ BigInt
halfParts = partsPerUnit / (one + one)

-- | A unit vector in the oracle's coordinate scale, for a known direction.
unitAtScale ∷ Vertex → Maybe Vertex
unitAtScale direction = exactLength direction <#> scaledBy
  where
  scaledBy length =
    { x: partsPerUnit * direction.x / length
    , y: partsPerUnit * direction.y / length
    }

-- | Half a width (in units) at right angles to the stroke.
sideOffset ∷ BigInt → Vertex → Maybe Vertex
sideOffset width along = exactLength along >>= offsetOver
  where
  x = halfParts * width * negate along.y
  y = halfParts * width * along.x
  offsetOver length
    | x `mod` length == zero && y `mod` length == zero =
        Just (dividedBy length)
    | otherwise = Nothing
  dividedBy length = { x: x / length, y: y / length }

exactLength ∷ Vertex → Maybe BigInt
exactLength vector
  | vector.x == zero && vector.y == zero = Nothing
  | vector.x == zero = absoluteLength vector.y
  | vector.y == zero = absoluteLength vector.x
  | otherwise = slopedLength vector

slopedLength ∷ Vertex → Maybe BigInt
slopedLength vector = Array.head
  (Array.mapMaybe (lengthAlong vector) directions)

absoluteLength ∷ BigInt → Maybe BigInt
absoluteLength length = Just (abs length)

directions ∷ Array { x ∷ BigInt, y ∷ BigInt, length ∷ BigInt }
directions = Array.concatMap withPerpendicular
  [ direction 3 4 5, direction 33 56 65, direction 48 55 73 ]
  where
  direction x y length =
    { x: BigInt.fromInt x, y: BigInt.fromInt y, length: BigInt.fromInt length }
  withPerpendicular slope = [ slope, slope { x = slope.y, y = slope.x } ]

lengthAlong
  ∷ Vertex → { x ∷ BigInt, y ∷ BigInt, length ∷ BigInt } → Maybe BigInt
lengthAlong vector direction = withOffsets (abs vector.x) (abs vector.y)
  where
  withOffsets run fall
    | run * direction.y == fall * direction.x = projectedLength run
    | otherwise = Nothing
  projectedLength run = Just (direction.length * run / direction.x)

abs ∷ BigInt → BigInt
abs value = if value < zero then negate value else value

shift ∷ Vertex → Vertex → Vertex
shift point offset = { x: point.x + offset.x, y: point.y + offset.y }

opposite ∷ Vertex → Vertex
opposite offset = { x: negate offset.x, y: negate offset.y }

-- | The normal of each edge, the last joining the last vertex to the
-- | first.
edgeNormals ∷ Polygon → Array Vertex
edgeNormals polygon = Array.zipWith normal polygon rotated
  where
  rotated = Array.drop 1 polygon <> Array.take 1 polygon
  normal a b = { x: a.y - b.y, y: b.x - a.x }

-- | Whether the projections onto an axis meet in no more than a point.
apartAlong ∷ Vertex → Polygon → Polygon → Boolean
apartAlong axis a b = greatest a <= least b || greatest b <= least a
  where
  projections polygon = map (dot axis) polygon
  greatest polygon = fromMaybe zero (maximum (projections polygon))
  least polygon = fromMaybe zero (minimum (projections polygon))

dot ∷ Vertex → Vertex → BigInt
dot a b = a.x * b.x + a.y * b.y
