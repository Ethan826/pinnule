-- | The first feasible answer for G2d ruling 4. Grow the stretches in
-- | the left-to-right order of the placement procedure: two units of
-- | centered width give one on either side of the content, and a fork
-- | grows at its left or right as needed. Growing any such side never
-- | shrinks a previously established clearance.
module Domain.Optimization.LineSeed (seedFor, Placement) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldM, sum)
import Data.Maybe (Maybe)
import Domain.Optimization.LineCoordinates
  ( Stretch(..)
  , Location(..)
  , Clearance
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

type Placement = { width ∷ BigInt, offset ∷ BigInt }

seedFor
  ∷ Array Stretch
  → Array Clearance
  → Maybe { values ∷ Array BigInt, minimal ∷ Boolean }
seedFor stretches clearances = do
  placed ← foldM (repair stretches) own
    ( Array.sortWith (orderOf <<< _.last)
        clearances
    )
  pure
    { values: Array.concat (Array.zipWith variables stretches placed)
    , minimal: placed == own
    }
  where
  own = map initial stretches

orderOf ∷ Location → Int
orderOf location = case location of
  Boundary index → boundaryOrder index
  Content index → contentOrder index
  where
  boundaryOrder index = 2 * index
  contentOrder index = 2 * index + 1

initial ∷ Stretch → Placement
initial stretch = case stretch of
  Centered shape → centeredAtLeast shape
  Forked fork → forkAtLeast fork

forkAtLeast ∷ { stub ∷ BigInt, right ∷ BigInt, least ∷ BigInt } → Placement
forkAtLeast fork =
  { width: max fork.least (fork.stub + fork.right), offset: fork.stub }

centeredAtLeast ∷ { span ∷ BigInt, least ∷ BigInt } → Placement
centeredAtLeast shape =
  { width, offset: (width - shape.span) / BigInt.fromInt 2 }
  where
  width = max shape.span shape.least

variables ∷ Stretch → Placement → Array BigInt
variables stretch placement = case stretch of
  Centered shape → centeredVariables shape.span placement
  Forked fork → forkVariables fork.stub placement

centeredVariables ∷ BigInt → Placement → Array BigInt
centeredVariables span placement =
  [ placement.offset, placement.width - span - placement.offset ]

forkVariables ∷ BigInt → Placement → Array BigInt
forkVariables stub placement =
  [ placement.offset - stub, placement.width - placement.offset ]

repair ∷ Array Stretch → Array Placement → Clearance → Maybe (Array Placement)
repair stretches placed clearance = do
  first ← position placed clearance.first
  last ← position placed clearance.last
  let missing = max zero (clearance.bound - (last - first))
  if missing == zero then pure placed
  else grow stretches placed clearance missing

position ∷ Array Placement → Location → Maybe BigInt
position placed location = case location of
  Boundary index → boundary index
  Content index → content index
  where
  boundary index = pure (startOf placed index)
  content index = shifted index <$> Array.index placed index
  shifted index stretch = startOf placed index + stretch.offset

startOf ∷ Array Placement → Int → BigInt
startOf placed index = sum (map _.width (Array.take index placed))

grow
  ∷ Array Stretch
  → Array Placement
  → Clearance
  → BigInt
  → Maybe (Array Placement)
grow stretches placed clearance missing = do
  stretch ← Array.index stretches target.index
  Array.modifyAt target.index (increased stretch target.before missing) placed
  where
  target = growAt clearance.first clearance.last

growAt ∷ Location → Location → { index ∷ Int, before ∷ Boolean }
growAt first last = case last of
  Boundary index → beforeBoundary index
  Content index → contentGrowth first index

contentGrowth ∷ Location → Int → { index ∷ Int, before ∷ Boolean }
contentGrowth first index = case first of
  Content earlier | earlier + 1 < index → beforeBoundary index
  _ → { index, before: true }

beforeBoundary ∷ Int → { index ∷ Int, before ∷ Boolean }
beforeBoundary index = { index: index - 1, before: false }

increased ∷ Stretch → Boolean → BigInt → Placement → Placement
increased stretch before missing placement = case stretch of
  Centered _ → growCentered missing placement
  Forked _ → growFork before missing placement

growCentered ∷ BigInt → Placement → Placement
growCentered missing placement =
  { width: placement.width + missing + missing
  , offset: placement.offset + missing
  }

growFork ∷ Boolean → BigInt → Placement → Placement
growFork before missing placement =
  { width: placement.width + missing
  , offset: placement.offset + extra
  }
  where
  extra = if before then missing else zero
