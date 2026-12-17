module Test.Features.LayoutSlopeBoundaries (layoutSlopeBoundariesSpec) where

import Prelude

import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Domain.Geometry (fromInt)
import Domain.ReserveDrop (dropRangeWith)
import Domain.Shear (fromShearedParts, toShearedParts)
import Domain.Slope
  ( Slope
  , cornerScaleFor
  , dimensions
  , shearedScaleFor
  , threeFour
  , thirtyThreeFiftySix
  , twentyTwentyOne
  )
import Features.Layout.Connector (latticeDropWith)
import Features.Layout.Leg (legLeavesAhead)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutSlopeBoundariesSpec ∷ Spec Unit
layoutSlopeBoundariesSpec = describe "slope-dependent boundaries" do
  for_ [ threeFour, thirtyThreeFiftySix, twentyTwentyOne ] boundarySpec

boundarySpec ∷ Slope → Spec Unit
boundarySpec slope = describe (show run <> "/" <> show fall) do
  it "takes the first lattice drop at or above the requested length" $ deferred
    \_ → do
      map lattice [ boundary - 1, boundary, boundary + 1 ] `shouldEqual`
        map (Just <<< fromInt) [ 2 * fall, 2 * fall, 3 * fall ]
  it "turns the outward sheared column fit back into a drop" $ deferred \_ → do
    map columns [ scale - 1, scale, scale + 1 ] `shouldEqual`
      map (Just <<< BigInt.fromInt)
        [ shearScale
        , shearScale
        , shearScale + scale
        ]
  it "compares the leg projection on both sides of an exact boundary" $ deferred
    \_ → do
      map leg [ 2 * length - 1, 2 * length, 2 * length + 1 ] `shouldEqual`
        [ true, true, false ]
  where
  { run, fall, length } = dimensions slope
  table = { shared: slope, forkArm: slope, complementTick: slope }
  scale = cornerScaleFor table
  shearScale = shearedScaleFor table
  boundary = 2 * fall * shearScale
  lattice least = latticeDropWith table
    (Just { least: fromShearedParts (BigInt.fromInt least), most: Nothing })
  columns bottom = toShearedParts <<< _.least <$>
    dropRangeWith table { gap: mempty, column: fromInt 10 }
      { shapes: [ rectangle bottom ], rays: [], shelf: [] }
      { shapes: [ rectangle scale ], rays: [], shelf: [] }
  rectangle bottom =
    [ vertex (2 * scale) 0
    , vertex (3 * scale) 0
    , vertex (3 * scale) bottom
    , vertex (2 * scale) bottom
    ]
  vertex x y = { x: BigInt.fromInt x, y: BigInt.fromInt y }
  leg width = legLeavesAhead slope
    { wordSteps: fromInt 2
    , legSteps: fromInt 1
    , width: fromInt width
    , clearance: fromInt (length - fall)
    }
