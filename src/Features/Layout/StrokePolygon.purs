-- | Butt-capped strokes cover rectangles, with each corner half a
-- | width along a unit normal from its end (SVG 1.1, stroke-linecap).
module Features.Layout.StrokePolygon
  ( ArmDirection(..)
  , halfWidth
  , uprightPolygon
  , levelPolygon
  , slantPolygon
  , acrossPolygon
  , slantPolygonWith
  , risingPolygonWith
  , acrossPolygonWith
  , strokePolygonWith
  , armDirection
  , runBetween
  , moved
  ) where

import Prelude

import Data.Either (Either(..))
import Domain.Extent (CornerPoint)
import Domain.Geometry (Point, toBigInt)
import Domain.Primitive (Segment, Stroke, strokeWidth)
import Domain.Slope (Slope, cornerScale, dimensions, modifierSlant, slopeAxes)
import Features.Layout.TextBox (pointInParts)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

data ArmDirection = Upright | Level | Descending | Rising

uprightNormal ∷ { x ∷ Int, y ∷ Int, length ∷ Int }
uprightNormal = { x: 1, y: 0, length: 1 }

levelNormal ∷ { x ∷ Int, y ∷ Int, length ∷ Int }
levelNormal = { x: 0, y: 1, length: 1 }

uprightPolygon ∷ Segment → Array CornerPoint
uprightPolygon = aroundNormal cornerScale uprightNormal

levelPolygon ∷ Segment → Array CornerPoint
levelPolygon = aroundNormal cornerScale levelNormal

slantPolygon ∷ Segment → Array CornerPoint
slantPolygon = slantPolygonWith cornerScale modifierSlant

acrossPolygon ∷ Segment → Array CornerPoint
acrossPolygon = acrossPolygonWith cornerScale modifierSlant

slantPolygonWith ∷ Int → Slope → Segment → Array CornerPoint
slantPolygonWith scale slope = aroundNormal scale across
  where
  { across } = slopeAxes slope

risingPolygonWith ∷ Int → Slope → Segment → Array CornerPoint
risingPolygonWith scale slope = aroundNormal scale { x: fall, y: run, length }
  where
  { run, fall, length } = dimensions slope

acrossPolygonWith ∷ Int → Slope → Segment → Array CornerPoint
acrossPolygonWith scale slope = aroundNormal scale along
  where
  { along } = slopeAxes slope

-- | A fork can have a level or upright stroke or an arm in either
-- | direction of its assigned slope. A zero run keeps the upright caps.
strokePolygonWith
  ∷ Int → Slope → Segment → Either CornerPoint (Array CornerPoint)
strokePolygonWith scale slope segment = draw <$> armDirection slope run
  where
  run = runBetween scale segment.from segment.to
  draw direction = drawArm scale slope direction segment

-- | Compare cross products exactly, accepting signs in every quadrant.
armDirection ∷ Slope → CornerPoint → Either CornerPoint ArmDirection
armDirection slope vector = classified
  where
  { run, fall } = dimensions slope
  acrossX = vector.x * BigInt.fromInt fall
  acrossY = vector.y * BigInt.fromInt run
  classified
    | vector.x == zero = Right Upright
    | vector.y == zero = Right Level
    | acrossX == acrossY = Right Descending
    | acrossX == negate acrossY = Right Rising
    | otherwise = Left vector

halfWidth ∷ Int → Stroke → BigInt
halfWidth scale stroke = BigInt.fromInt (scale / 2) * toBigInt
  (strokeWidth stroke)

moved ∷ CornerPoint → CornerPoint → CornerPoint
moved point offset = { x: point.x + offset.x, y: point.y + offset.y }

runBetween ∷ Int → Point → Point → CornerPoint
runBetween scale start end = { x: to.x - from.x, y: to.y - from.y }
  where
  from = pointInParts scale start
  to = pointInParts scale end

drawArm ∷ Int → Slope → ArmDirection → Segment → Array CornerPoint
drawArm scale slope = case _ of
  Descending → slantPolygonWith scale slope
  Rising → risingPolygonWith scale slope
  Upright → aroundNormal scale uprightNormal
  Level → aroundNormal scale levelNormal

aroundNormal
  ∷ Int → { x ∷ Int, y ∷ Int, length ∷ Int } → Segment → Array CornerPoint
aroundNormal scale normal segment =
  [ moved from side, moved to side, moved to opposite, moved from opposite ]
  where
  from = pointInParts scale segment.from
  to = pointInParts scale segment.to
  offset = halfWidth scale segment.stroke / BigInt.fromInt normal.length
  side =
    { x: offset * BigInt.fromInt normal.x, y: offset * BigInt.fromInt normal.y }
  opposite = { x: negate side.x, y: negate side.y }
