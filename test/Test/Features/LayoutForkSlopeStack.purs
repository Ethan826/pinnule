-- | The slope determines the last-line lattice and the apex of a stack.
module Test.Features.LayoutForkSlopeStack (forkSlopeStackSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Domain.Extent (bandExtent, noExtent)
import Domain.Fragment (lower)
import Domain.Geometry (Units, fromInt)
import Domain.Reserve (raysMet)
import Domain.ReserveBelow (Piece, nothingReserved)
import Domain.Shear (Heading(..), rayFrom)
import Features.Layout.ForkStack
  ( StackedClear
  , apexDepth
  , stackedClear
  , stackedEvenLast
  )
import Test.Deferred (deferred)
import Test.Features.LayoutForkSlopeFixtures (ForkSlope, forkSlopes)
import Test.Features.LayoutReservedPlacements (boxFragment)
import Test.Generators (at)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

forkSlopeStackSpec ∷ Spec Unit
forkSlopeStackSpec = describe "fork stack at each slope" do
  for_ forkSlopes stackSpec

stackSpec ∷ ForkSlope → Spec Unit
stackSpec fixture = describe (show fixture.fall <> " units of fall") do
  it "rounds a closing floor just past four falls to six falls"
    $ deferred \_ →
        stackedEvenLast slope gap [ empty, empty { least = depth 4 <> gap } ]
          `shouldEqual` [ mempty, depth 6 ]
  it "gives an empty opening stack two falls" $ deferred \_ →
    stackedClear slope gap [ empty, empty ]
      `shouldEqual` [ mempty, depth 2 ]
  it "rounds an opening fit just past two falls to three falls"
    $ deferred \_ →
        stackedClear slope gap [ upper, lowerLine ]
          `shouldEqual` [ mempty, depth 3 ]
  it "takes one fall when a ray blocks the first opening depth"
    $ deferred \_ → rayStep fixture false `shouldEqual` Right
        { blocked: true, clear: true, last: Just (depth 3) }
  it "takes two falls when a ray blocks the first closing depth"
    $ deferred \_ → rayStep fixture true `shouldEqual` Right
        { blocked: true, clear: true, last: Just (depth 4) }
  it "rounds the apex of a three-fall stack toward the first line"
    $ deferred \_ →
        apexDepth slope [ mempty, depth 3 ] `shouldEqual` depth 1
  it "puts the apex of a four-fall stack two falls down" $ deferred \_ →
    apexDepth slope [ mempty, depth 4 ] `shouldEqual` depth 2
  where
  slope = fixture.slope
  depth count = fromInt (count * fixture.fall)
  gap = fromInt 1
  upper = empty { columns = bandExtent zero mempty (depth 2) }
  lowerLine = empty { columns = bandExtent zero mempty gap }

empty ∷ StackedClear
empty =
  { columns: noExtent, room: mempty, least: mempty, reserved: nothingReserved }

rayStep
  ∷ ForkSlope
  → Boolean
  → Either String { blocked ∷ Boolean, clear ∷ Boolean, last ∷ Maybe Units }
rayStep { slope, fall } closing = do
  style ← checkedStyle fixtureSettings
  let
    probe = boxFragment style 0 0 1 1
    below depth = nothingReserved { shapes = (lower band depth probe).shapes }
    meets depth = raysMet mempty [ above, below (fromInt depth) ]
    offsets = stack slope mempty [ piece above, piece (below mempty) ]
  pure
    { blocked: meets first
    , clear: not (meets (first + fall))
    , last: Array.last offsets
    }
  where
  stack = if closing then stackedEvenLast else stackedClear
  first = 2 * fall
  band = fixtureSettings.bandHeight
  above = nothingReserved
    { rays = [ rayFrom Downward (fromInt 1) (at 0 first) ] }

piece ∷ Piece → StackedClear
piece reserved = empty { reserved = reserved }
