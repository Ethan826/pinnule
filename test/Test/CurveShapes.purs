-- | The drawing checks' own shapes for a quadratic curve (P2-T05b rulings
-- | 1 and 2), written apart from `Domain.Curve`:
-- |
-- | - its envelope, in tenths: the convex hull of its three points, each
-- |   moved to the four corners of a square of the stroke's width around
-- |   it, found by gift wrapping (Jarvis, "On the identification of the
-- |   convex hull of a finite set of points in the plane", Information
-- |   Processing Letters 2, 1973), each collinear point dropped, so even
-- |   three coincident points give a square;
-- | - its ink box, in whole units: each axis's least and greatest value
-- |   of the curve, at its ends or where its derivative is zero strictly
-- |   between them, grown by half the stroke's width and rounded outward.
module Test.CurveShapes
  ( curveEnvelope
  , curveInk
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..), maybe)
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive (Curve, strokeWidth)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Overlap (Polygon, Vertex)

-- | A value as a fraction, its denominator positive.
type Fraction = { numerator ∷ BigInt, denominator ∷ BigInt }

-- | The envelope, in tenths, its vertices in order around it.
curveEnvelope ∷ Curve → Polygon
curveEnvelope curve = maybe [] (wrapped points) (lowestOf points)
  where
  half = BigInt.fromInt 5 * toBigInt (strokeWidth curve.stroke)
  ends = map tenths [ curve.from, curve.control, curve.to ]
  points = Array.nub (Array.concatMap (cornersAround half) ends)

-- | The ink box's least and greatest corners, in whole units.
curveInk ∷ Curve → { least ∷ Vertex, greatest ∷ Vertex }
curveInk curve =
  { least: { x: floorOf (down xs), y: floorOf (down ys) }
  , greatest: { x: ceilingOf (up xs), y: ceilingOf (up ys) }
  }
  where
  width = toBigInt (strokeWidth curve.stroke)
  xs = valuesAlong xOf curve
  ys = valuesAlong yOf curve
  down values = movedBy (negate width) (foldl lesser (firstOf values) values)
  up values = movedBy width (foldl greater (firstOf values) values)

-- | The curve's ends and any turning point on one axis, as fractions:
-- | the derivative is zero at t = (p0 - p1) / (p0 - 2 p1 + p2), where the
-- | value is (p0 p2 - p1²) / (p0 - 2 p1 + p2).
valuesAlong ∷ (Point → BigInt) → Curve → Array Fraction
valuesAlong coordinate curve = [ whole first, whole last ] <> turning
  where
  first = coordinate curve.from
  middle = coordinate curve.control
  last = coordinate curve.to
  bend = first - BigInt.fromInt 2 * middle + last
  inside = bend /= zero && strictlyBetween (first - middle) bend
  value = fraction (first * last - middle * middle) bend
  turning = if inside then [ value ] else []

-- | Whether n / d lies strictly between 0 and 1, for d not zero.
strictlyBetween ∷ BigInt → BigInt → Boolean
strictlyBetween numerator denominator
  | denominator > zero = zero < numerator && numerator < denominator
  | otherwise = denominator < numerator && numerator < zero

fraction ∷ BigInt → BigInt → Fraction
fraction numerator denominator
  | denominator < zero = negated numerator denominator
  | otherwise = { numerator, denominator }

negated ∷ BigInt → BigInt → Fraction
negated numerator denominator =
  { numerator: negate numerator, denominator: negate denominator }

whole ∷ BigInt → Fraction
whole value = { numerator: value, denominator: one }

lesser ∷ Fraction → Fraction → Fraction
lesser a b
  | a.numerator * b.denominator <= b.numerator * a.denominator = a
  | otherwise = b

greater ∷ Fraction → Fraction → Fraction
greater a b
  | a.numerator * b.denominator >= b.numerator * a.denominator = a
  | otherwise = b

-- | The value moved by half the amount given.
movedBy ∷ BigInt → Fraction → Fraction
movedBy amount value =
  { numerator: BigInt.fromInt 2 * value.numerator + amount * value.denominator
  , denominator: BigInt.fromInt 2 * value.denominator
  }

firstOf ∷ Array Fraction → Fraction
firstOf values = maybe (whole zero) identity (Array.head values)

floorOf ∷ Fraction → BigInt
floorOf value = value.numerator / value.denominator

ceilingOf ∷ Fraction → BigInt
ceilingOf value = negate (negate value.numerator / value.denominator)

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y

tenths ∷ Point → Vertex
tenths point =
  { x: BigInt.fromInt 10 * xOf point, y: BigInt.fromInt 10 * yOf point }

cornersAround ∷ BigInt → Vertex → Array Vertex
cornersAround half point =
  [ { x: point.x - half, y: point.y - half }
  , { x: point.x + half, y: point.y - half }
  , { x: point.x + half, y: point.y + half }
  , { x: point.x - half, y: point.y + half }
  ]

-- | The point with the least x, and of those the least y: always on the
-- | hull.
lowestOf ∷ Array Vertex → Maybe Vertex
lowestOf points = Array.head (Array.sortBy byXThenY points)
  where
  byXThenY a b = compare a.x b.x <> compare a.y b.y

-- | The hull by gift wrapping from the start, each step taking the point
-- | with every other on one side, the farthest of any in line; it stops
-- | on returning to the start, or after as many steps as points.
wrapped ∷ Array Vertex → Vertex → Polygon
wrapped points start = wrapFrom (Array.length points) [ start ] start
  where
  wrapFrom fuel hull at
    | fuel <= 0 = hull
    | otherwise = advanced fuel hull at
  advanced fuel hull at = maybe hull (stepTo fuel hull) (nextAfter points at)
  stepTo fuel hull next
    | next == start = hull
    | otherwise = onwards fuel hull next
  onwards fuel hull next = wrapFrom (fuel - 1) (Array.snoc hull next) next

-- | The next hull point after the one given.
nextAfter ∷ Array Vertex → Vertex → Maybe Vertex
nextAfter points at = foldl better Nothing (Array.filter (_ /= at) points)
  where
  better found candidate = Just (maybe candidate (chosen candidate) found)
  chosen candidate current
    | turn current candidate < zero = candidate
    | turn current candidate == zero
        && distance candidate > distance current = candidate
    | otherwise = current
  turn current candidate = (current.x - at.x) * (candidate.y - at.y)
    - (current.y - at.y) * (candidate.x - at.x)
  distance point = (point.x - at.x) * (point.x - at.x)
    + (point.y - at.y) * (point.y - at.y)
