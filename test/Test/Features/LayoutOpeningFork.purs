-- | Read a bare opening fork from its drawn line ends and joiner.
module Test.Features.LayoutOpeningFork (openingForkSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.String (Pattern(..), split)
import Data.Traversable (traverse)
import Domain.Diagram
  ( Diagram(..)
  , Divider(..)
  , Fork
  , Part(..)
  , Role(..)
  , Sides(..)
  )
import Domain.Primitive (Drawing, directionX, directionY)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.ForkReading (joinersOf, labelNamed, xOf, yOf)
import Test.ForkReading as ForkReading
import Test.Format.Svg.Fixtures (documentOf, render, style)
import Test.LayoutDiagrams (isLevel, segmentsOf, slotOf)
import Test.LayoutFixtures (drawnDiagram, fixtureSettings)
import Test.OpeningForkReading (openingArms)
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
  it "centers the label with equal clearance from both lines and arms"
    $ deferred \_ →
        map centeredClearances (draw Opening) `shouldEqual`
          Right (Just (map big [ 100, 1346, 1346, 8004, 8004 ]))
  it "draws each light opening line and its arm as one corner"
    $ deferred \_ →
        map lightCorners
          (drawnDiagram fixtureSettings (diagramWith Secondary Opening))
          `shouldEqual` Right { corners: 2, arms: 2, separate: 0 }
  it "writes two four-point polylines when both sides of a light line turn"
    $ deferred \_ →
        map polylineSizes (drawnDiagram fixtureSettings light) `shouldEqual`
          Right [ 4, 4 ]
  it "keeps one corner on each stretch split by a real inner fork"
    $ deferred \_ →
        map splitCorners (drawnDiagram fixtureSettings nestedLight)
          `shouldEqual` Right (Just { opening: 1, closing: 1 })
  where
  draw = drawnDiagram fixtureSettings <<< diagram
  light = diagramWith Secondary OpeningAndClosing
  expected lengths =
    { starts: [ zero, zero ]
    , lengths: map big lengths
    , dashEnds: true
    , dashCount: 1
    }

lightCorners ∷ Drawing → { corners ∷ Int, arms ∷ Int, separate ∷ Int }
lightCorners drawing =
  { corners: Array.length (ForkReading.cornersOf drawing)
  , arms: Array.length (openingArms drawing)
  , separate: Array.length (Array.filter ForkReading.isPrintArm separate)
  }
  where
  separate = ForkReading.segmentsOf drawing

-- | The words advance 3840 and 8640, each with 560 padding at each
-- | end. The arm's label has advance 2880 and far edge 1258. Its
-- | depth from a corner is ceil((42 × 1258 + 29 × 275) / 40) =
-- | 1521. The room 5922 is already on the 42-unit lattice.
diagram ∷ Sides → Diagram
diagram = diagramWith Primary

diagramWith ∷ Role → Sides → Diagram
diagramWith role sides =
  ClauseDiagram { role, first: Forked (bare role sides), rest: [] }

bare ∷ Role → Sides → Fork
bare role sides =
  { role
  , joinerRole: Connector
  , sides
  , first: conjunct "cats"
  , rest: NonEmptyArray.singleton
      { joiner: "and", conjunct: conjunct "elephants" }
  , correlative: Nothing
  , shared: []
  }
  where
  conjunct text = { first: slotOf text [], rest: [] }

nestedLight ∷ Diagram
nestedLight = ClauseDiagram { role: Secondary, first: Forked split, rest: [] }
  where
  outer = bare Secondary OpeningAndClosing
  inner = (bare Secondary OpeningAndClosing)
    { first = { first: slotOf "bears" [], rest: [] } }
  split = outer
    { first = outer.first
        { rest =
            [ { divider: DirectObject Secondary, slot: Forked inner }
            , { divider: Complement Secondary, slot: Plain (slotOf "safe" []) }
            ]
        }
    }

splitCorners ∷ Drawing → Maybe { opening ∷ Int, closing ∷ Int }
splitCorners drawing = do
  -- The first joiner emitted is the inner one, from the conjunct's parts.
  inner ← Array.head (joinersOf drawing)
  outer ← Array.find (_ /= inner) (joinersOf drawing)
  innerStart ← Array.find ((_ == inner.from) <<< _.to) (openingArms drawing)
  innerEnd ← Array.find (onInnerHeight inner) (ForkReading.closingArms drawing)
  let
    upper = yOf outer.from
    turns = Array.filter ((_ == upper) <<< yOf <<< _.corner)
      (ForkReading.cornersOf drawing)
  pure
    { opening: Array.length (Array.filter (endsAt innerStart.from) turns)
    , closing: Array.length (Array.filter (startsAt innerEnd.to) turns)
    }
  where
  onInnerHeight dash arm = yOf arm.from == yOf dash.from
  endsAt point turn = turn.to == point
  startsAt point turn = turn.from == point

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

-- The baseline starts 4401 below the first corner. The 2880-unit advance
-- puts the top 1521 below it and leaves 1521 below the baseline. The stroke
-- and hair take 175 at each line. In units of twice the arm length, each
-- normal clearance is 40 × 1521 − 42 × 1258, with 7975 required.
centeredClearances ∷ Drawing → Maybe (Array BigInt)
centeredClearances drawing = do
  joiner ← Array.head (joinersOf drawing)
  label ← labelNamed "and" drawing
  let
    inset = xOf joiner.from - xOf label.start
    above = yOf label.start - big 2880 - yOf joiner.from
    below = yOf joiner.to - yOf label.start
    normal depth = big 40 * depth - big 42 * (inset + big 1120)
  pure
    [ inset - big 38
    , above - big 175
    , below - big 175
    , normal above
    , normal below
    ]

big ∷ Int → BigInt
big = BigInt.fromInt

polylineSizes ∷ Drawing → Array Int
polylineSizes drawing = Array.mapMaybe size elements
  where
  svg = documentOf (render style (Just drawing))
  elements = Array.drop 1 (split (Pattern "<polyline points=\"") svg)
  size element = Array.length <<< split (Pattern " ")
    <$> Array.head (split (Pattern "\"") element)
