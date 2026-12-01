module Test.Domain.Arithmetic (arithmeticSpec) where

import Prelude

import Domain.Geometry
  ( Units
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , times
  )
import Effect.Class (liftEffect)
import Test.Generators (genUnits, pastDoublePrecision)
import Test.QuickCheck (Result, quickCheckGen, (<?>))
import Test.QuickCheck.Gen (Gen, chooseInt)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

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
  it "rounds up to the least multiple at or above, at any size" do
    liftEffect (quickCheckGen (roundsUp <$> genUnits <*> genDivisor))
  it "rounds down to the greatest multiple at or below, at any size" do
    liftEffect (quickCheckGen (roundsDown <$> genUnits <*> genDivisor))

genDivisor ∷ Gen Int
genDivisor = chooseInt 1 100000

-- | d × (q − 1) < n ≤ d × q for q the rounded-up quotient.
roundsUp ∷ Units → Int → Result
roundsUp count divisor = (below < count && count <= covering)
  <?> show { count, divisor, quotient }
  where
  quotient = divideRoundingUp count divisor
  covering = times divisor quotient
  below = times divisor (quotient <> fromInt (-1))

-- | d × q ≤ n < d × (q + 1) for q the rounded-down quotient.
roundsDown ∷ Units → Int → Result
roundsDown count divisor = (covered <= count && count < above)
  <?> show { count, divisor, quotient }
  where
  quotient = divideRoundingDown count divisor
  covered = times divisor quotient
  above = times divisor (quotient <> fromInt 1)
