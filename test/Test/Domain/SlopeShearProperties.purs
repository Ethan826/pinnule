module Test.Domain.SlopeShearProperties (slopeShearProperties) where

import Prelude

import Data.Foldable (maximum, minimum)
import Data.Maybe (Maybe(..))
import Domain.Geometry (Point(..), fromInt)
import Domain.Primitive (Pattern(..), mkStroke)
import Domain.Shear
  ( connectorReachWith
  , shearCornerWith
  , shearPointWith
  , toShearedParts
  )
import Domain.Slope (Slope, SlopeTable, allSlopes, cornerScaleFor, dimensions)
import Features.Layout.StrokePolygon (slantPolygonWith)
import JS.BigInt as BigInt
import Test.QuickCheck (Result, (===))
import Test.QuickCheck.Gen (chooseInt)
import Test.Sampled (SampledGroup, defaultSizes, property)

slopeShearProperties ∷ SampledGroup
slopeShearProperties =
  { path: [ "Domain.Shear, each allowed connector slope" ]
  , checks:
      [ property defaultSizes "shear keeps u along the slope"
          (alongSlope <$> position <*> position <*> distance)
      , property defaultSizes "level moves change u by their whole length"
          (alongLevel <$> position <*> position <*> distance)
      , property defaultSizes "whole points and scaled corners agree"
          (wholeMatchesCorner <$> position <*> position)
      , property defaultSizes "reach matches the corners of the stroke"
          (reachMatchesPolygon <$> position <*> position <*> distance)
      ]
  }
  where
  position = chooseInt (-1000) 1000
  distance = chooseInt 1 100

alongSlope ∷ Int → Int → Int → Result
alongSlope x y steps = map actual allSlopes === map expected allSlopes
  where
  actual slope = (shearPointWith (tableFor slope) (at nextX nextY)).u
    where
    { run, fall } = dimensions slope
    nextX = x + steps * run
    nextY = y + steps * fall
  expected slope = (shearPointWith (tableFor slope) (at x y)).u

alongLevel ∷ Int → Int → Int → Result
alongLevel x y distance = map actual allSlopes === map expected allSlopes
  where
  actual slope = toShearedParts after.u - toShearedParts before.u
    where
    before = shearPointWith (tableFor slope) (at x y)
    after = shearPointWith (tableFor slope) (at (x + distance) y)
  expected slope = BigInt.fromInt (2 * length * fall * distance)
    where
    { length, fall } = dimensions slope

wholeMatchesCorner ∷ Int → Int → Result
wholeMatchesCorner x y = map actual allSlopes === map expected allSlopes
  where
  actual slope = shearCornerWith (tableFor slope)
    { x: BigInt.fromInt (scale * x), y: BigInt.fromInt (scale * y) }
    where
    scale = cornerScaleFor (tableFor slope)
  expected slope = shearPointWith (tableFor slope) (at x y)

reachMatchesPolygon ∷ Int → Int → Int → Result
reachMatchesPolygon x y width = map actual allSlopes === map expected allSlopes
  where
  actual slope = do
    stroke ← mkStroke (fromInt width) Solid
    let
      { run, fall } = dimensions slope
      table = tableFor slope
      start = at x y
      polygon = slantPolygonWith (cornerScaleFor table) slope
        { from: start, to: at (x + run) (y + fall), stroke }
      center = toShearedParts (shearPointWith table start).u
      offsets = map (offsetFrom table center) polygon
    { least: _, greatest: _ } <$> minimum offsets <*> maximum offsets
  expected slope = Just { least: negate reach, greatest: reach }
    where
    reach = toShearedParts (connectorReachWith (tableFor slope) (fromInt width))
  offsetFrom table center corner =
    toShearedParts (shearCornerWith table corner).u - center

tableFor ∷ Slope → SlopeTable
tableFor slope =
  { shared: slope
  , forkArm: slope
  , gentleForkArm: slope
  , steepForkArm: slope
  , complementTick: slope
  , phraseFigure: slope
  }

at ∷ Int → Int → Point
at x y = Point { x: fromInt x, y: fromInt y }
