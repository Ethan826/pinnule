module Test.Domain.Arithmetic (arithmeticSpec) where

import Prelude

import Domain.Geometry
  ( divideRoundingDown
  , divideRoundingUp
  , fromInt
  , times
  )
import Test.Domain.ArithmeticProperties (arithmeticProperties)
import Test.Generators (pastDoublePrecision)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Tier.FastSampled (smallChecks)

arithmeticSpec ∷ Spec Unit
arithmeticSpec = describe "Domain.Geometry arithmetic" do
  it "multiplies by a count exactly" do
    times 4 (fromInt 1296) `shouldEqual` fromInt 5184
    times (-3) (fromInt 7) `shouldEqual` fromInt (-21)
    times 0 pastDoublePrecision `shouldEqual` fromInt 0
    times 2 pastDoublePrecision
      `shouldEqual` (pastDoublePrecision <> pastDoublePrecision)
  it "divides rounding up" do
    divideRoundingUp (fromInt 6480) 5 `shouldEqual` fromInt 1296
    divideRoundingUp (fromInt 6481) 5 `shouldEqual` fromInt 1297
    divideRoundingUp (fromInt (-1)) 5 `shouldEqual` fromInt 0
    divideRoundingUp (fromInt (-5)) 5 `shouldEqual` fromInt (-1)
  it "divides rounding down" do
    divideRoundingDown (fromInt 6484) 5 `shouldEqual` fromInt 1296
    divideRoundingDown (fromInt (-1)) 5 `shouldEqual` fromInt (-1)
    divideRoundingDown (fromInt (-6)) 5 `shouldEqual` fromInt (-2)
  it "gives zero for a divisor of zero, as div does" do
    divideRoundingUp (fromInt 7) 0 `shouldEqual` fromInt 0
    divideRoundingDown (fromInt 7) 0 `shouldEqual` fromInt 0
  smallChecks arithmeticProperties
