module Test.Domain.Extent (extentSpec) where

import Prelude

import Data.Foldable (foldl)
import Data.Maybe (Maybe(..))
import Domain.Extent
  ( Extent
  , Interval
  , bandExtent
  , bandsOf
  , extentOf
  , rectangleExtent
  , fit
  , merge
  , noExtent
  , shiftExtent
  )
import Domain.Geometry (fromInt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

extentSpec ∷ Spec Unit
extentSpec = describe "Domain.Extent, Kennedy's fit and merge" do
  it "fits on the band that needs the most room" do
    -- Shared bands: 0 needs 30 + 5 - 10 = 25, 1 needs 50 + 5 - 40 = 15.
    -- Band 2 is the first's only and band 3 the second's: no constraint.
    fit (fromInt 5) left right `shouldEqual` Just (fromInt 25)
  it "ignores bands only one extent occupies, at any depth" do
    -- The first is deep (bands 0 to 2), the second shallow (band -3 and
    -- band 0 only): only band 0 counts, 30 + 5 - 10 = 25.
    fit (fromInt 5) left shallow `shouldEqual` Just (fromInt 25)
  it "has no fit for extents sharing no band, or an empty one" do
    fit (fromInt 5) left disjoint `shouldEqual` Nothing
    fit (fromInt 5) noExtent left `shouldEqual` Nothing
    fit (fromInt 5) left noExtent `shouldEqual` Nothing
  it "may fit at a negative offset" do
    -- The second starts far right of the first: 30 + 5 - 100 = -65.
    fit (fromInt 5) left (bands [ { band: 0, left: 100, right: 120 } ])
      `shouldEqual` Just (fromInt (-65))
  it "merges band by band, keeping bands only one occupies" do
    -- With the second moved 25 right: band 0 from 0 to 75, band 1 from
    -- 0 to 75 (the first 0 to 50, the second 65 to 75), band 2 the
    -- first's, band 3 the second's.
    -- Compared as listed bands, not as extents built by `merge` itself.
    bandsOf (merge left (shiftExtent (fromInt 25) right)) `shouldEqual`
      [ entry 0 0 75, entry 1 0 75, entry 2 0 20, entry 3 45 55 ]
  it "merges with nothing to give the same extent" do
    bandsOf (merge left noExtent) `shouldEqual` leftBands
    bandsOf (merge noExtent left) `shouldEqual` leftBands
  it "clips a polygon to its bands, exactly and rounded outward" do
    -- A triangle in tenths, (0, 0), (300, 400), (0, 400), in bands of
    -- 20 units (200 tenths). Band j holds 200 j < y ≤ 200 (j + 1): y = 0
    -- is in band -1, where the triangle is the single point x = 0.
    -- Band 0 (0 to 200): x from 0 to 150 tenths = 15 units. Band 1 (200
    -- to 400): x from 0 to 300 tenths = 30 units.
    bandsOf (extentOf (fromInt 20) triangle) `shouldEqual`
      [ entry (-1) 0 0, entry 0 0 15, entry 1 0 30 ]
  it "rounds a crossing between units outward" do
    -- The triangle (-5, 0), (28, 400), (-5, 400) in tenths. Its left side
    -- is at -0.5 units, so every band starts at floor(-0.5) = -1. The
    -- edge from (-5, 0) to (28, 400) crosses y = 200 at -5 + 16.5 = 11.5
    -- tenths, so band 0 ends at ceil(1.15) = 2; band 1 ends at the vertex,
    -- ceil(2.8) = 3; band -1 holds only y = 0, ending at ceil(-0.5) = 0.
    bandsOf (extentOf (fromInt 20) thin) `shouldEqual`
      [ entry (-1) (-1) 0, entry 0 (-1) 2, entry 1 (-1) 3 ]
  it "occupies nothing for a band height of zero" do
    extentOf (fromInt 0) triangle `shouldEqual` noExtent
  it "clips a tall upright rectangle to the same exact bands" do
    rectangleExtent (fromInt 20) (point (-15) (-200)) (point 24 601)
      `shouldEqual` extentOf (fromInt 20)
        [ point (-15) (-200), point 24 (-200), point 24 601, point (-15) 601 ]
  where
  left = bands
    [ { band: 0, left: 0, right: 30 }
    , { band: 1, left: 0, right: 50 }
    , { band: 2, left: 0, right: 20 }
    ]
  right = bands
    [ { band: 0, left: 10, right: 50 }
    , { band: 1, left: 40, right: 50 }
    , { band: 3, left: 20, right: 30 }
    ]
  shallow = bands
    [ { band: -3, left: -500, right: 500 }
    , { band: 0, left: 10, right: 50 }
    ]
  disjoint = bands [ { band: 5, left: 0, right: 10 } ]
  triangle = [ point 0 0, point 300 400, point 0 400 ]
  thin = [ point (-5) 0, point 28 400, point (-5) 400 ]
  -- One tenth is 275210 / 10 = 27521 corner parts (G4a R12).
  point x y = { x: BigInt.fromInt (27521 * x), y: BigInt.fromInt (27521 * y) }

-- | The bands of `left` above, listed.
leftBands ∷ Array BandEntry
leftBands = [ entry 0 0 30, entry 1 0 50, entry 2 0 20 ]

type BandEntry = { band ∷ BigInt, interval ∷ Interval }

entry ∷ Int → Int → Int → BandEntry
entry band leftEnd rightEnd =
  { band: BigInt.fromInt band
  , interval: { left: fromInt leftEnd, right: fromInt rightEnd }
  }

bands ∷ Array { band ∷ Int, left ∷ Int, right ∷ Int } → Extent
bands = foldl add noExtent
  where
  add extent { band, left, right } = merge extent
    (bandExtent (BigInt.fromInt band) (fromInt left) (fromInt right))
