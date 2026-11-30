-- | Generators for the geometry types. Units reach well past 2^53, so a
-- | representation through `Int` or `Number` fails the law tests.
module Test.Generators
  ( genUnits
  , genPoint
  , genOffset
  , genBox
  , pastDoublePrecision
  , at
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Monoid (power)
import Domain.Geometry (Box, Offset(..), Point(..), Units, boxOf, fromInt)
import Test.QuickCheck.Gen (Gen, chooseInt, oneOf)

-- | Small values, values near the `Int` limits, and sums of products that
-- | reach about 2^62.
genUnits ∷ Gen Units
genUnits = oneOf (NonEmptyArray.cons' small [ wide, large ])
  where
  small = fromInt <$> chooseInt (-1000) 1000
  wide = fromInt <$> chooseInt bottom top
  large = append <$> product <*> product
  product = power <$> wide <*> chooseInt 0 top

genPoint ∷ Gen Point
genPoint = pointOf <$> genUnits <*> genUnits
  where
  pointOf x y = Point { x, y }

genOffset ∷ Gen Offset
genOffset = offsetOf <$> genUnits <*> genUnits
  where
  offsetOf x y = Offset { x, y }

genBox ∷ Gen Box
genBox = boxOf <$> genPoint <*> genPoint

-- | 2^53 + 1 units, the first whole number a `Number` cannot hold.
pastDoublePrecision ∷ Units
pastDoublePrecision = power (fromInt 1073741824) 8388608 <> fromInt 1

-- | A point from whole units.
at ∷ Int → Int → Point
at x y = Point { x: fromInt x, y: fromInt y }
