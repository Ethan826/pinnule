-- | `Domain.Separation.leastShift` (P3-T02c correction 6, F2): the shift
-- | compared height by height, not by the polygons' global extremes; its
-- | peak at a vertex between the shared heights' ends; polygons that
-- | only touch at one height; whole steps of the scale, rounded up.
module Test.Domain.Separation (separationSpec) where

import Prelude

import Data.Maybe (Maybe(..))
import Domain.Clip (Vertex)
import Domain.Separation (leastShift)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

separationSpec ∷ Spec Unit
separationSpec = describe "Domain.Separation" do
  it "compares x at each height, not the global extremes" do
    -- The fixed one's greatest x, 10, is at its top and the moving one's
    -- least, 0, at its bottom: apart there, they already clear.
    leastShift one [ 0 /\ 0, 10 /\ 0, 0 /\ 10 ] [ 10 /\ 0, 10 /\ 10, 0 /\ 10 ]
      `shouldEqual` Just zero
  it "finds the peak at a vertex between the shared heights' ends" do
    leastShift one [ 0 /\ 0, 10 /\ 5, 0 /\ 10 ]
      [ 0 /\ 0, 4 /\ 0, 4 /\ 10, 0 /\ 10 ]
      `shouldEqual` Just (big 10)
  it "gives nothing for polygons that share one height only" do
    leastShift one [ 0 /\ 0, 10 /\ 0, 10 /\ 5, 0 /\ 5 ]
      [ 0 /\ 5, 1 /\ 5, 1 /\ 9, 0 /\ 9 ]
      `shouldEqual` Nothing
  it "rounds up to whole steps of the scale, either way" do
    leastShift (big 10) wide [ 0 /\ 0, 1 /\ 0, 1 /\ 5, 0 /\ 5 ]
      `shouldEqual` Just (big 2)
    leastShift (big 10) wide [ 30 /\ 0, 31 /\ 0, 31 /\ 5, 30 /\ 5 ]
      `shouldEqual` Just (big (-1))
  where
  wide = [ 0 /\ 0, 15 /\ 0, 15 /\ 5, 0 /\ 5 ]

-- | A vertex from its x and y.
infixr 6 vertexOf as /\

vertexOf ∷ Int → Int → Vertex
vertexOf x y = { x: big x, y: big y }

big ∷ Int → BigInt
big = BigInt.fromInt
