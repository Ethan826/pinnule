-- | The three contracts of a quadratic curve (`Domain.Primitive`, `Curve`;
-- | P2-T05b ruling 1).
-- |
-- | - Centerline bounds: the exact bounding box of the curve itself. On
-- |   each axis B(t) = (1 - t)² p0 + 2 t (1 - t) p1 + t² p2 takes its
-- |   least and greatest values at its ends or where its derivative,
-- |   2 ((1 - t) (p1 - p0) + t (p2 - p1)), is zero: at
-- |   t = (p0 - p1) / (p0 - 2 p1 + p2), where B is
-- |   (p0 p2 - p1²) / (p0 - 2 p1 + p2) (the derivative of the Bernstein
-- |   form; Farin, Curves and Surfaces for CAGD, 5th ed., 2002, ch. 4).
-- |   That turning point counts when it falls strictly between the ends.
-- |   Every value is kept as an exact fraction and only the box's sides
-- |   are rounded, outward, to whole units.
-- | - Ink box: the centerline's exact box grown by half the stroke's width
-- |   on every side, then rounded outward. Every point the stroke inks,
-- |   its butt-capped ends included, lies within half a width of the
-- |   centerline, so the box holds it.
-- | - Envelope: a convex polygon, in tenths, holding the inked stroke: the
-- |   convex hull of the three points, each moved to the four corners of a
-- |   square of side the stroke's width centered on it. The curve lies in
-- |   the hull of its three points (the convex hull property of the
-- |   Bernstein form, Farin, ch. 4), and a disk of half the width lies in
-- |   that square. The hull is found by Andrew's monotone chain ("Another
-- |   efficient algorithm for convex hulls in two dimensions", Information
-- |   Processing Letters 9, 1979), dropping every point in line, so that
-- |   collinear and coincident points still give a polygon with area.
module Domain.Curve (centerlineBounds, inkBox, envelope) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl)
import Domain.Extent (TenthPoint)
import Domain.Geometry (Box, Point(..), boxOf, fromBigInt, toBigInt)
import Domain.Primitive (Curve, strokeWidth)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | A value as a fraction, its denominator positive.
type Fraction = { numerator ∷ BigInt, denominator ∷ BigInt }

-- | The least and greatest value along one axis.
type Span = { least ∷ Fraction, greatest ∷ Fraction }

tenthsPerUnit ∷ BigInt
tenthsPerUnit = BigInt.fromInt 10

-- | Tenths in half a unit.
tenthsPerHalf ∷ BigInt
tenthsPerHalf = BigInt.fromInt 5

-- | The exact box of the centerline, rounded outward to whole units.
centerlineBounds ∷ Curve → Box
centerlineBounds curve = roundedOutward (spanOf xOf curve) (spanOf yOf curve)

-- | The centerline's exact box grown by half the stroke's width, rounded
-- | outward to whole units.
inkBox ∷ Curve → Box
inkBox curve =
  roundedOutward (grownBy width (spanOf xOf curve))
    (grownBy width (spanOf yOf curve))
  where
  width = toBigInt (strokeWidth curve.stroke)

-- | The convex hull, in tenths, of the corners of a square of the
-- | stroke's width around each of the three points, in order around it.
envelope ∷ Curve → Array TenthPoint
envelope curve = convexHull (Array.concatMap (cornersAround half) points)
  where
  half = tenthsPerHalf * toBigInt (strokeWidth curve.stroke)
  points = map inTenths [ curve.from, curve.control, curve.to ]

-- | The least and greatest of the ends and of any turning point between
-- | them, along the axis given.
spanOf ∷ (Point → BigInt) → Curve → Span
spanOf coordinate curve = foldl widened ends (turningPoint first middle last)
  where
  first = coordinate curve.from
  middle = coordinate curve.control
  last = coordinate curve.to
  ends =
    { least: whole (min first last), greatest: whole (max first last) }

-- | The value where the derivative is zero, if that lies strictly
-- | between the ends: none for a straight run, whose second difference is
-- | zero.
turningPoint ∷ BigInt → BigInt → BigInt → Array Fraction
turningPoint first middle last = turningAt
  (first - BigInt.fromInt 2 * middle + last)
  where
  turningAt bend
    | bend /= zero && strictlyInside (first - middle) bend =
        [ valueAt first middle last bend ]
    | otherwise = []

