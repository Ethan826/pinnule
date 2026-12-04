-- | Each conjunct of a fork stacks at the least offset its margins allow
-- | (`Features.Layout.ForkStack`; P2-T04 ruling 5; review round 1, F8),
-- | each margin measured directly on the cells, not through `fitBelow`,
-- | over generated stacks whose grammar is stated first:
-- |
-- | - C columns, 1 ≤ C ≤ 3, of height H, 1 ≤ H ≤ 3;
-- | - N conjuncts, 2 ≤ N ≤ 5, each occupying in each column nothing or
-- |   [top, bottom], 0 ≤ top ≤ bottom ≤ H − 1, at least one column, with
-- |   a room of 0 to 3 below it;
-- | - a gap of 1.
-- |
-- | Each conjunct after the first lies the gap below every earlier one in
-- | every column both occupy and no higher than the one before plus that
-- | one's room; the last lies on the 4-unit lattice and at least 8 below
-- | the first. Each one unit higher, the last one lattice step, 4, breaks
-- | one of these. The evidence is bounded by the grammar. Its path is the
-- | describe within `Test.Features.LayoutForkSpacing`'s, where the fast
-- | tier runs it; the slow tier runs it under both.
module Test.Features.LayoutForkStackLeast (layoutForkStackLeast) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (and, foldl)
import Data.Maybe (Maybe(..), fromMaybe, isJust, maybe)
import Data.Tuple (Tuple(..))
import Domain.Extent (Extent, bandExtent, merge, noExtent)
import Domain.Geometry (Units, fromInt, toBigInt)
import Features.Layout.ForkStack (stackedOffsets)
import JS.BigInt as BigInt
import Test.QuickCheck (Result, (<?>))
import Test.QuickCheck.Gen (Gen, chooseInt, elements, suchThat, vectorOf)
import Test.Sampled (SampledGroup, Sizes, property)

-- | What a conjunct occupies in a column, if anything.
type Cell = Maybe { top ∷ Int, bottom ∷ Int }

-- | A conjunct to stack: its cells, and the room below it.
type Stackable = { cells ∷ Array Cell, room ∷ Int }

stackGap ∷ Int
stackGap = 1

-- | How many stacks are drawn: 2000 in the slow tier, as before the
-- | tiers, and 100 in the fast tier.
stackSizes ∷ Sizes
stackSizes = { small: 100, full: 2000 }

layoutForkStackLeast ∷ SampledGroup
layoutForkStackLeast =
  { path: [ "Features.Layout, a fork's stack" ]
  , checks:
      [ property stackSizes
          "stacks each conjunct at the least offset its margins allow"
          (leastStack <$> genStack)
      ]
  }

-- | Whether every margin holds at the offsets found, and each conjunct
-- | after the first, one unit higher, or the last one lattice step
-- | higher, breaks one.
leastStack ∷ Array Stackable → Result
leastStack stack = (Array.all holdsAt later && Array.all leastAt later)
  <?> show { stack, offsets }
  where
  offsets = map intOf (stackedOffsets (fromInt stackGap) (map stacked stack))
  lastIndex = Array.length stack - 1
  later = Array.drop 1 (Array.mapWithIndex indexOf stack)
  indexOf k _ = k
  offsetAt k = fromMaybe 0 (Array.index offsets k)
  stepAt k = if k == lastIndex then 4 else 1
  holdsAt k = meets stack offsets k (offsetAt k)
  leastAt k = not (meets stack offsets k (offsetAt k - stepAt k))

-- | Whether conjunct k at offset o meets its margins against those before
-- | it at their offsets: the gap in every column both occupy, the floor
-- | of the one before and its room, and, for the last, the lattice and
-- | the least depth.
meets ∷ Array Stackable → Array Int → Int → Int → Boolean
meets stack offsets k o = Array.all (clearOf conjunct o) earlier
  && maybe true (floorHeld o) (Array.last earlier)
  && (k /= lastIndex || (o `mod` 4 == 0 && o >= 8))
  where
  lastIndex = Array.length stack - 1
  conjunct = fromMaybe { cells: [], room: 0 } (Array.index stack k)
  earlier = Array.take k (Array.zip stack offsets)

-- | Whether the conjunct at o lies the gap below the earlier one in every
-- | column both occupy.
clearOf ∷ Stackable → Int → Tuple Stackable Int → Boolean
clearOf conjunct o (Tuple above offset) =
  and (Array.zipWith columnClear conjunct.cells above.cells)
  where
  columnClear (Just below) (Just upper) =
    below.top + o >= upper.bottom + offset + stackGap
  columnClear _ _ = true

-- | Whether o is no higher than the one before plus its room.
floorHeld ∷ Int → Tuple Stackable Int → Boolean
floorHeld o (Tuple previous offset) = o >= offset + previous.room

stacked ∷ Stackable → { columns ∷ Extent, room ∷ Units, least ∷ Units }
stacked conjunct =
  { columns: columnsOf conjunct.cells
  , room: fromInt conjunct.room
  , least: fromInt 0
  }

columnsOf ∷ Array Cell → Extent
columnsOf cells = foldl merge noExtent
  (Array.catMaybes (Array.mapWithIndex columnAt cells))
  where
  columnAt index = map (intervalAt index)
  intervalAt index cell = bandExtent (BigInt.fromInt index) (fromInt cell.top)
    (fromInt cell.bottom)

genStack ∷ Gen (Array Stackable)
genStack = do
  columns ← chooseInt 1 3
  height ← chooseInt 1 3
  count ← chooseInt 2 5
  vectorOf count (genStackable columns height)

genStackable ∷ Int → Int → Gen Stackable
genStackable columns height = { cells: _, room: _ }
  <$> (vectorOf columns genCell `suchThat` Array.any isJust)
  <*> chooseInt 0 3
  where
  genCell = do
    top ← chooseInt 0 (height - 1)
    bottom ← chooseInt top (height - 1)
    elements (NonEmptyArray.cons' (Just { top, bottom }) [ Nothing ])

intOf ∷ Units → Int
intOf length = fromMaybe 0 (BigInt.toInt (toBigInt length))
