-- | Read a bare opening fork from its drawn line ends and joiner.
module Test.Features.LayoutOpeningFork (openingForkSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.String (Pattern(..), split)
import Data.Traversable (traverse)
import Domain.Diagram (Diagram(..), Part(..), Role(..), Sides(..))
import Domain.Primitive (Drawing, directionX, directionY)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.ForkReading (joinersOf, labelNamed, xOf, yOf)
import Test.Format.Svg.Fixtures (documentOf, render, style)
import Test.LayoutDiagrams (isLevel, segmentsOf, slotOf)
import Test.LayoutFixtures (drawnDiagram, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

openingForkSpec ∷ Spec Unit
openingForkSpec = describe "opening forks from the dashed line" do
  it "starts both lines on the dash and keeps their own lengths"
    $ deferred \_ →
        map spans (draw Opening) `shouldEqual`
          Right (Just (expected [ 4960, 9760 ]))
  it "starts both lines on one dash and gives them the common length"
    $ deferred \_ →
        map spans (draw OpeningAndClosing) `shouldEqual`
          Right (Just (expected [ 9760, 9760 ]))
  it "uses a gentle depth of 5922 and reads and upward" $ deferred \_ →
    map joinerFacts (draw Opening) `shouldEqual`
      Right (Just { depth: big 5922, direction: { x: 0, y: -1 } })
  it "writes two four-point polylines when both sides of a light line turn"
    $ deferred \_ →
        map polylineSizes (drawnDiagram fixtureSettings light) `shouldEqual`
          Right [ 4, 4 ]
  where
  draw = drawnDiagram fixtureSettings <<< diagram
  light = diagramWith Secondary OpeningAndClosing
  expected lengths =
    { starts: [ zero, zero ]
    , lengths: map big lengths
    , dashEnds: true
    , dashCount: 1
    }

-- | The words advance 3840 and 8640, each with 560 padding at each
-- | end. The arm's label has advance 2880 and far edge 1258. Its
-- | depth from a corner is ceil((42 × 1258 + 29 × 275) / 40) =
-- | 1521. The room 5922 is already on the 42-unit lattice.
diagram ∷ Sides → Diagram
diagram = diagramWith Primary

diagramWith ∷ Role → Sides → Diagram
diagramWith role sides = ClauseDiagram { role, first: Forked fork, rest: [] }
  where
  fork =
    { role
    , joinerRole: Connector
    , sides
    , first: conjunct "cats"
    , rest: NonEmptyArray.singleton
        { joiner: "and", conjunct: conjunct "elephants" }
    , correlative: Nothing
    , shared: []
    }
  conjunct text = { first: slotOf text [], rest: [] }

spans
  ∷ Drawing
  → Maybe
      { starts ∷ Array BigInt
      , lengths ∷ Array BigInt
      , dashEnds ∷ Boolean
      , dashCount ∷ Int
      }
spans drawing = do
  joiner ← Array.head (joinersOf drawing)
  lines ← traverse lineUnder [ "cats", "elephants" ]
  pure
    { starts: map (startAt joiner.from) lines
    , lengths: map lineLength lines
    , dashEnds: map (yOf <<< _.from) lines ==
        map yOf [ joiner.from, joiner.to ]
    , dashCount: Array.length (joinersOf drawing)
    }
  where
  lineUnder word = do
    label ← labelNamed word drawing
    Array.find (under label.start) (segmentsOf drawing)
  under start line = isLevel line && yOf line.from == yOf start + big 400
    && xOf line.from <= xOf start
    && xOf start <= xOf line.to
  startAt point line = xOf line.from - xOf point
  lineLength line = xOf line.to - xOf line.from

joinerFacts
  ∷ Drawing → Maybe { depth ∷ BigInt, direction ∷ { x ∷ Int, y ∷ Int } }
joinerFacts drawing = do
  joiner ← Array.head (joinersOf drawing)
  label ← labelNamed "and" drawing
  pure
    { depth: yOf joiner.to - yOf joiner.from
    , direction:
        { x: directionX label.direction, y: directionY label.direction }
    }

big ∷ Int → BigInt
big = BigInt.fromInt

polylineSizes ∷ Drawing → Array Int
polylineSizes drawing = Array.mapMaybe size elements
  where
  svg = documentOf (render style (Just drawing))
  elements = Array.drop 1 (split (Pattern "<polyline points=\"") svg)
  size element = Array.length <<< split (Pattern " ")
    <$> Array.head (split (Pattern "\"") element)
