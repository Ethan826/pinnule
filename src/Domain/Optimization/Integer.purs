-- | Land and Doig (1960), "An Automatic Method of Solving Discrete
-- | Programming Problems": branch and bound over exact relaxations.
-- | G2d ruling 4 prescribes depth-first branching on the first fractional
-- | variable, a feasible seed to bound the box, and sequential solves for
-- | lexicographic objectives. Bounds equal to the incumbent are retained.
module Domain.Optimization.Integer (lexicographic, dot, variable) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldl, sum)
import Data.Maybe (Maybe(..), maybe)
import Domain.Optimization.Rational (Rational, floorOf, whole)
import Domain.Optimization.Simplex (LinearRow, relax)
import JS.BigInt (BigInt)

type Search =
  { costs ∷ Array BigInt
  , nodes ∷ Array (Array LinearRow)
  , best ∷ Array BigInt
  }

-- | Minimize each cost vector in turn, fixing every previous objective
-- | at its minimum. The supplied seed must satisfy the rows; every
-- | variable is confined to the nonnegative box ending at limit.
lexicographic
  ∷ BigInt
  → Array BigInt
  → Array LinearRow
  → Array (Array BigInt)
  → Array BigInt
lexicographic limit seed rows objectives =
  (foldl fixed { rows: rows <> box, best: seed } objectives).best
  where
  box = Array.mapWithIndex bound seed
  bound index _ =
    { coefficients: map negate (variable (Array.length seed) index)
    , bound: negate limit
    }

dot ∷ ∀ a. Semiring a ⇒ Array a → Array a → a
dot left right = sum (Array.zipWith (*) left right)

variable ∷ Int → Int → Array BigInt
variable length index = Array.mapWithIndex at (Array.replicate length unit)
  where
  at position _ = if position == index then one else zero

fixed
  ∷ { rows ∷ Array LinearRow, best ∷ Array BigInt }
  → Array BigInt
  → { rows ∷ Array LinearRow, best ∷ Array BigInt }
fixed previous costs =
  { rows: previous.rows <> equality costs (dot costs best), best }
  where
  best = search { costs, nodes: [ previous.rows ], best: previous.best }

search ∷ Search → Array BigInt
search state = case Array.uncons state.nodes of
  Nothing → state.best
  Just next → search (visited state next.head next.tail)

visited ∷ Search → Array LinearRow → Array (Array LinearRow) → Search
visited state rows remaining = maybe advanced inspect (relax state.costs rows)
  where
  advanced = state { nodes = remaining }
  inspect solution =
    if relaxationCost > incumbentCost then advanced
    else inspectValues advanced rows solution.values
    where
    relaxationCost = dot (map whole state.costs) solution.values
    incumbentCost = whole (dot state.costs state.best)

inspectValues ∷ Search → Array LinearRow → Array Rational → Search
inspectValues state rows values = case Array.findIndex fractional values of
  Nothing → state { best = map floorOf values }
  Just index → branchAt index
  where
  branchAt index = maybe state (branched index) (Array.index values index)
  branched index value = state
    { nodes = branches rows (variable (Array.length values) index) value
        <> state.nodes
    }

fractional ∷ Rational → Boolean
fractional value = whole (floorOf value) /= value

branches ∷ Array LinearRow → Array BigInt → Rational → Array (Array LinearRow)
branches rows coefficients value =
  [ Array.snoc rows
      { coefficients: map negate coefficients
      , bound: negate lower
      }
  , Array.snoc rows { coefficients, bound: lower + one }
  ]
  where
  lower = floorOf value

equality ∷ Array BigInt → BigInt → Array LinearRow
equality coefficients bound =
  [ { coefficients, bound }
  , { coefficients: map negate coefficients, bound: negate bound }
  ]

