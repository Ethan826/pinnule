module Test.OverlapSpec (overlapSpec) where

import Prelude

import Data.Maybe (Maybe(..))
import Domain.Geometry (fromInt)
import Domain.Primitive (Pattern(..), mkStroke, rightward, threeFour)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Generators (at)
import Test.Overlap
  ( Polygon
  , interiorsMeet
  , strokeRectangle
  , textQuadrilateral
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

overlapSpec ∷ Spec Unit
overlapSpec = describe "Test.Overlap, the clearance checker" do
  it "places a slanted text box at its exact corners, in tenths" do
    -- 10 × start + p (6, 8) + q (-8, 6) for p in {0, 4800} and q in
    -- {-1280, 320}, from the origin.
    slantedBox `shouldEqual` Just
      [ vertex 10240 (-7680)
      , vertex 39040 30720
      , vertex 26240 40320
      , vertex (-2560) 1920
      ]
  it "keeps half of a light stroke's width exactly, never rounded" do
    -- Width 75: half is 37.5 units, 375 tenths, across the stroke. Along
    -- (3, 4) the offset is 5 × 75 × (-4, 3) / 5 = (-300, 225) tenths.
    lightStroke 0 0 0 100 `shouldEqual` Just
      [ vertex (-375) 0, vertex (-375) 1000, vertex 375 1000, vertex 375 0 ]
    lightStroke 0 0 3 4 `shouldEqual` Just
      [ vertex (-300) 225
      , vertex (-270) 265
      , vertex 330 (-185)
      , vertex 300 (-225)
      ]
  it "reports a stroke through a slanted text box" do
    -- x = 1000 units is 10000 tenths, inside the box's -2560 to 39040.
    meets (vertical 1000 (-2000) 4000) `shouldEqual` Just true
  it "does not report a stroke passing beside it" do
    -- x = 5000 units is 50000 tenths, past the box's 39040.
    meets (vertical 5000 (-2000) 4000) `shouldEqual` Just false
  it "decides a stroke touching the box at one corner as apart" do
    -- The corner (39040, 30720) tenths is (3904, 3072) units. A heavy
    -- stroke (half width 75) centred at x = 3979 from y = 3072 down has
    -- its upper-left corner there and lies right of and below it,
    -- outside the box's angle at that corner. At x = 3978 it reaches one
    -- unit into the box.
    meets (vertical 3979 3072 5000) `shouldEqual` Just false
    meets (vertical 3978 3072 5000) `shouldEqual` Just true
  it "decides a light stroke half a unit clear of a box as apart" do
    -- A box from x = 0; a light stroke centred at x = -38 reaches
    -- -38 + 37.5 = -0.5, clear of it; centred at -37 it reaches 0.5
    -- into it. A half width rounded up to 38 would make the first touch
    -- and the second overlap by one unit.
    (interiorsMeet <$> levelBox <*> lightStroke (-38) 0 (-38) 100)
      `shouldEqual` Just false
    (interiorsMeet <$> levelBox <*> lightStroke (-37) 0 (-37) 100)
      `shouldEqual` Just true
  it "decides polygons sharing an edge as apart" do
    -- The box moved 1600 units (its full height) along (4, -3) / 5, that
    -- is (12800, -9600) tenths, shares the box's upper edge; moved one
    -- unit less, it overlaps.
    (interiorsMeet <$> slantedBox <*> (moved 1600 <$> slantedBox))
      `shouldEqual` Just false
    (interiorsMeet <$> slantedBox <*> (moved 1599 <$> slantedBox))
      `shouldEqual` Just true
  where
  meets segment = interiorsMeet <$> slantedBox <*> segment

slantedBox ∷ Maybe Polygon
slantedBox = textQuadrilateral
  { start: at 0 0
  , direction: threeFour
  , advance: BigInt.fromInt 4800
  , above: BigInt.fromInt 1280
  , below: BigInt.fromInt 320
  }

-- | A horizontal text box from x = 0 to 1000, y = -80 to 20.
levelBox ∷ Maybe Polygon
levelBox = textQuadrilateral
  { start: at 0 0
  , direction: rightward
  , advance: BigInt.fromInt 1000
  , above: BigInt.fromInt 80
  , below: BigInt.fromInt 20
  }

-- | A heavy (150) vertical stroke's rectangle.
vertical ∷ Int → Int → Int → Maybe Polygon
vertical x fromY toY = do
  stroke ← mkStroke (fromInt 150) Solid
  strokeRectangle { from: at x fromY, to: at x toY, stroke }

-- | A light (75) stroke's rectangle.
lightStroke ∷ Int → Int → Int → Int → Maybe Polygon
lightStroke fromX fromY toX toY = do
  stroke ← mkStroke (fromInt 75) Solid
  strokeRectangle { from: at fromX fromY, to: at toX toY, stroke }

-- | A polygon moved `steps` units along (4, -3) / 5, which is `steps`
-- | × (8, -6) in tenths.
moved ∷ Int → Polygon → Polygon
moved steps polygon = map shift polygon
  where
  shift point =
    { x: point.x + BigInt.fromInt (8 * steps)
    , y: point.y - BigInt.fromInt (6 * steps)
    }

vertex ∷ Int → Int → { x ∷ BigInt, y ∷ BigInt }
vertex x y = { x: BigInt.fromInt x, y: BigInt.fromInt y }
