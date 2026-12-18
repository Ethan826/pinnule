-- | The independent overlap oracle's exact lengths in the print slopes.
module Test.OverlapDirections (exactLength) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

type Vertex = { x ∷ BigInt, y ∷ BigInt }

exactLength ∷ Vertex → Maybe BigInt
exactLength vector
  | vector.x == zero && vector.y == zero = Nothing
  | vector.x == zero = absoluteLength vector.y
  | vector.y == zero = absoluteLength vector.x
  | otherwise = slopedLength vector

slopedLength ∷ Vertex → Maybe BigInt
slopedLength vector = Array.head
  (Array.mapMaybe (lengthAlong vector) directions)

absoluteLength ∷ BigInt → Maybe BigInt
absoluteLength length = Just (abs length)

directions ∷ Array { x ∷ BigInt, y ∷ BigInt, length ∷ BigInt }
directions = Array.concatMap withPerpendicular
  [ direction 3 4 5
  , direction 33 56 65
  , direction 48 55 73
  , direction 20 21 29
  ]
  where
  direction x y length =
    { x: BigInt.fromInt x, y: BigInt.fromInt y, length: BigInt.fromInt length }
  withPerpendicular slope = [ slope, slope { x = slope.y, y = slope.x } ]

lengthAlong
  ∷ Vertex → { x ∷ BigInt, y ∷ BigInt, length ∷ BigInt } → Maybe BigInt
lengthAlong vector direction = withOffsets (abs vector.x) (abs vector.y)
  where
  withOffsets run fall
    | run * direction.y == fall * direction.x = projectedLength run
    | otherwise = Nothing
  projectedLength run = Just (direction.length * run / direction.x)

abs ∷ BigInt → BigInt
abs value = if value < zero then negate value else value
