-- | The extra area where two butt-capped rectangles meet in a miter
-- | (SVG 1.1, stroke-linejoin). Corners round away from the vertex.
module Features.Layout.StrokeJoin
  ( levelJoinPolygon
  , levelJoinPolygonWith
  , miterPolygonWith
  ) where

import Prelude

import Data.Either (Either)
import Domain.Extent (CornerPoint)
import Domain.Geometry (Point)
import Domain.Primitive (Corner, Stroke)
import Domain.Slope (Slope, cornerScale, dimensions, modifierSlant)
import Features.Layout.StrokePolygon
  ( ArmDirection(..)
  , armDirection
  , halfWidth
  , moved
  , runBetween
  )
import Features.Layout.TextBox (pointInParts)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

type Join =
  { first ∷ CornerPoint
  , second ∷ CornerPoint
  , turn ∷ BigInt
  , firstLength ∷ BigInt
  , secondLength ∷ BigInt
  }

levelJoinPolygon ∷ Point → Stroke → Array CornerPoint
levelJoinPolygon = levelJoinPolygonWith cornerScale modifierSlant

-- | The slant ends at the corner and the level stroke leaves rightward.
-- | Extend the slant's outer edge from (-fall, run) × half / length to
-- | y = half. Its x there is -(length - run) × half / fall.
levelJoinPolygonWith ∷ Int → Slope → Point → Stroke → Array CornerPoint
levelJoinPolygonWith scale slope corner stroke =
  [ at, moved at outer, moved at tip, moved at { x: zero, y: half } ]
  where
  at = pointInParts scale corner
  half = halfWidth scale stroke
  { run, fall, length } = dimensions slope
  normal = { x: BigInt.fromInt (negate fall), y: BigInt.fromInt run }
  outer = scaledBy half normal (BigInt.fromInt length)
  tip = { x: negate left, y: half }
  left = roundedUp (half * BigInt.fromInt (length - run)) (BigInt.fromInt fall)

-- | Validate both runs before handling degeneracy. A zero run or two
-- | collinear runs make no turn, so their rectangles add no join.
miterPolygonWith
  ∷ Int → Slope → Corner → Either CornerPoint (Array CornerPoint)
miterPolygonWith scale slope corner = do
  incoming ← armDirection slope first
  outgoing ← armDirection slope second
  pure
    ( joinFor
        { first: lengthOf slope incoming first
        , second: lengthOf slope outgoing second
        }
    )
  where
  first = runBetween scale corner.from corner.corner
  second = runBetween scale corner.corner corner.to
  turn = crossOf first second
  joinFor lengths
    | turn == zero = []
    | otherwise = joined lengths
  joined lengths = joinOf scale corner
    { first
    , second
    , turn
    , firstLength: lengths.first
    , secondLength: lengths.second
    }

joinOf ∷ Int → Corner → Join → Array CornerPoint
joinOf scale corner join =
  [ at, moved at firstSide, moved at tip, moved at secondSide ]
  where
  at = pointInParts scale corner.corner
  half = halfWidth scale corner.stroke
  first = outerNormal join.turn join.first
  second = outerNormal join.turn join.second
  firstSide = scaledBy half first join.firstLength
  secondSide = scaledBy half second join.secondLength
  tip = tipOf half first second join.firstLength join.secondLength

crossOf ∷ CornerPoint → CornerPoint → BigInt
crossOf first second = first.x * second.y - first.y * second.x

outerNormal ∷ BigInt → CornerPoint → CornerPoint
outerNormal turn direction
  | turn < zero = { x: negate direction.y, y: direction.x }
  | otherwise = { x: direction.y, y: negate direction.x }

lengthOf ∷ Slope → ArmDirection → CornerPoint → BigInt
lengthOf slope direction vector = case direction of
  Upright → absolute vector.y
  Level → absolute vector.x
  _ → slantLength vector.y
  where
  slantLength fallOfRun = length * absolute fallOfRun / fall
  triangle = dimensions slope
  fall = BigInt.fromInt triangle.fall
  length = BigInt.fromInt triangle.length

absolute ∷ BigInt → BigInt
absolute value = max value (negate value)

scaledBy ∷ BigInt → CornerPoint → BigInt → CornerPoint
scaledBy half normal length =
  { x: half * normal.x / length, y: half * normal.y / length }

-- | The intersection of the two offset edges is
-- | half × (L2 n1 + L1 n2) / (L1 L2 + n1 · n2), for normals n1 and
-- | n2 of lengths L1 and L2. Each part rounds away from the vertex.
tipOf ∷ BigInt → CornerPoint → CornerPoint → BigInt → BigInt → CornerPoint
tipOf half first second firstLength secondLength =
  { x: coordinate first.x second.x, y: coordinate first.y second.y }
  where
  denominator = firstLength * secondLength + first.x * second.x
    + first.y * second.y
  coordinate firstPart secondPart = awayFromZero numerator denominator
    where
    numerator = half * (secondLength * firstPart + firstLength * secondPart)

awayFromZero ∷ BigInt → BigInt → BigInt
awayFromZero numerator divisor
  | numerator < zero = numerator / divisor
  | otherwise = roundedUp numerator divisor

roundedUp ∷ BigInt → BigInt → BigInt
roundedUp numerator divisor = negate (negate numerator / divisor)
