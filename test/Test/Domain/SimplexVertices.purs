-- | Independent two-variable rational vertex enumeration. Each active
-- | pair is solved by Cramer's rule; no tableau or pivot is shared.
module Test.Domain.SimplexVertices (simplexVertices) where

import Prelude

import Data.Array as Array
import Data.Foldable (minimum, sum)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Domain.Optimization.Rational (Rational, ratio, whole)
import Domain.Optimization.Simplex (LinearRow, relax)
import Effect.Class (liftEffect)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.QuickCheck (Result, (===))
import Test.QuickCheck.Gen (Gen, chooseInt, vectorOf)
import Test.QuickCheck.Laws.Data.Ord (checkOrdGen)
import Test.QuickCheck.Laws.Data.Ring (checkRingGen)
import Test.QuickCheck.Laws.Data.Semiring (checkSemiringGen)
import Test.Sampled (SampledGroup, property, defaultSizes, laws)

type Inequality = { first ∷ BigInt, last ∷ BigInt, bound ∷ BigInt }
type Vertex = { first ∷ Rational, last ∷ Rational }

simplexVertices ∷ SampledGroup
simplexVertices =
  { path: [ "Exact dual simplex" ]
  , checks:
      [ laws "uses lawful exact rational arithmetic" do
          liftEffect (checkOrdGen fraction)
          liftEffect (checkSemiringGen fraction)
          liftEffect (checkRingGen fraction)
      , property defaultSizes "agrees with rational vertices"
          (agrees <$> program)
      ]
  }

fraction ∷ Gen Rational
fraction = do
  numerator ← chooseInt (-100) 100
  denominator ← chooseInt 1 100
  pure (fromMaybe zero (ratio (big numerator) (big denominator)))

agrees ∷ Array Inequality → Result
agrees rows = { actual, feasible } === { actual: expected, feasible: true }
  where
  expected = minimum (map objective (vertices rows))
  result = relax [ one, one ] (map linear rows)
  actual = map (sum <<< _.values) result
  feasible = maybe (expected == Nothing) (validVertex <<< _.values) result
  validVertex values = case values of
    [ first, last ] → clears first last
    _ → false
  clears first last = first >= zero && last >= zero &&
    Array.all (satisfies { first, last }) rows

linear ∷ Inequality → LinearRow
linear inequality =
  { coefficients: [ inequality.first, inequality.last ]
  , bound: inequality.bound
  }

objective ∷ Vertex → Rational
objective vertex = vertex.first + vertex.last

vertices ∷ Array Inequality → Array Vertex
vertices rows = Array.filter feasible (Array.catMaybes candidates)
  where
  allRows = rows <> [ row 1 0 0, row 0 1 0 ]
  candidates = do
    first ← allRows
    last ← allRows
    pure (intersection first last)
  feasible vertex = Array.all (satisfies vertex) allRows

satisfies ∷ Vertex → Inequality → Boolean
satisfies vertex inequality =
  whole inequality.first * vertex.first +
    whole inequality.last * vertex.last >= whole inequality.bound

intersection ∷ Inequality → Inequality → Maybe Vertex
intersection first last = ado
  across ← ratio (first.bound * last.last - last.bound * first.last)
    determinant
  down ← ratio (first.first * last.bound - last.first * first.bound)
    determinant
  in { first: across, last: down }
  where
  determinant = first.first * last.last - last.first * first.last

program ∷ Gen (Array Inequality)
program = do
  rows ← vectorOf 4 generated
  -- Signed centering pair, including a negative right-hand side.
  span ← chooseInt 0 5
  pure (rows <> [ row 1 (-2) span, row (-1) 2 (-span - 1) ])

generated ∷ Gen Inequality
generated = row <$> chooseInt (-3) 5 <*> chooseInt (-3) 5
  <*> chooseInt (-5) 10

row ∷ Int → Int → Int → Inequality
row first last bound = { first: big first, last: big last, bound: big bound }

big ∷ Int → BigInt
big = BigInt.fromInt
