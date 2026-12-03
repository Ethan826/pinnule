-- | The generated properties of exact division, with their sample sizes
-- | (P2-T04e ruling 4).
module Test.Domain.ArithmeticProperties (arithmeticProperties) where

import Prelude

import Domain.Geometry
  ( Units
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , times
  )
import Test.Generators (genUnits)
import Test.QuickCheck (Result, (<?>))
import Test.QuickCheck.Gen (Gen, chooseInt)
import Test.Sampled (SampledGroup, defaultSizes, property)

arithmeticProperties ∷ SampledGroup
arithmeticProperties =
  { path: [ "Domain.Geometry arithmetic" ]
  , checks:
      [ property defaultSizes
          "rounds up to the least multiple at or above, at any size"
          (roundsUp <$> genUnits <*> genDivisor)
      , property defaultSizes
          "rounds down to the greatest multiple at or below, at any size"
          (roundsDown <$> genUnits <*> genDivisor)
      ]
  }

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