-- | (p0 p2 - p1²) / (p0 - 2 p1 + p2), the value at the turning point.
valueAt ∷ BigInt → BigInt → BigInt → BigInt → Fraction
valueAt first middle last bend =
  fractionOf (first * last - middle * middle) bend

-- | Whether n / d lies strictly between 0 and 1, for d not zero.
strictlyInside ∷ BigInt → BigInt → Boolean
strictlyInside numerator denominator
  | denominator > zero = zero < numerator && numerator < denominator
  | otherwise = denominator < numerator && numerator < zero

widened ∷ Span → Fraction → Span
widened span value =
  { least: if below value span.least then value else span.least
  , greatest: if below span.greatest value then value else span.greatest
  }

-- | The span grown by half the width on each side.
grownBy ∷ BigInt → Span → Span
grownBy width span =
  { least: plusHalf (negate width) span.least
  , greatest: plusHalf width span.greatest
  }

-- | The value plus half the amount given.
plusHalf ∷ BigInt → Fraction → Fraction
plusHalf amount value =
  { numerator: BigInt.fromInt 2 * value.numerator + amount * value.denominator
  , denominator: BigInt.fromInt 2 * value.denominator
  }

-- | The box of the two spans, each least value rounded down and each
-- | greatest up.
roundedOutward ∷ Span → Span → Box
roundedOutward across down = boxOf (corner floorOf across.least down.least)
  (corner ceilingOf across.greatest down.greatest)
  where
  corner rounded x y =
    Point { x: fromBigInt (rounded x), y: fromBigInt (rounded y) }

below ∷ Fraction → Fraction → Boolean
below a b = a.numerator * b.denominator < b.numerator * a.denominator

fractionOf ∷ BigInt → BigInt → Fraction
fractionOf numerator denominator
  | denominator < zero = negated numerator denominator
  | otherwise = { numerator, denominator }

-- | The same value with both parts negated.
negated ∷ BigInt → BigInt → Fraction
negated numerator denominator =
  { numerator: negate numerator, denominator: negate denominator }

whole ∷ BigInt → Fraction
whole value = { numerator: value, denominator: one }

-- | `div` on `BigInt` rounds down for a positive divisor.
floorOf ∷ Fraction → BigInt
floorOf value = value.numerator / value.denominator

ceilingOf ∷ Fraction → BigInt
ceilingOf value = negate (negate value.numerator / value.denominator)

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y

inTenths ∷ Point → TenthPoint
inTenths point = { x: tenthsPerUnit * xOf point, y: tenthsPerUnit * yOf point }

cornersAround ∷ BigInt → TenthPoint → Array TenthPoint
cornersAround half point =
  [ { x: point.x - half, y: point.y - half }
  , { x: point.x + half, y: point.y - half }
  , { x: point.x + half, y: point.y + half }
  , { x: point.x - half, y: point.y + half }
  ]

-- | Andrew's monotone chain: the points sorted by x, then y; the lower
-- | chain and the upper, each keeping only strict turns; joined, each
-- | without its last point, which begins the other.
-- | The twelve points of an envelope make each chain at most twelve
-- | long, so copying it at each step costs nothing that grows.
convexHull ∷ Array TenthPoint → Array TenthPoint
convexHull points = Array.dropEnd 1 lower <> Array.dropEnd 1 upper
  where
  sorted = Array.sortBy byXThenY (Array.nub points)
  lower = foldl kept [] sorted
  upper = foldl kept [] (Array.reverse sorted)
  byXThenY a b = compare a.x b.x <> compare a.y b.y

-- | The chain with the point added once every point it would leave in
-- | line or turning back is dropped from the chain's end.
kept ∷ Array TenthPoint → TenthPoint → Array TenthPoint
kept chain point
  | turnsBack chain point = kept (Array.dropEnd 1 chain) point
  | otherwise = Array.snoc chain point

-- | Whether the chain's last two points and the point turn back or lie in
-- | line.
turnsBack ∷ Array TenthPoint → TenthPoint → Boolean
turnsBack chain point = case Array.takeEnd 2 chain of
  [ before, last ] → noTurn before last point
  _ → false

-- | Whether the three points turn back or lie in line.
noTurn ∷ TenthPoint → TenthPoint → TenthPoint → Boolean
noTurn before last point = turn before last point <= zero

-- | The cross product of (b - a) and (c - b): positive for a turn one
-- | way, negative for the other, zero in line.
turn ∷ TenthPoint → TenthPoint → TenthPoint → BigInt
turn a b c = (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x)
