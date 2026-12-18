-- | The generated properties of `Domain.Curve` (P2-T05b ruling 1), with
-- | their sample sizes (P2-T04e ruling 4): on curves of three points
-- | within a thousand units of the origin, every exact sample lies in the
-- | centerline bounds, each side of which lies within one unit of the
-- | samples; the ink box holds a square of the stroke's width around each
-- | sample; and the envelope, strictly convex, holds the same squares.
module Test.Domain.CurveProperties (curveProperties) where

import Prelude

import Data.Foldable (all, maximum, minimum)
import Data.Maybe (maybe)
import Domain.Curve (centerlineBounds, envelope, inkBox)
import Domain.Geometry (Box, Point(..), maxCorner, minCorner, toBigInt)
import Domain.Primitive (Curve, strokeWidth)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.CurveSamples
  ( Scaled
  , curveOf
  , genCurveInput
  , halfSquareCorners
  , insideConvex
  , samplesOf
  , scale
  , strictlyConvex
  )
import Test.QuickCheck ((<?>))
import Test.Sampled (SampledGroup, defaultSizes, property)

curveProperties ∷ SampledGroup
curveProperties =
  { path: [ "Domain.Curve" ]
  , checks:
      [ property defaultSizes
          "holds every sample in the centerline bounds, each side met"
          (checked boundsMet <$> genCurveInput)
      , property defaultSizes
          "holds a square of the stroke's width around each sample"
          (checked inkHeld <$> genCurveInput)
      , property defaultSizes
          "gives a strictly convex envelope holding the same squares"
          (checked envelopeHolds <$> genCurveInput)
      ]
  }
  where
  checked test input = maybe (false <?> "no stroke") (resultOf input test)
    (curveOf input)
  resultOf input test curve = test curve <?> show input

-- | Every sample lies in the bounds, and each side lies within one unit
-- | of the farthest sample that way, rounded outward.
boundsMet ∷ Curve → Boolean
boundsMet curve = all (within box) samples && sidesMet box samples
  where
  box = cornersOf (centerlineBounds curve)
  samples = samplesOf curve

-- | The ink box holds the corners of a square of the stroke's width
-- | around each sample, in halves of a unit.
inkHeld ∷ Curve → Boolean
inkHeld curve = all (within doubled) corners
  where
  box = cornersOf (inkBox curve)
  doubled = { least: twice box.least, greatest: twice box.greatest }
  twice point = { x: two * point.x, y: two * point.y }
  width = toBigInt (strokeWidth curve.stroke)
  corners = samplesOf curve >>= halfSquareCorners two width

-- | The envelope, in tenths, is strictly convex and holds the corners of
-- | a square of the stroke's width around each sample.
envelopeHolds ∷ Curve → Boolean
envelopeHolds curve = strictlyConvex polygon
  && all (insideConvex polygon) corners
  where
  polygon = envelope curve
  half = BigInt.fromInt 137605 * toBigInt (strokeWidth curve.stroke)
  corners = samplesOf curve >>= halfSquareCorners ten half

type Corners = { least ∷ Scaled, greatest ∷ Scaled }

cornersOf ∷ Box → Corners
cornersOf box =
  { least: whole (minCorner box), greatest: whole (maxCorner box) }
  where
  whole (Point point) = { x: toBigInt point.x, y: toBigInt point.y }

-- | Whether the scaled point lies in the box of whole corners.
within ∷ Corners → Scaled → Boolean
within box point = scale * box.least.x <= point.x
  && point.x <= scale * box.greatest.x
  && scale * box.least.y <= point.y
  && point.y <= scale * box.greatest.y

-- | Each side of the box lies no more than one unit beyond the farthest
-- | sample that way, rounded outward to a whole unit.
sidesMet ∷ Corners → Array Scaled → Boolean
sidesMet box samples =
  met (lowest _.x) box.least.x && met (lowest _.y) box.least.y
    && met (negate (highest _.x)) (negate box.greatest.x)
    && met (negate (highest _.y)) (negate box.greatest.y)
  where
  lowest coordinate = floorOf (minimum (map coordinate samples))
  highest coordinate = negate
    (floorOf (map negate (maximum (map coordinate samples))))
  floorOf found = maybe zero (_ / scale) found
  met sampled side = sampled - side == zero || sampled - side == one

two ∷ BigInt
two = BigInt.fromInt 2

ten ∷ BigInt
ten = BigInt.fromInt 275210 -- twice LCM(5, 65, 73, 29), G4a R12
