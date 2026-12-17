-- | Rays and the shelf beside Kennedy's fit (P3-T02a rulings 3 and 4):
-- | each case is worked by hand in sheared coordinates, u = x - 3y/4. A
-- | connector 8 units wide reaches 5 units across u each side of its
-- | ray (half its width over 4/5), and every case keeps a gap of 2.
module Test.Domain.Reserve
  ( reserveSpec
  , Side
  , side
  , box
  , down
  , up
  , shelf
  , gap
  , raysOnly
  ) where

import Prelude

import Data.Maybe (Maybe(..), fromMaybe, isJust)
import Domain.Extent (Extent, CornerPoint, bandExtent, noExtent)
import Domain.Geometry (Units, fromInt)
import Domain.Shear
  ( Heading(..)
  , Ray
  , ShelfInterval
  , connectorReach
  , fromShearedParts
  , rayFrom
  )
import Domain.Reserve (fitClear, raysMet)
import Domain.ReserveBelow
  ( Piece
  , droppedClear
  , positiveStep
  , stepUnits
  , unitStep
  )
import Domain.ReserveDrop (dropRange)
import JS.BigInt as BigInt
import Test.Generators (at)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

reserveSpec ∷ Spec Unit
reserveSpec = do
  fitSpec
  dropSpec
  stepSpec

fitSpec ∷ Spec Unit
fitSpec = describe "Domain.Reserve, fit beside rays and the shelf" do
  it "keeps the next side's shapes right of a ray of the placed side" do
    -- The shape's lowest left corner, (0, 20), has u = -15; the ray is
    -- at u = 0: -15 + d ≥ 0 + 5 + 2.
    fitClear gap (side [] [ down 0 0 ] []) (side [ box 0 4 10 20 ] [] [])
      `shouldEqual` Just (fromInt 22)
  it "follows the ray down without end" do
    -- At (0, 10010), u = -7507.5: d ≥ 7507.5 + 7, rounded up.
    fitClear gap (side [] [ down 0 0 ] [])
      (side [ box 0 10000 10 10010 ] [] [])
      `shouldEqual` Just (fromInt 7515)
  it "leaves a shape above a downward ray's start alone" do
    fitClear gap (side [] [ down 0 0 ] []) (side [ box 0 (-20) 10 (-4) ] [] [])
      `shouldEqual` Nothing
  it "keeps the placed side's shapes left of a ray of the next side" do
    -- The placed shape's greatest u past the ray's start is at (0, 4),
    -- -3: 0 + d - 5 - 2 ≥ -3.
    fitClear gap (side [ box (-10) 4 0 20 ] [] []) (side [] [ down 0 0 ] [])
      `shouldEqual` Just (fromInt 4)
  it "keeps shapes clear of an upward ray above its start only" do
    -- (0, -4) has u = 3: 3 + d ≥ 0 + 5 + 2.
    fitClear gap (side [] [ up 0 0 ] []) (side [ box 0 (-20) 10 (-4) ] [] [])
      `shouldEqual` Just (fromInt 4)
    fitClear gap (side [] [ up 0 0 ] []) (side [ box 0 4 10 20 ] [] [])
      `shouldEqual` Nothing
  it "keeps the two sides' shelf intervals the gap apart" do
    -- The placed interval ends at u = 10 units, the next starts at 0.
    fitClear gap (side [] [] [ shelf 0 400 ]) (side [] [] [ shelf 0 40 ])
      `shouldEqual` Just (fromInt 12)
  it "keeps the next anchor's column the gap after the placed shelf" do
    -- The placed interval ends at u = 10; the next anchor's connector
    -- reaches 5 each side of its u, 0: 10 + 2 + 5 (review 3, F3).
    fitClear gap (side [] [] [ shelf 0 400 ]) (side [] [] [ reaching 0 40 ])
      `shouldEqual` Just (fromInt 17)
  it "leaves the drop the clearance the shelf fit gave, and no more" do
    -- A clause ending at u = 10, the shelf's right end, beside the next
    -- anchor's ray where the fit put it, u = 17, is not capped; one unit
    -- nearer, it is (review 3, F3 and F5).
    map (map (isJust <<< _.most))
      [ dropRange dropping (side [] [ down 17 0 ] [])
          (side [ leaning 3 10 4 8 ] [] [])
      , dropRange dropping (side [] [ down 16 0 ] [])
          (side [ leaning 3 10 4 8 ] [] [])
      ]
      `shouldEqual` [ Just false, Just true ]
  it "takes the most that the bands, the rays and the shelf need" do
    -- The bands alone need 30 + 2 - 0 = 32; the ray needs 22.
    fitClear gap
      ((side [] [ down 0 0 ] []) { extent = bandExtent zero zeroAt thirty })
      ((side [ box 0 4 10 20 ] [] []) { extent = bandExtent zero zeroAt ten })
      `shouldEqual` Just (fromInt 32)
  where
  zeroAt = fromInt 0
  thirty = fromInt 30
  ten = fromInt 10

