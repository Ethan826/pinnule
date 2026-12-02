-- | How far below the first a fork's conjunct lines stand (the design's
-- | "Fork", P2-T04 ruling 4): Kennedy's fit on the transposed axis
-- | ("Drawing Trees", 1996) against the accumulated extent of the
-- | conjuncts above (`Domain.Extent`, `fitBelow`), adapted with the
-- | design's constraints:
-- |
-- | - each conjunct's extent is taken in columns of the band height and
-- |   includes its line reserved as a strip to the fork's common edges,
-- |   so that every conjunct occupies every column at its line's height
-- |   and no line extended to its arm or joiner crosses another conjunct;
-- | - each lies an em / 16 below everything above it, the hair text
-- |   keeps from a stroke (T04b ruling 1);
-- | - each lies no higher than the one before, and further below it than
-- |   the room the joiner's label in the gap between them needs (the
-- |   ordering floor);
-- | - the last lies a multiple of 4 units below the first, so that both
-- |   outer lines lie on the 4-unit lattice relative to the apex, which a
-- |   3:4 arm between whole points needs; inner lines are not held to it;
-- | - the last lies at least two lattice steps below the first, so that
-- |   the apex, halfway between them rounded down onto the lattice, lies
-- |   at least one step from each, and both outer lines have an arm to
-- |   draw (ruling 4: only the first and the last have arms; review round
-- |   1, F2).
-- |
-- | Each conjunct sits at the least offset these allow. No minimality is
-- | claimed beyond them.
module Features.Layout.ForkStack
  ( Stacked
  , stackedOffsets
  , onLattice
  , latticeStep
  ) where

import Prelude

import Data.Array as Array
import Data.FoldableWithIndex (foldlWithIndex)
import Domain.Extent (Extent, fitBelow, merge, noExtent, shiftExtent)
import Domain.Geometry (Units, divideRoundingUp, fromInt, times)
import Features.Layout.TextBox (slopeFall)

-- | A conjunct to stack: its extent in columns, its strip included, and
-- | the least distance the next line must lie below its own.
type Stacked = { columns ∷ Extent, room ∷ Units }

-- | The lattice an outer line's height above or below the apex keeps: a
-- | step of (3, 4) drops 4 units.
latticeStep ∷ Int
latticeStep = slopeFall

-- | The least depth of the last line below the first: two lattice steps,
-- | one above the apex and one below it.
leastDepth ∷ Units
leastDepth = fromInt (2 * latticeStep)

-- | Each conjunct's offset below the first, the first's 0, with the gap
-- | given between each and everything above it.
stackedOffsets ∷ Units → Array Stacked → Array Units
stackedOffsets gap conjuncts =
  (foldlWithIndex (placeNext gap lastIndex) start conjuncts).offsets
  where
  lastIndex = Array.length conjuncts - 1
  start = { above: noExtent, floor: fromInt 0, offsets: [] }

-- | The length rounded up to the lattice.
onLattice ∷ Units → Units
onLattice length = times latticeStep (divideRoundingUp length latticeStep)

-- | The next conjunct placed below the merge of all before it, no higher
-- | than the floor the one before leaves, the last on the lattice.
placeNext
  ∷ Units
  → Int
  → Int
  → { above ∷ Extent, floor ∷ Units, offsets ∷ Array Units }
  → Stacked
  → { above ∷ Extent, floor ∷ Units, offsets ∷ Array Units }
placeNext gap lastIndex index placed conjunct =
  { above: merge placed.above (shiftExtent offset conjunct.columns)
  , floor: offset <> conjunct.room
  , offsets: Array.snoc placed.offsets offset
  }
  where
  fitted = fitBelow gap placed.floor placed.above conjunct.columns
  offset
    | index == 0 = fromInt 0
    | index == lastIndex = max (onLattice fitted) leastDepth
    | otherwise = fitted
