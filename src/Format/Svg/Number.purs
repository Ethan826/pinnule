-- | Numbers as SVG prints them. Lengths print exactly from units; an
-- | angle comes from `atan2`, the one inexact step in serialization.
module Format.Svg.Number (formatUnits, formatDegrees) where

import Prelude

import Data.Int (toNumber)
import Data.Number (atan2, pi)
import Data.Number.Format (fixed, toStringWith)
import Data.Ord (abs)
import Domain.Geometry (Units, toBigInt)
import Domain.Primitive (Direction, directionX, directionY)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

unitsPerUserUnit ∷ BigInt
unitsPerUserUnit = BigInt.fromInt 1000

-- | Below these counts, the fractional part needs leading zeroes.
tenThousandths ∷ BigInt
tenThousandths = BigInt.fromInt 10

hundredThousandths ∷ BigInt
hundredThousandths = BigInt.fromInt 100

-- | Decimal places for an angle.
angleDecimals ∷ Int
angleDecimals = 2

halfTurnDegrees ∷ Number
halfTurnDegrees = 180.0

-- | Units as SVG user units, exactly, with three decimals. `fromInt 1234`
-- | prints as `1.234` and `fromInt (-5)` as `-0.005`.
formatUnits ∷ Units → String
formatUnits units = sign <> BigInt.toString whole <> "." <> padded
  where
  count = toBigInt units
  magnitude = abs count
  whole = magnitude / unitsPerUserUnit
  fraction = magnitude `mod` unitsPerUserUnit
  sign = if count < zero then "-" else ""
  padded = leadingZeroes fraction <> BigInt.toString fraction

-- | The angle of a direction in degrees, clockwise from the x axis since y
-- | points down, from `atan2 dy dx`, with two decimals.
formatDegrees ∷ Direction → String
formatDegrees direction = toStringWith (fixed angleDecimals) degrees
  where
  radians = atan2 (component (directionY direction))
    (component (directionX direction))
  degrees = radians * halfTurnDegrees / pi

-- | A direction component as a number, with a negative zero made positive:
-- | the two zeros are equal as `Int`s, but `atan2` tells them apart, which
-- | would print a leftward label as -180 degrees instead of 180.
component ∷ Int → Number
component count = toNumber (if count == 0 then 0 else count)

leadingZeroes ∷ BigInt → String
leadingZeroes fraction
  | fraction < tenThousandths = "00"
  | fraction < hundredThousandths = "0"
  | otherwise = ""
