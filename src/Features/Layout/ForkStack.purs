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
-- | - the last lies a whole number of arm steps below the first, an
-- |   even number for a closing fork (G2e1 ruling 7). The search uses
-- |   that same step. Inner lines can be off the lattice.
-- | - the last lies at least two lattice steps below the first, so that
-- |   the apex, halfway between them rounded down onto the lattice, lies
-- |   at least one step from each, and both outer lines have an arm to
-- |   draw (ruling 4: only the first and the last have arms; review round
-- |   1, F2).
-- |
-- | - each lies no higher than the least offset given for it, 0 unless
-- |   the fork is measured where it is drawn and has been stacked before
-- |   (`Features.Layout.ForkHeights`, P2-T04b review round 4, F2).
-- |
-- | - each lies deep enough that no shape of it meets a ray of one above,
-- |   nor a shape above one of its rays, by an em / 16 (P3-T02a ruling 3;
-- |   review 1, F1 and F2): the first depth these allow that clears,
-- |   tried in turn in its steps (`Domain.ReserveBelow`). Phase 2's
-- |   conjuncts have no rays, and stack as before (`stackedOffsets`).
-- |
-- | Each conjunct sits at the least offset these allow. No minimality is
-- | claimed beyond them.
module Features.Layout.ForkStack
  ( Stacked
  , StackedClear
  , stackedOffsets
  , stackedClear
  , stackedClosing
  , onLattice
  , latticeStep
  , apexDepth
  , lineHeights
  ) where

import Prelude

import Domain.Slope (forkDimensions)

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.FoldableWithIndex (foldlWithIndex)
import Data.Semigroup.Foldable (fold1)
import Data.Maybe (fromMaybe)
import Domain.Extent (Extent, fitBelow, merge, noExtent, shiftExtent)
import Domain.Geometry
  ( Units
  , divideRoundingDown
  , divideRoundingUp
  , fromInt
  , negateUnits
  , times
  )
import Domain.ReserveBelow
  ( Piece
  , Step
  , droppedClear
  , nothingReserved
  , unitStep
  )
import Domain.ReserveBelow as ReserveBelow

-- | A conjunct to stack: its extent in columns, its strip included, the
-- | least distance the next line must lie below its own, and the least
-- | offset it may take.
type Stacked = { columns ∷ Extent, room ∷ Units, least ∷ Units }

-- | A conjunct to stack, with what it draws, its strip included, and
-- | what it reserves, its line at y = 0.
type StackedClear =
  { columns ∷ Extent, room ∷ Units, least ∷ Units, reserved ∷ Piece }

-- | The stack so far: the merge of the conjuncts above, the floor the
-- | last leaves, each offset, and what each draws and reserves.
type Stack =
  { above ∷ Extent
  , floor ∷ Units
  , offsets ∷ Array Units
  , reserved ∷ Array ReserveBelow.Stacked
  }

-- | The vertical lattice for whole points along a fork arm.
latticeStep ∷ Int
latticeStep = forkDimensions.fall

-- | The least depth of the last line below the first: two lattice steps,
-- | one above the apex and one below it.
leastDepth ∷ Units
leastDepth = fromInt (2 * latticeStep)

-- | A lattice step as a step of the search: `latticeStep` units.
latticeStepping ∷ Step
latticeStepping = fold1 (NonEmptyArray.replicate latticeStep unitStep)

-- | Each conjunct's offset below the first, the first's 0, with the gap
-- | given between each and everything above it.
stackedOffsets ∷ Units → Array Stacked → Array Units
stackedOffsets gap conjuncts = stackedClear gap (map unreserved conjuncts)
  where
  unreserved conjunct =
    { columns: conjunct.columns
    , room: conjunct.room
    , least: conjunct.least
    , reserved: nothingReserved
    }

-- | Each conjunct's offset below the first, the first's 0, with the gap
-- | given between each and everything above it, and between the rays of
-- | each and the shapes of the others.
stackedClear ∷ Units → Array StackedClear → Array Units
stackedClear = stackedWith false

-- | G2e1 ruling 7: the last line of a closing fork lies an even
-- | number of lattice steps below the first, including the ray search.
stackedClosing ∷ Units → Array StackedClear → Array Units
stackedClosing = stackedWith true

-- | How far below the first line the apex stands, given the conjuncts'
-- | offsets below the first: halfway to the last, rounded down onto the
-- | lattice.
apexDepth ∷ Array Units → Units
apexDepth offsets = times latticeStep
  (divideRoundingDown depth (2 * latticeStep))
  where
  depth = fromMaybe (fromInt 0) (Array.last offsets)

-- | Each conjunct's line's height from the apex, given the conjuncts'
-- | offsets below the first.
lineHeights ∷ Array Units → Array Units
lineHeights offsets = map (_ <> negateUnits (apexDepth offsets)) offsets

-- | The length rounded up to the lattice.
onLattice ∷ Units → Units
onLattice length = times latticeStep (divideRoundingUp length latticeStep)

stackedWith ∷ Boolean → Units → Array StackedClear → Array Units
stackedWith even gap conjuncts =
  (foldlWithIndex (placeNext gap even lastIndex) start conjuncts).offsets
  where
  lastIndex = Array.length conjuncts - 1
  start = { above: noExtent, floor: fromInt 0, offsets: [], reserved: [] }

-- | The next conjunct placed below the merge of all before it, no higher
-- | than the floor the one before leaves, the last on the lattice, and
-- | clear of the rays of all before it, as they of its.
placeNext ∷ Units → Boolean → Int → Int → Stack → StackedClear → Stack
placeNext gap even lastIndex index placed conjunct =
  { above: merge placed.above (shiftExtent offset conjunct.columns)
  , floor: offset <> conjunct.room
  , offsets: Array.snoc placed.offsets offset
  , reserved: Array.snoc placed.reserved
      { piece: conjunct.reserved, depth: offset }
  }
  where
  fitted = fitBelow gap placed.floor placed.above conjunct.columns
  offset = droppedClear { gap, step: stepAt index } placed.reserved
    conjunct.reserved
    (stackedAt index)
  stackedAt at
    | at == 0 = conjunct.least
    | at == lastIndex = lastDepth even fitted conjunct.least
    | otherwise = max fitted conjunct.least
  stepAt at
    | at == lastIndex = closingStep even
    | otherwise = unitStep

closingStep ∷ Boolean → Step
closingStep even = if even then doubled else latticeStepping
  where
  doubled = latticeStepping <> latticeStepping

lastDepth ∷ Boolean → Units → Units → Units
lastDepth even fitted floor =
  if even then max leastDepth rounded
  else openingDepth
  where
  step = 2 * latticeStep
  rounded = times step (divideRoundingUp (max fitted floor) step)
  openingDepth = max floor (max leastDepth (onLattice fitted))
