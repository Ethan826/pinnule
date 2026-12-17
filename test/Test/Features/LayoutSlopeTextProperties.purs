module Test.Features.LayoutSlopeTextProperties (slopeTextProperties) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Data.Number (cos, fromString, pi, sin)
import Domain.Geometry (Box, Point(..), Units, fromInt, maxCorner, minCorner)
import Domain.Geometry as Geometry
import Domain.Primitive (directionOfSlope)
import Domain.Slope (Slope, allSlopes, dimensions)
import Features.Layout.TextBox
  ( TextSize
  , slantedTextBoxWith
  , slantedTextPolygonWith
  )
import Format.Svg.Number (formatDegrees)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Generators (at)
import Test.QuickCheck (Result, (===))
import Test.QuickCheck.Gen (Gen, chooseInt)
import Test.Sampled (SampledGroup, defaultSizes, property)

slopeTextProperties ∷ SampledGroup
slopeTextProperties =
  { path: [ "slanted text for each allowed slope" ]
  , checks:
      [ property defaultSizes "has the exact four corners in order"
          (checkPolygon <$> genLabel)
      , property defaultSizes "bounds hold exact corners and rotated ink"
          (checkBounds <$> genLabel)
      ]
  }

type Label = { size ∷ TextSize, start ∷ Point }

genLabel ∷ Gen Label
genLabel = label <$> advance <*> height <*> height <*> position <*> position
  where
  advance = chooseInt 100000 1000000
  height = chooseInt 1 100000
  position = chooseInt (-1000) 1000
  label width ascent descent x y =
    { size:
        { advance: fromInt width
        , ascent: fromInt ascent
        , descent: fromInt descent
        }
    , start: at x y
    }

checkPolygon ∷ Label → Result
checkPolygon label = map actual allSlopes === map expected allSlopes
  where
  actual slope =
    slantedTextPolygonWith (scaleFor slope) slope label.size label.start
  expected slope = exactCorners slope label

checkBounds ∷ Label → Result
checkBounds label = map containsBoth allSlopes === map (const true) allSlopes
  where
  containsBoth slope = exactInside slope box label && printedInside slope box
    label
    where
    box = slantedTextBoxWith slope label.size label.start

exactInside ∷ Slope → Box → Label → Boolean
exactInside slope box label = Array.all contained (exactCorners slope label)
  where
  Point least = minCorner box
  Point greatest = maxCorner box
  scaled units = BigInt.fromInt (scaleFor slope) * Geometry.toBigInt units
  contained point = scaled least.x <= point.x && point.x <= scaled greatest.x
    && scaled least.y <= point.y
    && point.y <= scaled greatest.y

printedInside ∷ Slope → Box → Label → Boolean
printedInside slope box { size, start: Point origin } =
  case fromString (formatDegrees (directionOfSlope slope)) of
    Nothing → false
    Just degrees → Array.all contained (printedCorners degrees)
  where
  Point least = minCorner box
  Point greatest = maxCorner box
  contained point = asNumber least.x <= point.x
    && point.x <= asNumber greatest.x
    && asNumber least.y <= point.y
    && point.y <= asNumber greatest.y
  printedCorners degrees = map (rotate degrees) (sides size)
  rotate degrees corner =
    { x: asNumber origin.x + along * cos angle - across * sin angle
    , y: asNumber origin.y + along * sin angle + across * cos angle
    }
    where
    along = asNumber corner.along
    across = asNumber corner.across
    angle = degrees * pi / 180.0

exactCorners ∷ Slope → Label → Array { x ∷ BigInt, y ∷ BigInt }
exactCorners slope { size, start: Point origin } = map rotate (sides size)
  where
  { run, fall } = dimensions slope
  scaled value = BigInt.fromInt (scaleFor slope) * Geometry.toBigInt value
  rotate corner =
    { x: scaled origin.x + product run corner.along - product fall corner.across
    , y: scaled origin.y + product fall corner.along + product run corner.across
    }
  product component value = BigInt.fromInt (2 * component)
    * Geometry.toBigInt value

sides ∷ TextSize → Array { along ∷ Units, across ∷ Units }
sides size =
  [ { along: mempty, across: above }
  , { along: size.advance, across: above }
  , { along: size.advance, across: size.descent }
  , { along: mempty, across: size.descent }
  ]
  where
  above = Geometry.negateUnits size.ascent

scaleFor ∷ Slope → Int
scaleFor slope = 2 * (dimensions slope).length

asNumber ∷ Units → Number
asNumber = BigInt.toNumber <<< Geometry.toBigInt
