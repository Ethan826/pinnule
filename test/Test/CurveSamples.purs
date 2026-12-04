-- | Exact points along a quadratic Bezier curve, for the curve tests: the
-- | point at t = k / N is ((N - k)² p0 + 2 k (N - k) p1 + k² p2) / N², kept
-- | as its numerator over the common denominator N², so no comparison
-- | rounds. Apart from `Domain.Curve`'s own arithmetic.
module Test.CurveSamples
  ( Scaled
  , CurveInput
  , sampleCount
  , scale
  , samplesOf
  , curveOf
  , genCurveInput
  , halfSquareCorners
  , insideConvex
  , strictlyConvex
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (all)
import Data.Maybe (Maybe)
import Domain.Geometry (Point(..), fromInt, toBigInt)
import Domain.Primitive (Curve, Pattern(..), mkStroke)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Generators (at)
import Test.QuickCheck.Gen (Gen, chooseInt)

-- | A point whose coordinates are numerators over `scale`.
type Scaled = { x ∷ BigInt, y ∷ BigInt }

-- | Three points and a width, from which a curve is built.
type CurveInput =
  { from ∷ Point, control ∷ Point, to ∷ Point, width ∷ Int }

-- | N, the number of steps along the curve.
sampleCount ∷ Int
sampleCount = 256

-- | N², the denominator of every sample.
scale ∷ BigInt
scale = BigInt.fromInt sampleCount * BigInt.fromInt sampleCount

-- | The N + 1 points at t = 0, 1 / N, ..., 1, each over `scale`.
samplesOf ∷ Curve → Array Scaled
samplesOf curve = map sampleAt (Array.range 0 sampleCount)
  where
  sampleAt step = { x: along xOf step, y: along yOf step }
  along coordinate step = weighted (BigInt.fromInt step) (coordinate curve.from)
    (coordinate curve.control)
    (coordinate curve.to)
  steps = BigInt.fromInt sampleCount
  weighted k first middle last = (steps - k) * (steps - k) * first
    + BigInt.fromInt 2 * k * (steps - k) * middle
    + k * k * last

-- | The curve of the input, if its width is positive.
curveOf ∷ CurveInput → Maybe Curve
curveOf input = curveWith <$> mkStroke (fromInt input.width) Solid
  where
  curveWith stroke =
    { from: input.from, control: input.control, to: input.to, stroke }

-- | Three points within a thousand units of the origin and a width.
genCurveInput ∷ Gen CurveInput
genCurveInput = inputOf <$> genAt <*> genAt <*> genAt <*> chooseInt 1 200
  where
  coordinate = chooseInt (-1000) 1000
  genAt = at <$> coordinate <*> coordinate
  inputOf from control to width = { from, control, to, width }

-- | The four corners of a square of side `side`, over `scale`, centered on
-- | the scaled point, each coordinate times `factor` first.
halfSquareCorners ∷ BigInt → BigInt → Scaled → Array Scaled
halfSquareCorners factor half point =
  [ moved one one, moved one (-one), moved (-one) one, moved (-one) (-one) ]
  where
  moved dx dy =
    { x: factor * point.x + dx * half * scale
    , y: factor * point.y + dy * half * scale
    }

-- | Whether the scaled point lies inside or on the convex polygon, whose
-- | vertices are whole.
insideConvex ∷ Array Scaled → Scaled → Boolean
insideConvex polygon point =
  all (_ >= zero) crosses || all (_ <= zero) crosses
  where
  crosses = Array.zipWith crossAt polygon (rotated polygon)
  crossAt a b = (b.x - a.x) * (point.y - scale * a.y)
    - (b.y - a.y) * (point.x - scale * a.x)

-- | Whether the polygon has three vertices or more, every turn the same
-- | way and none straight.
strictlyConvex ∷ Array Scaled → Boolean
strictlyConvex polygon = Array.length polygon >= 3
  && (all (_ > zero) turns || all (_ < zero) turns)
  where
  edges = Array.zipWith edgeOf polygon (rotated polygon)
  edgeOf a b = { x: b.x - a.x, y: b.y - a.y }
  turns = Array.zipWith turn edges (rotated edges)
  turn a b = a.x * b.y - a.y * b.x

rotated ∷ ∀ a. Array a → Array a
rotated items = Array.drop 1 items <> Array.take 1 items

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
