-- | A quadratic curve's three contracts (P2-T05b ruling 1): its exact
-- | centerline bounds, its ink box and its envelope; and a fragment of
-- | one, moved, moving all three.
module Test.Domain.Curve (curveSpec) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Domain.Curve (centerlineBounds, envelope, inkBox)
import Domain.Extent (CornerPoint, noExtent)
import Domain.Fragment (Fragment, shift, unconnected)
import Domain.Geometry (Box, Point, boxOf, fromInt)
import Domain.Primitive (Curve, Primitive(..))
import JS.BigInt as BigInt
import Test.CurveSamples (curveOf, strictlyConvex)
import Test.Domain.CurveProperties (curveProperties)
import Test.Generators (at)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Tier.FastSampled (smallGroup)

curveSpec ∷ Spec Unit
curveSpec = do
  examplesSpec
  smallGroup curveProperties

examplesSpec ∷ Spec Unit
examplesSpec = describe "Domain.Curve" do
  it "bounds an interior extremum between whole units, rounded outward" do
    boundsOf 75 (at 0 0) (at 30 100) (at 100 10)
      `shouldEqual` Just (boxOf (at 0 0) (at 100 53))
    boundsOf 75 (at 0 0) (at (-51) (-77)) (at 0 (-20))
      `shouldEqual` Just (boxOf (at (-26) (-45)) (at 0 0))
  it "bounds a straight curve by its ends, or by where it turns back" do
    boundsOf 75 (at 0 0) (at 50 50) (at 100 100)
      `shouldEqual` Just (boxOf (at 0 0) (at 100 100))
    boundsOf 75 (at 0 0) (at 200 0) (at 100 0)
      `shouldEqual` Just (boxOf (at 0 0) (at 134 0))
  it "grows the centerline box by half an odd width, rounded outward" do
    (inkBox <$> curveAt 75 (at 0 0) (at 30 100) (at 100 10))
      `shouldEqual` Just (boxOf (at (-38) (-38)) (at 138 91))
  it "gives coincident points a square of the stroke's width" do
    (sorted <<< envelope <$> curveAt 2 (at 0 0) (at 0 0) (at 0 0))
      `shouldEqual` Just (sorted square)
  it "gives collinear points a strictly convex envelope" do
    (convexAt 75 (at 0 0) (at 50 50) (at 100 100)) `shouldEqual` Just true
    (convexAt 75 (at 0 0) (at 200 0) (at 100 0)) `shouldEqual` Just true
    (convexAt 1 (at 5 5) (at 5 5) (at 5 5)) `shouldEqual` Just true
  it "moves a curve's primitive, envelope and ink box with its fragment" do
    (shiftedTen <$> curve) `shouldEqual` (fragmentOf <$> moved)
  where
  curve = curveAt 75 (at 0 0) (at (-51) (-77)) (at 0 (-20))
  moved = curveAt 75 (at 10 0) (at (-41) (-77)) (at 10 (-20))
  shiftedTen found = shift (fromInt 10) (fragmentOf found)
  sorted points = Array.sortWith _.y (Array.sortWith _.x points)
  square =
    [ tenths (-10) (-10), tenths (-10) 10, tenths 10 (-10), tenths 10 10 ]
  -- One tenth is 275210 / 10 = 27521 corner parts (G4a R12).
  tenths x y =
    { x: BigInt.fromInt (27521 * x), y: BigInt.fromInt (27521 * y) }
      ∷ CornerPoint
  convexAt width from control to =
    strictlyConvex <<< envelope <$> curveAt width from control to

curveAt ∷ Int → Point → Point → Point → Maybe Curve
curveAt width from control to = curveOf { from, control, to, width }

boundsOf ∷ Int → Point → Point → Point → Maybe Box
boundsOf width from control to =
  centerlineBounds <$> curveAt width from control to

-- | A fragment that draws the curve alone.
fragmentOf ∷ Curve → Fragment
fragmentOf curve = unconnected
  { bounds: inkBox curve
  , anchors:
      { left: curve.from
      , right: curve.from
      , attachments: []
      , marked: { first: curve.from, last: curve.from }
      }
  , primitives: [ CurvePrimitive curve ]
  , shapes: [ envelope curve ]
  , extent: noExtent
  , junctions: []
  , crossings: []
  }
