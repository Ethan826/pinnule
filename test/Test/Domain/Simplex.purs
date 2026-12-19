module Test.Domain.Simplex (simplexSpec) where

import Prelude

import Data.Maybe (Maybe(..))
import Data.Traversable (sequence)
import Domain.Optimization.Rational (whole, ratio)
import Domain.Optimization.Simplex
  ( Iteration(..)
  , LinearRow
  , RationalRow
  , Solution
  , Tableau
  , prepareRational
  , relax
  , step
  )
import JS.BigInt as BigInt
import JS.BigInt (BigInt)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual, shouldSatisfy)

simplexSpec ∷ Spec Unit
simplexSpec = describe "Exact dual simplex" do
  it "reads the primal solution from the dual slack columns" $ deferred \_ → do
    -- 2x + y >= 5 and x + 2y >= 5 meet at (5/3, 5/3).
    map _.values
      ( relax (integers [ 1, 1 ])
          [ row [ 2, 1 ] 5, row [ 1, 2 ] 5 ]
      )
      `shouldEqual`
        ( sequence
            [ ratio (BigInt.fromInt 5)
                (BigInt.fromInt 3)
            , ratio (BigInt.fromInt 5) (BigInt.fromInt 3)
            ]
        )
  it "drops an infeasible branch with a negative right-hand side" $ deferred
    \_ → do
      relax (integers [ 1 ]) [ row [ 1 ] 3, row [ -1 ] (-2) ]
        `shouldEqual` Nothing
  it "handles the signed centering pair" $ deferred \_ → do
    map _.values
      ( relax (integers [ 1, 1 ])
          [ row [ 1, 0 ] 9, row [ 1, -2 ] 2, row [ -1, 2 ] (-3) ]
      )
      `shouldEqual` Just (map (whole <<< BigInt.fromInt) [ 9, 3 ])
  it "ends on Beale's cycling example under Bland's rule" $ deferred \_ → do
    -- Beale's original coefficients, including the halves. Scaling the
    -- first two rows changes the slack columns' reduced costs and can
    -- let the largest-coefficient rule escape the cycle.
    let
      answer =
        do
          rows ← sequence
            [ halfRow [ 1, 1, 2 ] 10
            , halfRow [ -11, -3, 0 ] (-57)
            , halfRow [ -5, -1, 0 ] (-9)
            , halfRow [ 18, 2, 0 ] (-24)
            ]
          tableau ← prepareRational (map whole (integers [ 0, 0, 1 ])) rows
          within 8 tableau
    map _.values answer `shouldEqual` Just
      ( map (whole <<< BigInt.fromInt)
          [ 0, 18, 1 ]
      )
    map _.pivots answer `shouldSatisfy` (_ <= Just 8)

-- | No call to an unbounded solve: the largest-coefficient mutant
-- | cycles on this example. The ninth pivot is a failing result.
within ∷ Int → Tableau → Maybe Solution
within remaining tableau = case step tableau of
  Optimal answer → Just answer
  Unbounded → Nothing
  Advance next → continue next
  where
  continue next
    | remaining > 0 = within afterPivot next
    | otherwise = Nothing
  afterPivot = remaining - 1

row ∷ Array Int → Int → LinearRow
row coefficients bound =
  { coefficients: integers coefficients, bound: BigInt.fromInt bound }

integers ∷ Array Int → Array BigInt
integers = map BigInt.fromInt

halfRow ∷ Array Int → Int → Maybe RationalRow
halfRow numerators bound = ado
  coefficients ← sequence
    (map (flip ratio (BigInt.fromInt 2)) (integers numerators))
  in { coefficients, bound: whole (BigInt.fromInt bound) }
