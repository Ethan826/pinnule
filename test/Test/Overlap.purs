-- | Exact overlap of convex polygons, for the clearance tests (T03 ruling
-- | 5). Coordinates are in tenths of a unit, so that a stroke along
-- | (3, 4), whose corners lie (-4, 3) / 10 of its width from its ends, has
-- | whole corners even for an odd width: half a width is kept exactly,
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
  , inTenths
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

-- | The rectangle a butt-capped stroke covers, in tenths: the segment
-- | moved exactly half the width to each side. `Nothing` for a segment
-- | that is not horizontal, vertical or along a multiple of (3, 4), whose
-- | length would not be a whole number.
strokeRectangle ∷ Segment → Maybe Polygon
strokeRectangle segment = rectangleOf <$> sideOffset width along
  where
  from = inTenths segment.from
  to = inTenths segment.to
  along = { x: to.x - from.x, y: to.y - from.y }
  width = toBigInt (strokeWidth segment.stroke)
  rectangleOf side =
    [ shift from side
    , shift to side
    , shift to (opposite side)
    , shift from (opposite side)
    ]

-- | The join a corner adds to its strokes' rectangles, in tenths: the
-- | corner, the outer corners of the two strokes' ends there, and between
-- | them the miter's tip (SVG 1.1, `stroke-linejoin`), h (L2 a + L1 b) /
-- | (L1 L2 + a · b) from the corner for half width h and outer normals
-- | a and b of lengths L1 and L2, rounded away from the corner; the bevel
-- | past the miter limit of 2; `Nothing` in line or off the 4 directions.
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
  at = inTenths corner.corner
  from = inTenths corner.from
  to = inTenths corner.to
  first = { x: at.x - from.x, y: at.y - from.y }
  second = { x: to.x - at.x, y: to.y - at.y }
  width = toBigInt (strokeWidth corner.stroke)

-- | The normal away from a turn: (-y, x) for a negative cross product.
outerNormal ∷ BigInt → Vertex → Vertex
outerNormal turn direction
  | turn < zero = { x: negate direction.y, y: direction.x }
  | otherwise = { x: direction.y, y: negate direction.x }

-- | 5 w (L2 a + L1 b) / (L1 L2 + a · b), in tenths, away from zero.
tipOffset ∷ BigInt → Vertex → Vertex → BigInt → BigInt → Vertex
tipOffset width a b firstLength secondLength =
  { x: awayFromZero (scaled (secondLength * a.x + firstLength * b.x))
  , y: awayFromZero (scaled (secondLength * a.y + firstLength * b.y))
  }
  where
  denominator = firstLength * secondLength + dot a b
  scaled value = { numerator: five * width * value, denominator }

awayFromZero ∷ { numerator ∷ BigInt, denominator ∷ BigInt } → BigInt
awayFromZero { numerator, denominator } =
  if numerator < zero then leftOrUp else ceilingOf numerator
  where
  leftOrUp = negate (ceilingOf (negate numerator))
  ceilingOf value = negate (negate value / denominator)

withinWidth ∷ BigInt → Vertex → Boolean
withinWidth width tip = dot tip tip <= ten * width * ten * width

-- | The text's box as a quadrilateral, in tenths. `Nothing` for a
-- | direction other than horizontal, vertical or along (3, 4).
textQuadrilateral ∷ TextPlacement → Maybe Polygon
textQuadrilateral label = corners <$> unitInTenths
  where
  start = inTenths label.start
  direction =
    { x: BigInt.fromInt (directionX label.direction)
    , y: BigInt.fromInt (directionY label.direction)
    }
  unitInTenths = exactLength direction <#> scaledBy
  scaledBy length =
    { x: ten * direction.x / length, y: ten * direction.y / length }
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

-- | A point in tenths of a unit.
inTenths ∷ Point → Vertex
inTenths (Point point) =
  { x: ten * toBigInt point.x, y: ten * toBigInt point.y }

ten ∷ BigInt
ten = BigInt.fromInt 10

five ∷ BigInt
five = BigInt.fromInt 5

-- | Half a width (in units) at right angles to `along`, in tenths:
-- | (width / 2) × 10 × (-y, x) / length = 5 × width × (-y, x) / length,
-- | when that is whole.
sideOffset ∷ BigInt → Vertex → Maybe Vertex
sideOffset width along = exactLength along >>= offsetOver
  where
  x = five * width * negate along.y
  y = five * width * along.x
  offsetOver length
    | x `mod` length == zero && y `mod` length == zero =
        Just (dividedBy length)
    | otherwise = Nothing
  dividedBy length = { x: x / length, y: y / length }

-- | The length of a horizontal or vertical vector, or of a multiple of
-- | (3, 4) or of (4, 3) in any quadrant; `Nothing` for the zero vector and
-- | any other.
exactLength ∷ Vertex → Maybe BigInt
exactLength vector
  | vector.x == zero && vector.y == zero = Nothing
  | vector.x == zero = Just (abs vector.y)
  | vector.y == zero = Just (abs vector.x)
  | isThreeFourMultiple vector = Just (threeFourLength vector)
  | isThreeFourMultiple (transposed vector) = Just (fourThreeLength vector)
  | otherwise = Nothing

-- | The length 5k of k × (±4, ±3).
fourThreeLength ∷ Vertex → BigInt
fourThreeLength vector = threeFourLength (transposed vector)

-- | The vector with its coordinates swapped: k × (±4, ±3) becomes
-- | k × (±3, ±4).
transposed ∷ Vertex → Vertex
transposed { x, y } = { x: y, y: x }

-- | The length 5k of k × (±3, ±4).
threeFourLength ∷ Vertex → BigInt
threeFourLength vector = five * abs vector.x / three

-- | Whether a vector is k × (±3, ±4) for a whole k.
isThreeFourMultiple ∷ Vertex → Boolean
isThreeFourMultiple { x, y } = four * abs x == three * abs y
  && abs x `mod` three == zero

three ∷ BigInt
three = BigInt.fromInt 3

four ∷ BigInt
four = BigInt.fromInt 4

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
