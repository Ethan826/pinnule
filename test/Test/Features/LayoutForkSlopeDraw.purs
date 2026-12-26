-- | Fork bodies use their frame's slope for rectangles and miter joins.
module Test.Features.LayoutForkSlopeDraw (forkSlopeDrawSpec) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Domain.Diagram (Role(..), Sides(..), closes, opens)
import Domain.Extent (CornerPoint)
import Domain.Geometry (fromInt)
import Domain.Primitive (Corner, Primitive(..), Segment)
import Domain.Slope (Slope, cornerScale)
import Features.Layout.ForkDraw (bodyOf)
import Features.Layout.ForkFrame (Frame)
import Features.Layout.StrokeJoin (miterPolygonWith)
import Features.Layout.StrokePolygon (strokePolygonWith)
import Features.Layout.Style (strokeFor)
import Test.Deferred (deferred)
import Test.Features.LayoutForkSlopeFixtures (ForkSlope, forkSlopes)
import Test.Generators (at)
import Test.LayoutFixtures (box, checkedStyle, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

forkSlopeDrawSpec ∷ Spec Unit
forkSlopeDrawSpec = describe "fork bodies at each slope" do
  for_ forkSlopes drawSpec

drawSpec ∷ ForkSlope → Spec Unit
drawSpec fixture = describe (show fixture.fall <> " units of fall") do
  it "draws both opening miters and their strokes" $ deferred \_ →
    matchesShapes fixture Opening `shouldEqual` Right true
  it "draws both closing miters and their strokes" $ deferred \_ →
    matchesShapes fixture Closing `shouldEqual` Right true
  it "draws the second arms as separate strokes on unbroken lines"
    $ deferred \_ →
        matchesShapes fixture OpeningAndClosing `shouldEqual` Right true
  it "draws a miter on each stretch of a light line with a gap"
    $ deferred \_ →
        splitCorners fixture `shouldEqual` Right true
  it "includes both turns of each light polyline in its shapes and bounds"
    $ deferred \_ →
        polylineGeometry fixture `shouldEqual` Right
          { shapes: true, bounds: true }

polylineGeometry
  ∷ ForkSlope → Either String { shapes ∷ Boolean, bounds ∷ Boolean }
polylineGeometry fixture = do
  style ← checkedStyle fixtureSettings
  let
    stroke = strokeFor style Secondary
    frame = (frameOf fixture OpeningAndClosing) { lightArm = Just stroke }
    corners y =
      [ { from: at 0 0, corner: at run y, to: at end y, stroke }
      , { from: at run y, corner: at end y, to: at (end + run) 0, stroke }
      ]
  drawn ← lmap show
    (bodyOf style { role: Secondary, joinerRole: Connector } frame [])
  miters ← lmap show
    ( traverse (miterPolygonWith cornerScale fixture.slope)
        (Array.concatMap corners [ negate fall, fall ])
    )
  pure
    { shapes: Array.length drawn.shapes == 11
        && Array.all (flip Array.elem drawn.shapes) miters
    , bounds: drawn.bounds == box (run - 75) (negate fall - 75) (end + 75)
        (fall + 75)
    }
  where
  { fall, run } = fixture
  end = 400

splitCorners ∷ ForkSlope → Either String Boolean
splitCorners fixture = do
  style ← checkedStyle fixtureSettings
  let
    stroke = strokeFor style Secondary
    frame = frameOf fixture OpeningAndClosing
    split = frame { lightArm = Just stroke, lines = map withGap frame.lines }
    wanted = Array.concatMap (atHeight stroke) [ negate fall, fall ]
  drawn ← lmap show
    ( bodyOf style { role: Secondary, joinerRole: Connector }
        split
        []
    )
  pure (Array.dropEnd 1 drawn.primitives == wanted)
  where
  { fall, run } = fixture
  withGap line = line { gaps = [ { from: fromInt 160, to: fromInt 240 } ] }
  atHeight stroke y =
    [ CornerPrimitive
        { from: at 0 0, corner: at run y, to: at 160 y, stroke }
    , CornerPrimitive
        { from: at 240 y, corner: at 400 y, to: at (400 + run) 0, stroke }
    ]

matchesShapes ∷ ForkSlope → Sides → Either String Boolean
matchesShapes fixture sides = do
  style ← checkedStyle fixtureSettings
  drawn ← lmap show (bodyOf style roles (frameOf fixture sides) [])
  let
    stroke = strokeFor style roles.role
    joinerStroke = strokeFor style roles.joinerRole
    atHeight y =
      { opening: { from: at 0 0, corner: at run y, to: at end y, stroke }
      , closing:
          { from: at run y, corner: at end y, to: at (end + run) 0, stroke }
      , arm: { from: at end y, to: at (end + run) 0, stroke }
      }
    shapesAt y = expectedAt fixture.slope sides (atHeight y)
  lines ← lmap show (Array.concat <$> traverse shapesAt [ negate fall, fall ])
  joiner ← lmap show
    ( strokePolygonWith cornerScale fixture.slope
        { from: at joinerX (negate fall)
        , to: at joinerX fall
        , stroke: joinerStroke
        }
    )
  pure (drawn.shapes == Array.snoc lines joiner)
  where
  roles = { role: Primary, joinerRole: Connector }
  { run, fall } = fixture
  end = 400
  joinerX = if opens sides then run else end

expectedAt
  ∷ Slope
  → Sides
  → { opening ∷ Corner, closing ∷ Corner, arm ∷ Segment }
  → Either CornerPoint (Array (Array CornerPoint))
expectedAt slope sides pieces = case sides of
  Opening → joined pieces.opening
  Closing → joined pieces.closing
  OpeningAndClosing → joinedAndExtended
  where
  rectangle = strokePolygonWith cornerScale slope
  joinedAndExtended =
    Array.snoc <$> joined pieces.opening <*> rectangle pieces.arm
  joined corner = do
    first ← rectangle
      { from: corner.from, to: corner.corner, stroke: corner.stroke }
    second ← rectangle
      { from: corner.corner, to: corner.to, stroke: corner.stroke }
    miter ← miterPolygonWith cornerScale slope corner
    pure [ first, second, miter ]

frameOf ∷ ForkSlope → Sides → Frame
frameOf { slope, run, fall } sides =
  { slope
  , lightArm: Nothing
  , lines: map lineAt [ negate fall, fall ]
  , joiner: { x: joinerX, top: fromInt (negate fall), bottom: fromInt fall }
  , opening: if opens sides then Just mempty else Nothing
  , closing: if closes sides then closingApex else Nothing
  , labels: []
  , link: Nothing
  }
  where
  end = 400
  joinerX = fromInt (if opens sides then run else end)
  closingApex = Just (fromInt (end + run))
  lineAt y =
    { y: fromInt y, from: fromInt run, to: fromInt end, gaps: [], outer: true }
