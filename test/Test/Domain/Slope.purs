module Test.Domain.Slope (slopeSpec) where

import Prelude

import Data.Foldable (for_)
import Domain.Slope
  ( Slope
  , SlopeTable
  , allSlopes
  , bezoutNormal
  , cornerScaleFor
  , dimensions
  , fortyEightFiftyFive
  , shearedScaleFor
  , slopeAxes
  , slopes
  , thirtyThreeFiftySix
  , twentyTwentyOne
  )
import Effect.Aff (Aff)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

slopeSpec ∷ Spec Unit
slopeSpec = describe "Domain.Slope" do
  it "lists the four approved slopes" $ deferred \_ → do
    map dimensions allSlopes `shouldEqual`
      [ { run: 3, fall: 4, length: 5 }
      , { run: 33, fall: 56, length: 65 }
      , { run: 20, fall: 21, length: 29 }
      , { run: 48, fall: 55, length: 73 }
      ]
    dimensions slopes.phraseFigure `shouldEqual`
      { run: 20, fall: 21, length: 29 }
    dimensions slopes.gentleForkArm `shouldEqual`
      { run: 20, fall: 21, length: 29 }
    dimensions slopes.steepForkArm `shouldEqual`
      { run: 33, fall: 56, length: 65 }
  it "lists only right triangles" $ deferred \_ → do
    for_ (map dimensions allSlopes) checkTriangle
  it "runs more than half its fall on every slope" $ deferred \_ → do
    for_ (map dimensions allSlopes) checkRun
  it "uses the coarsest corner scale for both role tables" $ deferred \_ → do
    -- Twice the LCM of 65, 5, 73 and 29 is 275210 (G4a R12).
    cornerScaleFor slopes `shouldEqual` 275210
    cornerScaleFor swap `shouldEqual` 275210
  it "holds half an odd stroke width across each slope exactly" $ deferred \_ →
    do
      for_ [ slopes, swap ] checkCorners
  it "holds sheared corners exactly at both prescribed scales" $ deferred \_ →
    do
      -- 275210 corner parts times the modifier fall of 56.
      shearedScaleFor slopes `shouldEqual` 15411760
      shearedScaleFor swap `shouldEqual` 15411760
  it "gives the directed, perpendicular axes of each slope" $ deferred \_ → do
    for_ allSlopes checkAxes
  it "gives a unit normal numerator on every slope's lattice" $ deferred \_ →
    for_ allSlopes checkNormal

checkNormal ∷ Slope → Aff Unit
checkNormal slope = (fall * x - run * y) `shouldEqual` 1
  where
  { run, fall } = dimensions slope
  { x, y } = bezoutNormal slope

checkRun ∷ { run ∷ Int, fall ∷ Int, length ∷ Int } → Aff Unit
checkRun { run, fall } = (2 * run > fall) `shouldEqual` true

checkTriangle ∷ { run ∷ Int, fall ∷ Int, length ∷ Int } → Aff Unit
checkTriangle { run, fall, length } =
  (run * run + fall * fall) `shouldEqual` (length * length)

checkCorners ∷ SlopeTable → Aff Unit
checkCorners table =
  for_
    [ table.shared
    , table.forkArm
    , table.gentleForkArm
    , table.steepForkArm
    , table.complementTick
    , table.phraseFigure
    ]
    check
  where
  scale = cornerScaleFor table
  width = 7
  check slope = do
    ((scale * width * run) `mod` (2 * length)) `shouldEqual` 0
    ((scale * width * fall) `mod` (2 * length)) `shouldEqual` 0
    where
    { run, fall, length } = dimensions slope

checkAxes ∷ Slope → Aff Unit
checkAxes slope = do
  along `shouldEqual` { x: run, y: fall, length }
  across `shouldEqual` { x: negate fall, y: run, length }
  (along.x * across.x + along.y * across.y) `shouldEqual` 0
  where
  { run, fall, length } = dimensions slope
  { along, across } = slopeAxes slope

swap ∷ SlopeTable
swap =
  { shared: thirtyThreeFiftySix
  , forkArm: twentyTwentyOne
  , gentleForkArm: twentyTwentyOne
  , steepForkArm: twentyTwentyOne
  , complementTick: fortyEightFiftyFive
  , phraseFigure: twentyTwentyOne
  }
