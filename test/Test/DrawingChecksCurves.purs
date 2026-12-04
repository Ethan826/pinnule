-- | The drawing checks on curves (P2-T05b ruling 2), on drawings built by
-- | hand. The curve bulges left from (0, 0) through (-400, 1000) to
-- | (0, 2000), 75 wide: its centerline reaches x = -200 at t = 1/2, its
-- | ink box runs from (-238, -38) to (38, 2038), and its envelope is the
-- | hull of the corners of 75-wide squares around its three points, its
-- | right side at x = 37.5. The fixed metric at 1600: "a" advances 960,
-- | ascent 1280, descent 320.
module Test.DrawingChecksCurves (drawingChecksCurvesSpec) where

import Prelude

import Data.Maybe (Maybe)
import Domain.Primitive (Drawing, Pattern(..), Primitive(..), mkStroke)
import Domain.Geometry (Box, fromInt)
import JS.BigInt as BigInt
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.Generators (at)
import Test.LayoutFixtures (box, level)
import Test.Metrics (referenceMetrics)
import Test.Overlap (interiorsMeet)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

drawingChecksCurvesSpec ∷ Spec Unit
drawingChecksCurvesSpec = describe "Test.DrawingChecks, curves" do
  it "reports a label planted inside a curve's envelope" do
    -- "a" from (-300, -80) to (660, 1520) holds the centerline's
    -- (-200, 1000).
    faults (level "a" (-300) 1200) `shouldEqual` pure [ crossing ]
  it "passes a label just clear of the envelope's right side" do
    -- "a" from x = 38, past 37.5.
    faults (level "a" 38 1200) `shouldEqual` pure []
  it "passes a label beside the envelope's slanted side" do
    -- "a" from (-1210, -1300) to (-250, 300) meets the envelope's box
    -- and its projections onto x, y, (3, 4) and (-4, 3), and lies
    -- beyond the edge from (-37.5, -37.5) to (-437.5, 962.5): only that
    -- edge's normal separates them.
    faults (level "a" (-1210) (-20)) `shouldEqual` pure []
  it "separates a triangle and a box only along x + y" do
    -- The review's case: the triangle (0, 0), (100, 0), (0, 100) and the
    -- box (55, 50) to (57, 52), in tenths.
    interiorsMeet triangle smallBox `shouldEqual` false
  it "reports a curve whose ink leaves a clipped drawing box" do
    map (boundsFaults referenceMetrics)
      (drawnIn (box (-200) (-100) 100 2100) [])
      `shouldEqual` pure
        [ "ink box of curve " <> show (at 0 0) <> " " <> show (at 0 2000)
            <> " leaves the bounds "
            <> show (box (-200) (-100) 100 2100)
        ]
  it "passes a curve whose ink box the drawing's bounds hold" do
    map (boundsFaults referenceMetrics)
      (drawnIn (box (-300) (-100) 100 2100) [])
      `shouldEqual` pure []
  where
  triangle = map tenths [ { x: 0, y: 0 }, { x: 100, y: 0 }, { x: 0, y: 100 } ]
  smallBox = map tenths
    [ { x: 55, y: 50 }, { x: 57, y: 50 }, { x: 57, y: 52 }, { x: 55, y: 52 } ]
  tenths point = { x: BigInt.fromInt point.x, y: BigInt.fromInt point.y }
  crossing = "curve " <> show (at 0 0) <> " " <> show (at 0 2000)
    <> " crosses label \"a\""

-- | The clearance faults of the curve and the label, in wide bounds.
faults ∷ Primitive → Maybe (Array String)
faults label = clearanceFaults referenceMetrics (fromInt 175)
  <$> drawnIn (box (-10000) (-10000) 10000 10000) [ label ]

-- | The curve and the primitives given, in the bounds given.
drawnIn ∷ Box → Array Primitive → Maybe Drawing
drawnIn bounds others = drawingWith <$> mkStroke (fromInt 75) Solid
  where
  drawingWith stroke =
    { bounds
    , primitives:
        [ CurvePrimitive
            { from: at 0 0, control: at (-400) 1000, to: at 0 2000, stroke }
        ] <> others
    }
