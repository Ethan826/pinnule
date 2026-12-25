-- | Independent constraints on the least common gap of three lines.
module Test.Features.LayoutClosingStack (closingStackSpec) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.Foldable (for_)
import Domain.Extent (bandExtent, noExtent)
import Domain.Fragment (lower)
import Domain.Geometry (Units, fromInt)
import Domain.Reserve (raysMet)
import Domain.ReserveBelow (nothingReserved)
import Domain.Shear (Heading(..), rayFrom)
import Domain.Slope (twentyTwentyOne)
import Features.Layout.ForkStack (StackedClear, stackedEvenThree)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Features.LayoutReservedPlacements (boxFragment)
import Test.Generators (at)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

closingStackSpec ∷ Spec Unit
closingStackSpec = describe "the least equal gap of three closing lines" do
  for_ bindingCases binding
  it "raises both gaps when a ray blocks the third line" $ deferred \_ →
    rayCase 21 false `shouldEqual` pure
      { firstBlocked: true, nextBlocked: false, offsets: offsetsAt 42 }
  it "takes the first clear gap even when the next one is blocked" $ deferred
    \_ →
      rayCase 21 true `shouldEqual` pure
        { firstBlocked: false, nextBlocked: true, offsets: offsetsAt 21 }
  where
  binding fixture = it fixture.name $ deferred \_ →
    stack fixture.first fixture.middle fixture.last `shouldEqual` offsetsAt 63

type Fixture =
  { name ∷ String
  , first ∷ StackedClear
  , middle ∷ StackedClear
  , last ∷ StackedClear
  }

-- | Each required gap of 43 first fits on the 21-unit lattice at 63.
-- | A separation of 85 for the outer pair needs the same rounded gap.
bindingCases ∷ Array Fixture
bindingCases =
  [ scenario "the common room binds" (empty { room = fromInt 43 }) empty empty
  , scenario "the first adjacent pair binds" (column 42) (column 0) empty
  , scenario "the last adjacent pair binds" empty (column 42) (column 0)
  , scenario "the outer pair's odd need binds" (column 84) empty (column 0)
  , scenario "the second floor binds" empty (empty { least = fromInt 43 }) empty
  , scenario "half the third floor binds" empty empty
      (empty { least = fromInt 85 })
  ]
  where
  scenario name first middle last = { name, first, middle, last }
  column bottom =
    empty { columns = bandExtent (BigInt.fromInt 0) mempty (fromInt bottom) }

empty ∷ StackedClear
empty =
  { columns: noExtent, room: mempty, least: mempty, reserved: nothingReserved }

stack ∷ StackedClear → StackedClear → StackedClear → Array Units
stack first middle last =
  stackedEvenThree twentyTwentyOne (fromInt 1) first middle last

offsetsAt ∷ Int → Array Units
offsetsAt gap = map fromInt [ 0, gap, 2 * gap ]

-- | The ray starts at depth 42. The probe is clear at 21 (above it)
-- | and at 84 (left of it in the shear), but meets the ray at 42.
rayCase
  ∷ Int
  → Boolean
  → Either String
      { firstBlocked ∷ Boolean, nextBlocked ∷ Boolean, offsets ∷ Array Units }
rayCase gap middleProbe = do
  style ← lmap show (checkedStyle fixtureSettings)
  let
    probe = boxFragment style 0 0 1 1
    below depth =
      nothingReserved { shapes = (lower band (fromInt depth) probe).shapes }
    target candidate = if middleProbe then candidate else 2 * candidate
    blocked candidate = raysMet (fromInt 1) [ above, below (target candidate) ]
    probePiece = empty { reserved = below 0 }
    middle = if middleProbe then probePiece else empty
    last = if middleProbe then empty else probePiece
  pure
    { firstBlocked: blocked gap
    , nextBlocked: blocked (gap + 21)
    , offsets: stack (empty { reserved = above }) middle last
    }
  where
  band = fixtureSettings.bandHeight
  above = nothingReserved
    { rays = [ rayFrom Downward (fromInt 1) (at 0 42) ] }
