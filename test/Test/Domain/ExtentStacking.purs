-- | `fitBelow`, Kennedy's fit on the transposed axis against the
-- | accumulated extent (P2-T04 ruling 6), checked against a brute-force
-- | search (Phase 2 adversarial review, section 6), whose grammar is
-- | fixed before it is run:
-- |
-- | - C columns, 1 ≤ C ≤ 3, and a height H, 1 ≤ H ≤ 3;
-- | - N fragments in order, 2 ≤ N ≤ 4; each gives every column either
-- |   nothing or an interval [top, bottom] with 0 ≤ top ≤ bottom ≤ H − 1,
-- |   at least one column occupied;
-- | - a gap of 1.
-- |
-- | Semantics: fragment k is placed at offset o_k, with o_1 = 0 and the
-- | ordering floor o_k ≥ o_(k−1), and must lie the gap below every
-- | earlier fragment in every column both occupy: top_k + o_k ≥ bottom_j
-- | + o_j + gap. The oracle tries offsets upward from the floor and takes
-- | the first that holds against each earlier fragment one by one, using
-- | none of `merge`, `fit` or `fitBelow`. The evidence is bounded by the
-- | grammar; it is not a proof.
module Test.Domain.ExtentStacking (extentStackingSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (and, foldl)
import Data.Maybe (Maybe(..), fromMaybe, isJust)
import Domain.Extent
  ( Extent
  , bandExtent
  , fitBelow
  , merge
  , noExtent
  , shiftExtent
  )
import Domain.Geometry (Units, fromInt, toBigInt)
import Effect.Class (liftEffect)
import JS.BigInt as BigInt
import Test.QuickCheck (Result, quickCheckGen', (===))
import Test.QuickCheck.Gen (Gen, chooseInt, elements, suchThat, vectorOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | A fragment: per column, nothing or its interval.
type Fragment = Array (Maybe { top ∷ Int, bottom ∷ Int })

type Placed = { fragment ∷ Fragment, offset ∷ Int }

stackingGap ∷ Int
stackingGap = 1

-- | How many stacks each run draws.
runs ∷ Int
runs = 2000

extentStackingSpec ∷ Spec Unit
extentStackingSpec = describe "Domain.Extent, fitBelow" do
  it "places below the accumulated extent, not the one above alone" do
    -- A long, a short middle and a long fragment: the third must clear
    -- the first in column 1, which the second leaves open; against the
    -- second alone it would stand at 2.
    stackedOffsets
      [ [ cell 0 0, cell 0 2 ], [ cell 0 0, Nothing ], [ cell 0 0, cell 0 0 ] ]
      `shouldEqual` [ 0, 1, 3 ]
  it "keeps the ordering floor where the columns share nothing" do
    stackedOffsets [ [ cell 0 2, Nothing ], [ Nothing, cell 0 0 ] ]
      `shouldEqual` [ 0, 0 ]
  it "agrees with a brute-force search over offsets" do
    liftEffect (quickCheckGen' runs (agrees <$> genStack))

-- | The accumulated stacking and the oracle give the same offsets.
agrees ∷ Array Fragment → Result
agrees stack = stackedOffsets stack === bruteOffsets stack

-- | Each fragment placed by `fitBelow` against the merge of all before
-- | it, no higher than the one before.
stackedOffsets ∷ Array Fragment → Array Int
stackedOffsets stack = (foldl placeNext start stack).offsets
  where
  start = { above: noExtent, floor: fromInt 0, offsets: [] }
  placeNext placed fragment = placedWith placed (columnsOf fragment)
  placedWith placed columns = withOffset placed columns
    (fitBelow (fromInt stackingGap) placed.floor placed.above columns)
  withOffset placed columns offset =
    { above: merge placed.above (shiftExtent offset columns)
    , floor: offset
    , offsets: Array.snoc placed.offsets (intOf offset)
    }

-- | The least offset at or above the floor clearing every earlier
-- | fragment, found by trying each in turn.
bruteOffsets ∷ Array Fragment → Array Int
bruteOffsets stack = map _.offset (foldl placeNext [] stack)
  where
  placeNext placed fragment = Array.snoc placed
    { fragment
    , offset: firstClear placed fragment
        (fromMaybe 0 (_.offset <$> Array.last placed))
    }

firstClear ∷ Array Placed → Fragment → Int → Int
firstClear placed fragment candidate
  | Array.all (clearOf fragment candidate) placed = candidate
  | otherwise = firstClear placed fragment (nextOf candidate)

nextOf ∷ Int → Int
nextOf candidate = candidate + 1

-- | Whether the fragment at the offset lies the gap below the earlier one
-- | in every column both occupy.
clearOf ∷ Fragment → Int → Placed → Boolean
clearOf fragment offset earlier =
  and (Array.zipWith columnClear fragment earlier.fragment)
  where
  columnClear (Just below) (Just above) =
    below.top + offset >= above.bottom + earlier.offset + stackingGap
  columnClear _ _ = true

-- | The fragment as an extent whose bands are its columns.
columnsOf ∷ Fragment → Extent
columnsOf fragment = foldl merge noExtent
  (Array.catMaybes (Array.mapWithIndex columnAt fragment))
  where
  columnAt index = map (intervalAt index)
  intervalAt index interval = bandExtent (BigInt.fromInt index)
    (fromInt interval.top)
    (fromInt interval.bottom)

genStack ∷ Gen (Array Fragment)
genStack = do
  columns ← chooseInt 1 3
  height ← chooseInt 1 3
  count ← chooseInt 2 4
  vectorOf count (genFragment columns height)

genFragment ∷ Int → Int → Gen Fragment
genFragment columns height =
  vectorOf columns genCell `suchThat` Array.any isJust
  where
  genCell = do
    occupied ← elements (NonEmptyArray.cons' true [ false ])
    top ← chooseInt 0 (height - 1)
    bottom ← chooseInt top (height - 1)
    pure (if occupied then cell top bottom else Nothing)

cell ∷ Int → Int → Maybe { top ∷ Int, bottom ∷ Int }
cell top bottom = Just { top, bottom }

intOf ∷ Units → Int
intOf units = fromMaybe 0 (BigInt.toInt (toBigInt units))