dropSpec ∷ Spec Unit
dropSpec = describe "Domain.Reserve, the drop beside rays" do
  it "keeps the shape below from reaching an anchor's ray above" do
    -- The shape's bottom, y = -2, may drop no further than y = 0: 2
    -- units, 80 fortieths.
    ( _.most <$> dropRange dropping (side [] [ down 0 0 ] [])
        (side [ box (-1) (-10) 1 (-2) ] [] [])
    )
      `shouldEqual` Just (Just (fromShearedParts (BigInt.fromInt 80)))
  it "drops the shape below past a port's ray above" do
    -- At its top, y = -30, its u runs from -0.5 to 23.5, across the
    -- ray's column, so that top must reach y = 0: 30 units.
    ( _.least <$> dropRange dropping (side [] [ up 0 0 ] [])
        (side [ box (-23) (-30) 1 (-10) ] [] [])
    )
      `shouldEqual` Just (fromShearedParts (BigInt.fromInt 1200))
  it "drops a downward ray below past the shapes above" do
    -- The shape above reaches y = 6; the ray below starts at y = 0.
    ( _.least <$> dropRange dropping (side [ box (-1) 0 1 6 ] [] [])
        (side [] [ down 0 0 ] [])
    )
      `shouldEqual` Just (fromShearedParts (BigInt.fromInt 240))
  it "refuses two downward rays in one column at any drop" do
    -- (30, 40) has u = 0, as (0, 0) has.
    ( _.least <$> dropRange dropping (side [] [ down 0 0 ] [])
        (side [] [ down 30 40 ] [])
    )
      `shouldEqual` Nothing
  it "bounds a port's ray below an anchor's ray above in one column" do
    ( _.most <$> dropRange dropping (side [] [ down 0 0 ] [])
        (side [] [ up 0 (-8) ] [])
    )
      `shouldEqual` Just (Just (fromShearedParts (BigInt.fromInt 320)))
  it "clears a shape exactly the reach and the gap from a ray, both ways" do
    -- The shape's u runs from 7 to 9, at the ray's reach, 5, and the
    -- gap, 2, from its u, 0, at y from 4 to 8 (review 3, F5).
    { met: raysMet gap [ side [] [ down 0 0 ] [], side [ exact ] [] [] ]
    , most: _.most <$> dropRange dropping (side [] [ down 0 0 ] [])
        (side [ exact ] [] [])
    }
      `shouldEqual` { met: false, most: Just Nothing }
  where
  exact = leaning 7 9 4 8

