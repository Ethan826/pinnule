module Test.Features.LayoutSlopePolygons (layoutSlopePolygonsSpec) where

import Prelude

import Data.Either (Either(..), either)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Domain.Geometry (Point(..), fromInt)
import Domain.Primitive (Pattern(..), Stroke, mkStroke)
import Domain.Slope
  ( Slope
  , fortyEightFiftyFive
  , threeFour
  , thirtyThreeFiftySix
  , twentyTwentyOne
  )
import Effect.Aff (Aff)
import Features.Layout.StrokeJoin (levelJoinPolygonWith, miterPolygonWith)
import Features.Layout.StrokePolygon
  ( acrossPolygonWith
  , risingPolygonWith
  , slantPolygonWith
  , strokePolygonWith
  )
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutSlopePolygonsSpec ∷ Spec Unit
layoutSlopePolygonsSpec = describe "slope-dependent stroke polygons" do
  for_ fixtures strokeSpec
  it "checks the run before recognizing an empty join" $ deferred \_ → do
    case mkStroke (fromInt 1) Solid of
      Nothing → fail "A positive width must give a stroke"
      Just stroke → emptyJoins stroke

type Fixture =
  { slope ∷ Slope, run ∷ Int, fall ∷ Int, length ∷ Int, tip ∷ Int }

fixtures ∷ Array Fixture
fixtures =
  [ { slope: threeFour, run: 3, fall: 4, length: 5, tip: 3 }
  , { slope: thirtyThreeFiftySix, run: 33, fall: 56, length: 65, tip: 38 }
  , { slope: twentyTwentyOne, run: 20, fall: 21, length: 29, tip: 13 }
  , { slope: fortyEightFiftyFive, run: 48, fall: 55, length: 73, tip: 34 }
  ]

strokeSpec ∷ Fixture → Spec Unit
strokeSpec fixture = describe (show fixture.run <> "/" <> show fixture.fall) do
  it "places all four signed corners on their own ends" $ deferred \_ → do
    case mkStroke (fromInt 3) Solid of
      Nothing → fail "A positive width must give a stroke"
      Just stroke → rectangles fixture stroke
  it "places the join tip at the first part outside the exact miter" $ deferred
    \_ → do
      case mkStroke (fromInt 1) Solid of
        Nothing → fail "A positive width must give a stroke"
        Just stroke → joins fixture stroke
  it "accepts only the level, upright and arm directions of its role" $ deferred
    \_ → do
      case mkStroke (fromInt 3) Solid of
        Nothing → fail "A positive width must give a stroke"
        Just stroke → armDirections fixture stroke

rectangles ∷ Fixture → Stroke → Aff Unit
rectangles { slope, run, fall, length } stroke = do
  slantPolygonWith scale slope (segment run fall)
    `shouldEqual` rectangle run fall (negate fall) run
  risingPolygonWith scale slope (segment run (negate fall))
    `shouldEqual` rectangle run (negate fall) fall run
  acrossPolygonWith scale slope (segment (negate fall) run)
    `shouldEqual` rectangle (negate fall) run run fall
  where
  scale = length * 2
  segment dx dy = { from: at 1 (-2), to: at (1 + dx) (dy - 2), stroke }
  rectangle dx dy nx ny =
    [ corner 1 (-2) nx ny
    , corner (1 + dx) (dy - 2) nx ny
    , corner (1 + dx) (dy - 2) (negate nx) (negate ny)
    , corner 1 (-2) (negate nx) (negate ny)
    ]
  corner x y nx ny = vertex (scale * x + 3 * nx) (scale * y + 3 * ny)

joins ∷ Fixture → Stroke → Aff Unit
joins { slope, run, fall, length, tip } stroke = do
  levelJoinPolygonWith scale slope origin stroke `shouldEqual` expected
  miterPolygonWith scale slope corner `shouldEqual` Right expected
  where
  scale = 2 * length
  origin = at 0 0
  corner =
    { from: at (negate run) (negate fall)
    , corner: origin
    , to: at 9 0
    , stroke
    }
  expected =
    [ vertex 0 0
    , vertex (negate fall) run
    , vertex (negate tip) length
    , vertex 0 length
    ]

armDirections ∷ Fixture → Stroke → Aff Unit
armDirections { slope, run, fall, length } stroke = do
  for_
    [ at run 0
    , at 0 fall
    , at run fall
    , at run (negate fall)
    , at (negate run) fall
    , at (negate run) (negate fall)
    ]
    accepts
  classified (at wrongX wrongY) `shouldEqual`
    Left (vertex (scale * wrongX) (scale * wrongY))
  where
  scale = 2 * length
  wrongX = if run == 3 then 20 else 3
  wrongY = if run == 3 then 21 else 4
  classified to = strokePolygonWith scale slope { from: at 0 0, to, stroke }
  accepts to = either rejectedArm nonempty (classified to)
  rejectedArm rejected = fail ("Rejected arm run " <> show rejected)
  nonempty polygon = (polygon /= []) `shouldEqual` true

emptyJoins ∷ Stroke → Aff Unit
emptyJoins stroke = do
  joined origin (at 3 4) `shouldEqual` Right []
  joined (at (-3) (-4)) (at 3 4) `shouldEqual` Right []
  joined origin (at 20 21) `shouldEqual` Left (vertex 200 210)
  joined (at (-2) (-3)) (at 2 3) `shouldEqual` Left (vertex 20 30)
  where
  origin = at 0 0
  joined from to = miterPolygonWith 10 threeFour
    { from, corner: origin, to, stroke }

at ∷ Int → Int → Point
at x y = Point { x: fromInt x, y: fromInt y }

vertex ∷ Int → Int → { x ∷ BigInt.BigInt, y ∷ BigInt.BigInt }
vertex x y = { x: BigInt.fromInt x, y: BigInt.fromInt y }
