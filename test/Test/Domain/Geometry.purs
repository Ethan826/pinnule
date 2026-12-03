module Test.Domain.Geometry (geometrySpec) where

import Prelude

import Domain.Geometry
  ( Offset(..)
  , boxHeight
  , boxOf
  , boxWidth
  , fromInt
  , grow
  , maxCorner
  , minCorner
  , negateUnits
  , offsetBetween
  , toBigInt
  )
import Test.Domain.GeometryProperties
  ( boxProperties
  , doublePrecisionLimit
  , pointProperties
  , unitsProperties
  )
import Test.Generators (at, pastDoublePrecision)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Tier.FastSampled (smallChecks)

geometrySpec ∷ Spec Unit
geometrySpec = describe "Domain.Geometry" do
  unitsSpec
  pointSpec
  boxSpec

unitsSpec ∷ Spec Unit
unitsSpec = describe "Units" do
  it "builds 2^53 + 1 units exactly" do
    toBigInt pastDoublePrecision `shouldEqual` doublePrecisionLimit
  it "adds exactly past 2^53" do
    (pastDoublePrecision <> negateUnits (fromInt 1) <> fromInt 1)
      `shouldEqual` pastDoublePrecision
    (pastDoublePrecision == pastDoublePrecision <> fromInt 1)
      `shouldEqual` false
  smallChecks unitsProperties

pointSpec ∷ Spec Unit
pointSpec = describe "Point and Offset" do
  it "an offset points from the first point to the second" do
    offsetBetween (at 1 2) (at 4 0)
      `shouldEqual` Offset { x: fromInt 3, y: fromInt (-2) }
  smallChecks pointProperties

boxSpec ∷ Spec Unit
boxSpec = describe "Box" do
  it "orders its corners whatever order they arrive in" do
    minCorner (boxOf (at 10 0) (at 0 20)) `shouldEqual` at 0 0
    maxCorner (boxOf (at 10 0) (at 0 20)) `shouldEqual` at 10 20
  it "is the smallest box holding both" do
    (boxOf (at 0 0) (at 1 1) <> boxOf (at 5 (-3)) (at 6 (-2)))
      `shouldEqual` boxOf (at 0 (-3)) (at 6 1)
  it "grows outward by a positive amount on every side" do
    grow (fromInt 3) (boxOf (at 0 0) (at 10 20))
      `shouldEqual` boxOf (at (-3) (-3)) (at 13 23)
  it "shrinks inward by a negative amount on every side" do
    grow (fromInt (-2)) (boxOf (at 0 0) (at 10 20))
      `shouldEqual` boxOf (at 2 2) (at 8 18)
  it "has the width and height of its corners' spans" do
    boxWidth (boxOf (at 10 (-5)) (at 0 20)) `shouldEqual` fromInt 10
    boxHeight (boxOf (at 10 (-5)) (at 0 20)) `shouldEqual` fromInt 25
  smallChecks boxProperties
