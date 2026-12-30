-- | Each fixed-angle frame keeps its slope across stacking,
-- | remeasurement and drawing. Its six-unit label room fits within
-- | two falls of every test slope.
module Test.Features.LayoutForkSlopeFlow (forkSlopeFlowSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Foldable (fold, for_)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Fork, Role(..), Sides(..))
import Domain.Extent (CornerPoint)
import Domain.Geometry (Box, Point(..), Units, boxOf, fromInt, negateUnits)
import Domain.Primitive (downward)
import Domain.Slope (Dimensions, cornerScale, dimensions)
import Features.Layout.ForkDraw (bodyOf)
import Features.Layout.ForkArm (ArmLayout(..), stackDetails)
import Features.Layout.ForkHeights (settledConjuncts, stackedFrame)
import Features.Layout.Line (Measured)
import Features.Layout.StrokePolygon (strokePolygonWith)
import Features.Layout.Style (Settings, Style, strokeFor)
import Test.Deferred (deferred)
import Test.Features.LayoutForkSlopeFixtures
  ( ForkSlope
  , forkSlopes
  , labelOfWidth
  , spacing
  )
import Test.Features.LayoutReservedPlacements (boxFragment)
import Test.Generators (at)
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

forkSlopeFlowSpec ∷ Spec Unit
forkSlopeFlowSpec = describe "fork slope through remeasurement and drawing" do
  for_ forkSlopes flowSpec

flowSpec ∷ ForkSlope → Spec Unit
flowSpec fixture = describe (show fixture.fall <> " units of fall") do
  it "stacks at the closing depth required by the label room" $ deferred \_ →
    map _.floors (result unit) `shouldEqual`
      Right [ mempty, fromInt fixture.settledDepth ]
  it "remeasures both conjuncts at heights from the slope's apex"
    $ deferred \_ →
        map _.measured (result unit) `shouldEqual` Right
          { rounds: 2, words: map wordsAt [ negateUnits half, half ] }
  it "puts the slope and its apex into the frame" $ deferred \_ →
    map _.framed (result unit) `shouldEqual` Right
      { slope: { run: fixture.run, fall: fixture.fall, length: fixture.length }
      , heights: [ negateUnits half, half ]
      , apex: Just (fromInt apex)
      }
  it "draws the upper arm from the settled closing corner" $ deferred \_ →
    (result unit >>= _.drawn) `shouldEqual` Right true
  where
  result _ = flow fixture
  half = fromInt (fixture.settledDepth / 2)
  apex = spanEnd + fixture.run * (fixture.settledDepth / (2 * fixture.fall))

flow
  ∷ ForkSlope
  → Either String
      { floors ∷ Array Units
      , measured ∷ { rounds ∷ Int, words ∷ Array (Maybe Box) }
      , framed ∷
          { slope ∷ Dimensions, heights ∷ Array Units, apex ∷ Maybe Units }
      , drawn ∷ Either String Boolean
      }
flow fixture = do
  style ← checkedStyle settings
  let
    stacking =
      { style
      , arms: CornerArms fixture.slope
      , fork
      , spacing
      , written:
          { joiners: [ labelOfWidth 29 ]
          , correlative: Nothing
          , direction: downward
          }
      }
    measure = Right <<< measuredAt style
  settled ← lmap show
    (settledConjuncts stacking true measure (measuredAt style []))
  let frame = stackedFrame stacking settled
  pure
    { floors: (stackDetails settled.stack).offsets
    , measured:
        { rounds: settled.rounds
        , words: map _.words (NonEmptyArray.toArray settled.conjuncts)
        }
    , framed:
        { slope: dimensions frame.slope
        , heights: map _.y frame.lines
        , apex: frame.closing
        }
    , drawn: do
        drawn ← lmap show
          ( bodyOf style { role: fork.role, joinerRole: fork.joinerRole } frame
              []
          )
        polygon ← lmap show (upperArm style fixture)
        pure (Array.elem polygon drawn.shapes)
    }

settings ∷ Settings
settings = fixtureSettings
  { lines = fixtureSettings.lines
      { primary = { width: fromInt 2, dashed: false } }
  }

upperArm ∷ Style → ForkSlope → Either CornerPoint (Array CornerPoint)
upperArm style { slope, run, fall, settledDepth } =
  strokePolygonWith cornerScale slope
    { from: at spanEnd (negate half)
    , to: at (spanEnd + run * (half / fall)) 0
    , stroke: strokeFor style Primary
    }
  where
  half = settledDepth / 2

-- | Keep a witness of the height supplied to the measure. The fragment
-- | itself stays at y = 0, as required by the stacking.
measuredAt ∷ Style → Array Units → NonEmptyArray Measured
measuredAt style heights = NonEmptyArray.cons' (measured 0) [ measured 1 ]
  where
  measured index =
    { fragment: boxFragment style 0 0 spanEnd 1
    , gaps: []
    , words: wordsAt (Array.index heights index # fold)
    , branches: []
    }

wordsAt ∷ Units → Maybe Box
wordsAt y = Just (boxOf position position)
  where
  position = Point { x: mempty, y }

spanEnd ∷ Int
spanEnd = 400

fork ∷ Fork
fork =
  { role: Primary
  , joinerRole: Connector
  , sides: Closing
  , first: { first: slotOf "powers" [], rest: [] }
  , rest: NonEmptyArray.singleton
      { joiner: "and", conjunct: { first: slotOf "forces" [], rest: [] } }
  , correlative: Nothing
  , shared: []
  }