stepSpec ∷ Spec Unit
stepSpec = describe "Domain.ReserveBelow, steps" do
  it "refuses a step of nothing or less, and keeps a positive one" do
    -- A step of 0 would try one depth forever (review 3, F7).
    ( map stepUnits <$>
        [ positiveStep (fromInt 0)
        , positiveStep (fromInt (-4))
        , positiveStep (fromInt 4)
        ]
    )
      `shouldEqual` [ Nothing, Nothing, Just (fromInt 4) ]
  it "meets two pieces' rays in one column, and not 12 apart" do
    -- (30, 40) has u = 0, as (0, 0) has; (12, 0) is both reaches and
    -- the gap, 5 + 5 + 2, from it (review 4, F2).
    map (raysMet gap)
      [ [ raysOnly [ down 0 0 ], raysOnly [ down 30 40 ] ]
      , [ raysOnly [ down 0 0 ], raysOnly [ up 0 8 ] ]
      , [ raysOnly [ down 0 0 ], raysOnly [ down 12 0 ] ]
      , [ raysOnly [ down 0 0 ], raysOnly [ up 0 0 ] ]
      ]
      `shouldEqual` [ true, true, false, false ]
  it "lowers a piece past the depths its ray shares another's column" do
    -- The ray from (3, 0), 4 down, has u = 0, the column of the one from
    -- (0, 0); 4 more each step moves it 3 left, and at 20 down, u = -12,
    -- it is both reaches and the gap clear (review 4, F2).
    droppedClear { gap, step: fourStep }
      [ { piece: raysOnly [ down 0 0 ], depth: fromInt 0 } ]
      (raysOnly [ down 3 0 ])
      (fromInt 4)
      `shouldEqual` fromInt 20
  where
  fourStep = fromMaybe unitStep (positiveStep (fromInt 4))

-- | A piece reserving the rays given, and drawing nothing.
raysOnly ∷ Array Ray → Piece
raysOnly rays = { shapes: [], rays, shelf: [] }

dropping ∷ { gap ∷ Units, column ∷ Units }
dropping = { gap, column: fromInt 100 }

type Side =
  { shapes ∷ Array (Array CornerPoint)
  , rays ∷ Array Ray
  , shelf ∷ Array ShelfInterval
  , extent ∷ Extent
  }

side ∷ Array (Array CornerPoint) → Array Ray → Array ShelfInterval → Side
side shapes rays intervals =
  { shapes, rays, shelf: intervals, extent: noExtent }

gap ∷ Units
gap = fromInt 2

down ∷ Int → Int → Ray
down x y = rayFrom Downward (fromInt 8) (at x y)

up ∷ Int → Int → Ray
up x y = rayFrom Upward (fromInt 8) (at x y)

-- | A shelf interval in fortieths, its connector reaching nothing.
shelf ∷ Int → Int → ShelfInterval
shelf left right =
  { left: fromShearedParts (BigInt.fromInt left)
  , right: fromShearedParts (BigInt.fromInt right)
  , reach: mempty
  }

-- | A shelf interval in fortieths, its connector 8 units wide.
reaching ∷ Int → Int → ShelfInterval
reaching left right = (shelf left right)
  { reach = connectorReach (fromInt 8) }

-- | A parallelogram from y0 to y1, in units, whose u runs from u0 to u1
-- | at every height, as a polygon in tenths: x = u + 3y / 4, for y
-- | multiples of 4.
leaning ∷ Int → Int → Int → Int → Array CornerPoint
leaning u0 u1 y0 y1 =
  [ tenths (u0 + across y0) y0
  , tenths (u1 + across y0) y0
  , tenths (u1 + across y1) y1
  , tenths (u0 + across y1) y1
  ]
  where
  across y = 3 * y / 4
  tenths x y = { x: BigInt.fromInt (10 * x), y: BigInt.fromInt (10 * y) }

-- | A rectangle from (x0, y0) to (x1, y1), in units, as a polygon in
-- | tenths.
box ∷ Int → Int → Int → Int → Array CornerPoint
box x0 y0 x1 y1 =
  [ tenths x0 y0, tenths x1 y0, tenths x1 y1, tenths x0 y1 ]
  where
  tenths x y = { x: BigInt.fromInt (10 * x), y: BigInt.fromInt (10 * y) }
