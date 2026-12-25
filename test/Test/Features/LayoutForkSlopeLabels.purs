-- | The arm's run and the perpendicular clearance of its label boxes.
module Test.Features.LayoutForkSlopeLabels (forkSlopeLabelsSpec) where

import Prelude

import Data.Foldable (for_)
import Domain.Geometry (Point(..), Units, fromBigInt, fromInt, toBigInt)
import Features.Layout.ForkApex (apexBound, armRun)
import Features.Layout.ForkLabels (Box, closingRoom, gapLabel, labelBox)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Features.LayoutForkSlopeFixtures
  ( ForkSlope
  , forkSlopes
  , labelOfWidth
  , spacing
  )
import Test.Generators (at)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

forkSlopeLabelsSpec ∷ Spec Unit
forkSlopeLabelsSpec = describe "fork labels at each slope" do
  for_ forkSlopes labelSpec

labelSpec ∷ ForkSlope → Spec Unit
labelSpec fixture = describe (show fixture.fall <> " units of fall") do
  it "gives full steps of run only" $ deferred \_ →
    map (armRun fixture.slope <<< fromInt)
      [ fixture.fall - 1
      , fixture.fall
      , 3 * fixture.fall
      ]
      `shouldEqual` map fromInt [ 0, fixture.run, 3 * fixture.run ]
  it "gives the two-line closing label the required room" $ deferred \_ →
    closingRoom fixture.slope spacing (labelOfWidth 4)
      `shouldEqual` fromInt fixture.room
  it "keeps the centered label clear of both closing arms by a hair"
    $ deferred \_ →
        map (roomClear fixture) [ 0, 4 ] `shouldEqual` [ true, false ]
  for_ apexFixtures (apexSpec fixture)

-- | The apex of ideal arms through the joiner's ends is halfway down.
-- | Its x is run × depth / (2 × fall), so the test keeps the numerator
-- | and compares the normal distances in twice their usual scale.
roomClear ∷ ForkSlope → Int → Boolean
roomClear fixture reduction = upper >= required && lower >= required
  where
  label = labelOfWidth 4
  depth =
    toBigInt (closingRoom fixture.slope spacing label) - BigInt.fromInt
      reduction
  box = labelBox (gapLabel spacing false mempty mempty (fromBigInt depth) label)
  Point near = box.greatest
  Point far = box.least
  run = BigInt.fromInt fixture.run
  fall = BigInt.fromInt fixture.fall
  twice = BigInt.fromInt 2
  across = run * depth - twice * fall * toBigInt near.x
  upper = across + run * (twice * toBigInt far.y - depth)
  lower = across + run * (depth - twice * toBigInt near.y)
  required = BigInt.fromInt (4 * fixture.length)

type ApexFixture =
  { name ∷ String, opening ∷ Boolean, upper ∷ Boolean, box ∷ Box }

apexFixtures ∷ Array ApexFixture
apexFixtures =
  [ { name: "upper opening arm"
    , opening: true
    , upper: true
    , box: { least: at (-57) (-22), greatest: at (-49) (-17) }
    }
  , { name: "lower opening arm"
    , opening: true
    , upper: false
    , box: { least: at (-54) 7, greatest: at (-51) 16 }
    }
  , { name: "upper closing arm"
    , opening: false
    , upper: true
    , box: { least: at 43 (-23), greatest: at 51 (-15) }
    }
  , { name: "lower closing arm"
    , opening: false
    , upper: false
    , box: { least: at 48 9, greatest: at 56 24 }
    }
  ]

apexSpec ∷ ForkSlope → ApexFixture → Spec Unit
apexSpec fixture example =
  it ("sets the least apex clear of the " <> example.name) $ deferred \_ → do
    let bound = atBound unit
    map (armClear fixture example.opening bound) boxes
      `shouldEqual` [ bothClear, bothClear ]
    armClear fixture example.opening (bound <> towardJoiner) example.box
      `shouldEqual` { upper: not example.upper, lower: example.upper }
  where
  depth = fromInt fixture.fall
  atBound _ = apexBound fixture.slope spacing example.opening mempty depth depth
    boxes
  towardJoiner = fromInt (if example.opening then 1 else -1)
  bothClear = { upper: true, lower: true }
  boxes =
    if example.upper then [ nearJoiner, example.box ]
    else [ example.box, nearJoiner ]
  nearJoiner
    | example.opening = leftBox
    | otherwise = rightBox
  leftBox = { least: at (-4) (-1), greatest: at (-2) 1 }
  rightBox = { least: at 2 (-1), greatest: at 4 1 }

armClear
  ∷ ForkSlope → Boolean → Units → Box → { upper ∷ Boolean, lower ∷ Boolean }
armClear fixture opening apex box = { upper: clears upper, lower: clears lower }
  where
  Point least = box.least
  Point greatest = box.greatest
  across
    | opening = leftDistance
    | otherwise = rightDistance
  leftDistance = toBigInt least.x - toBigInt apex
  rightDistance = toBigInt apex - toBigInt greatest.x
  run = BigInt.fromInt fixture.run
  fall = BigInt.fromInt fixture.fall
  upper = fall * across + run * toBigInt least.y
  lower = fall * across - run * toBigInt greatest.y
  clears numerator = numerator >= BigInt.fromInt (2 * fixture.length)
