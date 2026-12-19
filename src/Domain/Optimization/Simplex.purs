-- | Dantzig, Linear Programming and Extensions (1963): simplex on the
-- | dual of a minimization program
-- | with nonnegative variables and costs. The dual starts at its origin
-- | even when the primal rows contain signed coefficients and bounds.
-- | Exact fractions replace real arithmetic. Bland's rule (1977,
-- | "New finite pivoting rules for the simplex method") chooses the
-- | lowest-index entering column and breaks ratio ties by basic index.
module Domain.Optimization.Simplex
  ( LinearRow
  , RationalRow
  , Solution
  , Tableau
  , Iteration(..)
  , prepare
  , prepareRational
  , step
  , relax
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (minimumBy)
import Data.Maybe (Maybe(..), maybe)
import Data.Traversable (traverse)
import Domain.Optimization.Rational (Rational, quotient, whole)
import JS.BigInt (BigInt)

type LinearRow = { coefficients ∷ Array BigInt, bound ∷ BigInt }
type RationalRow = { coefficients ∷ Array Rational, bound ∷ Rational }

type Solution = { values ∷ Array Rational, pivots ∷ Int }

type Equation =
  { basic ∷ Int, entries ∷ Array Rational, right ∷ Rational }

newtype Tableau = Tableau
  { rows ∷ Array Equation
  , objective ∷ Equation
  , constraints ∷ Int
  , pivots ∷ Int
  }

type Leaving = { equation ∷ Equation, ratio ∷ Rational }

data Iteration = Optimal Solution | Unbounded | Advance Tableau

-- | Minimize costs · x subject to Ax >= b, x >= 0. A dual with no
-- | finite maximum certifies that the primal is infeasible.
relax ∷ Array BigInt → Array LinearRow → Maybe Solution
relax costs rows = prepare costs rows >>= optimize

-- | A feasible dual tableau at the origin, or a malformed program.
prepare ∷ Array BigInt → Array LinearRow → Maybe Tableau
prepare costs rows = prepareRational (map whole costs) (map rationalRow rows)
  where
  rationalRow row =
    { coefficients: map whole row.coefficients, bound: whole row.bound }

-- | The same dual at its origin with rational coefficients, including
-- | the unscaled fractions of Beale's cycling example.
prepareRational ∷ Array Rational → Array RationalRow → Maybe Tableau
prepareRational costs rows =
  if invalid then Nothing else Just (initial costs rows)
  where
  invalid = Array.any (_ < zero) costs || Array.any wrongSize rows
  wrongSize row = Array.length row.coefficients /= Array.length costs

-- | One Bland pivot or the completed result. The state remains private,
-- | so all tableaux come from the feasible origin and earlier pivots.
step ∷ Tableau → Iteration
step tableau@(Tableau current) = maybe (Optimal (answer tableau)) advance
  (Array.findIndex (_ < zero) current.objective.entries)
  where
  advance column = maybe Unbounded Advance (pivotAt column tableau)

initial ∷ Array Rational → Array RationalRow → Tableau
initial costs rows = Tableau
  { rows: Array.mapWithIndex equation costs
  , objective:
      { basic: Array.length rows + Array.length costs
      , entries: map (negate <<< _.bound) rows
          <> map (const zero) costs
      , right: zero
      }
  , constraints: Array.length rows
  , pivots: 0
  }
  where
  equation index cost =
    { basic: Array.length rows + index
    , entries: Array.mapMaybe (coefficient index) rows
        <> Array.mapWithIndex (slack index) costs
    , right: cost
    }
  coefficient index row = Array.index row.coefficients index
  slack index column _ = if column == index then one else zero

-- | Continue until every reduced cost is nonnegative. The objective's
-- | slack columns then give the primal variables by duality.
optimize ∷ Tableau → Maybe Solution
optimize tableau = case step tableau of
  Optimal solution → Just solution
  Unbounded → Nothing
  Advance next → optimize next

answer ∷ Tableau → Solution
answer (Tableau tableau) =
  { values: Array.drop tableau.constraints tableau.objective.entries
  , pivots: tableau.pivots
  }

pivotAt ∷ Int → Tableau → Maybe Tableau
pivotAt column (Tableau tableau) = do
  leaving ← minimumBy leavingOrder
    (Array.mapMaybe (candidate column) tableau.rows)
  pivot ← normalized column leaving.equation
  rows ← traverse (replaced column leaving.equation.basic pivot) tableau.rows
  objective ← eliminated column pivot tableau.objective
  pure
    ( Tableau
        ( tableau
            { rows = rows, objective = objective, pivots = tableau.pivots + 1 }
        )
    )

candidate ∷ Int → Equation → Maybe Leaving
candidate column equation = do
  entry ← Array.index equation.entries column
  if entry > zero then withRatio entry else Nothing
  where
  withRatio entry = toLeaving <$> quotient equation.right entry
  toLeaving ratio = { equation, ratio }

leavingOrder ∷ Leaving → Leaving → Ordering
leavingOrder left right = compare left.ratio right.ratio
  <> compare left.equation.basic right.equation.basic

normalized ∷ Int → Equation → Maybe Equation
normalized column equation = do
  entry ← Array.index equation.entries column
  inverse ← quotient one entry
  pure
    { basic: column
    , entries: map (inverse * _) equation.entries
    , right: inverse * equation.right
    }

replaced ∷ Int → Int → Equation → Equation → Maybe Equation
replaced column leaving pivot equation
  | equation.basic == leaving = Just pivot
  | otherwise = eliminated column pivot equation

eliminated ∷ Int → Equation → Equation → Maybe Equation
eliminated column pivot equation = do
  factor ← Array.index equation.entries column
  pure (subtractRow factor pivot equation)

subtractRow ∷ Rational → Equation → Equation → Equation
subtractRow factor pivot equation = equation
  { entries = Array.zipWith subtractEntry equation.entries pivot.entries
  , right = subtractEntry equation.right pivot.right
  }
  where
  subtractEntry original basis = original - factor * basis
