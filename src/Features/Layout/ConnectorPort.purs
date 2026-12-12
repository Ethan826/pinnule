-- | The port rule (P3-T02a ruling 8; the design's "Ports and anchors",
-- | R2-1, scan-checked on HL pp. 102 and 103): a clause's port is the
-- | right end of the line holding the connecting word, and that line is
-- | lengthened inside the clause until the port's upward ray clears
-- | every stroke and label of the clause above it, the word's own label
-- | and a divider standing just after it among them. In sheared
-- | coordinates (`Domain.Shear`) the ray is upright, so it clears a shape
-- | when the part of the shape above the port lies wholly to one side of
-- | the ray's column, its reach and the margin each side. Moving the
-- | port right moves the column right; the least position that clears
-- | is the port as it is, or one at which the column's left edge has
-- | just passed some shape, so only those are tried, least first. The
-- | anchor rule is the same search downward (R2-21; P3-T02b ruling 4):
-- | the leftmost point on the antecedent's line, from under its word,
-- | whose downward ray clears the slot's own strokes. A relative
-- | possessive's port (P3-T02c ruling 4, R4) adapts the port rule to
-- | search leftward along the level of its slant's middle: the port
-- | stands where its upward ray just clears the leftmost u of every shape
-- | above that level, and no nearer the slant than the least leg. These
-- | are the design's rules, with no published source of their own.
module Features.Layout.ConnectorPort
  ( lengthenToClearRay
  , anchorToClearRay
  , leftOfAllAbove
  , floorDivide
  , pointAtU
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (minimum)
import Data.Maybe (fromMaybe, maybe)
import Domain.Extent (TenthPoint)
import Domain.Geometry
  ( Point(..)
  , Units
  , fromBigInt
  , negateUnits
  , toBigInt
  )
import Domain.Reserve (spanPast)
import Domain.Shear
  ( Heading(..)
  , Sheared
  , Stroke
  , fromUnits
  , rayOn
  , shearPoint
  , toFortieths
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

type Span = { least ∷ BigInt, greatest ∷ BigInt }

fortiethsPerUnit ∷ BigInt
fortiethsPerUnit = BigInt.fromInt 40

-- | 3/4 of a unit, in fortieths.
shearPerUnit ∷ BigInt
shearPerUnit = BigInt.fromInt 30

-- | The port moved right along its line, no further than it must be for
-- | its upward ray, for a connector of the width given, to clear every
-- | shape given by the margin, but the strokes the port sits on, named
-- | as drawn (review 4, F1): only those may touch the ray.
lengthenToClearRay
  ∷ { margin ∷ Units, width ∷ Units }
  → { port ∷ Point, lines ∷ Array Stroke }
  → Array (Array TenthPoint)
  → Point
lengthenToClearRay = clearAlong Upward

-- | The point moved right along its line, from the first point under the
-- | antecedent's word, no further than it must be for its downward ray to
-- | clear every shape given by the margin.
anchorToClearRay
  ∷ { margin ∷ Units, width ∷ Units }
  → { port ∷ Point, lines ∷ Array Stroke }
  → Array (Array TenthPoint)
  → Point
anchorToClearRay = clearAlong Downward

-- | The point on the level of the one given, a possessive slant's
-- | middle, left of it, whose upward ray, for a connector of the width
-- | given, clears by the margin the leftmost u of every shape given above
-- | that level, rounded left to a whole point, and at least the least leg
-- | left of the point given.
leftOfAllAbove
  ∷ { margin ∷ Units, width ∷ Units }
  → Units
  → Point
  → Array (Array TenthPoint)
  → Point
leftOfAllAbove { margin, width } leastLeg (Point reached) shapes =
  Point { x: min cleared (reached.x <> negateUnits leastLeg), y: reached.y }
  where
  ray = rayOn Upward width (Point reached) []
  column = toFortieths (ray.reach <> fromUnits margin)
  leastU = minimum (map _.least (Array.mapMaybe (spanPast ray) shapes))
  cleared = maybe reached.x (xAtU (Point reached) <<< (_ - column)) leastU

-- | The quotient rounded toward negative infinity.
floorDivide ∷ BigInt → BigInt → BigInt
floorDivide numerator denominator
  | numerator >= zero = numerator / denominator
  | otherwise = negatedCeiling numerator denominator

-- | The point on the given point's level whose u is the least at or past
-- | the one given.
pointAtU ∷ Point → Sheared → Point
pointAtU point u = portAtU point (toFortieths u)

-- | The x on the point's level whose u is at or left of the one given:
-- | x = (u + 30 y) / 40, rounded down.
xAtU ∷ Point → BigInt → Units
xAtU (Point point) u = fromBigInt
  (floorDivide (u + shearPerUnit * toBigInt point.y) fortiethsPerUnit)

-- | Minus the quotient of the negated numerator, rounded up: the floor of
-- | a negative numerator's quotient.
negatedCeiling ∷ BigInt → BigInt → BigInt
negatedCeiling numerator denominator =
  negate ((negate numerator + denominator - one) / denominator)

-- | The point moved right along its line no further than its ray, running
-- | the way given, must be to clear every shape by the margin.
clearAlong
  ∷ Heading
  → { margin ∷ Units, width ∷ Units }
  → { port ∷ Point, lines ∷ Array Stroke }
  → Array (Array TenthPoint)
  → Point
clearAlong heading { margin, width } { port, lines } shapes =
  fromMaybe (fromMaybe port (Array.last tried)) (Array.find clears tried)
  where
  ray = rayOn heading width port lines
  column = toFortieths (ray.reach <> fromUnits margin)
  spans = Array.mapMaybe (spanPast ray) shapes
  tried = map (portAtU port)
    (candidates column (toFortieths ray.start.u) spans)
  clears candidate = Array.all (clearOf column (uOf candidate)) spans

-- | The u tried, least first: the port's own, and each at which the
-- | column's left edge has just passed a span further right.
candidates ∷ BigInt → BigInt → Array Span → Array BigInt
candidates column start spans = Array.sort ([ start ] <> passing)
  where
  passing = Array.filter (_ > start) (map passed spans)
  passed span = span.greatest + column

-- | Whether the span lies wholly one side of the column about u.
clearOf ∷ BigInt → BigInt → Span → Boolean
clearOf column u span = span.greatest <= u - column
  || span.least >= u + column

-- | The point on the port's line whose u is the least at or past the one
-- | given: x = (u + 30 y) / 40, rounded up.
portAtU ∷ Point → BigInt → Point
portAtU (Point port) u = Point
  { x: fromBigInt (negate (negate (u + shearPerUnit * y) / fortiethsPerUnit))
  , y: port.y
  }
  where
  y = toBigInt port.y

uOf ∷ Point → BigInt
uOf point = toFortieths (shearPoint point).u
