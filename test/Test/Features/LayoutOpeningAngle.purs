-- | Exact boundary and joint checks on both kinds of opening fork.
module Test.Features.LayoutOpeningAngle (openingAngleSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.Ord (abs)
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Diagram (Diagram(..), Part(..), Role(..), Sides(..))
import Domain.Geometry (toBigInt)
import Domain.Primitive (Drawing, Segment, strokeWidth)
import Features.Layout.Style (Style, StyleErrors, mkStyle)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.ForkReading (closingArms, isPrintArm, segmentsOf, xOf, yOf)
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (fixtureSettings, laidOut)
import Test.Metrics (fixedMetrics, oneLongWord)
import Test.OpeningForkReading (openingArms)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

openingAngleSpec ∷ Spec Unit
openingAngleSpec = describe "opening fork angles and heavy joints" do
  for_ [ Opening, OpeningAndClosing ] sidesSpec

sidesSpec ∷ Sides → Spec Unit
sidesSpec sides = describe (show sides) do
  it "uses gentle arms at 7.4 T and steep arms at the next even fall"
    $ deferred \_ → do
        works gentleAdvance `shouldEqual` Right (expected 3700 3885 40)
        works steepAdvance `shouldEqual` Right (expected 2805 4760 33)
  where
  works advance = joints <$> drawFork sides advance
  -- T = 1050. The gentle margin takes 1447 from each corner when
  -- the label is 1188 from the dash (including its stroke and hair).
  -- The advances put the room on the 7770-unit lattice or one unit past.
  gentleAdvance = 4876
  steepAdvance = 4877
  expected run fall setback =
    { opening: Just (twins run fall setback)
    , closing: Just (if sides == Opening then [] else twins run fall setback)
    }

-- | The squared caps are set 40 or 33 units into the line. Two 20-unit
-- | steps cover 1575/58 units and one 33-unit step covers 4200/130.
twins ∷ Int → Int → Int → Array Joint
twins run fall setback = Array.replicate 2
  { run: big run, fall: big fall, setback: big setback, width: big 75 }

type Joint = { run ∷ BigInt, fall ∷ BigInt, setback ∷ BigInt, width ∷ BigInt }

joints
  ∷ Drawing → { opening ∷ Maybe (Array Joint), closing ∷ Maybe (Array Joint) }
joints drawing =
  { opening: traverse (openingJoint separate) (openingArms drawing)
  , closing: traverse (closingJoint separate) (closingArms drawing)
  }
  where
  separate = Array.filter isPrintArm (segmentsOf drawing)

openingJoint ∷ Array Segment → Segment → Maybe Joint
openingJoint separate arm = joint arm <<< setback <$> Array.find sameArm
  separate
  where
  sameArm drawn = drawn.from == arm.from
    && compare (yOf drawn.to) (yOf drawn.from) == compare (yOf arm.to)
      (yOf arm.from)
  setback drawn = xOf drawn.to - xOf arm.to

closingJoint ∷ Array Segment → Segment → Maybe Joint
closingJoint separate arm = joint arm <<< setback <$> Array.find sameArm
  separate
  where
  sameArm drawn = drawn.to == arm.to
    && compare (yOf drawn.to) (yOf drawn.from) == compare (yOf arm.to)
      (yOf arm.from)
  setback drawn = xOf arm.from - xOf drawn.from

joint ∷ Segment → BigInt → Joint
joint arm setback =
  { run: xOf arm.to - xOf arm.from
  , fall: abs (yOf arm.to - yOf arm.from)
  , width: toBigInt (strokeWidth arm.stroke)
  , setback
  }

drawFork ∷ Sides → Int → Either String Drawing
drawFork sides advance = do
  style ← lmap show
    (mkStyle metrics fixtureSettings ∷ Either (Variant (StyleErrors ())) Style)
  laidOut style diagram
  where
  metrics = (oneLongWord 1200 "and" advance)
    { tallLetter = (fixedMetrics 1500).tallLetter }
  diagram = ClauseDiagram
    { role: Primary
    , first: Forked
        { role: Primary
        , sides
        , joinerRole: Connector
        , first: conjunct "cats"
        , rest: NonEmptyArray.singleton
            { joiner: "and", conjunct: conjunct "dogs" }
        , shared: []
        , correlative: Nothing
        }
    , rest: []
    }
  conjunct text = { first: slotOf text [], rest: [] }

big ∷ Int → BigInt
big = BigInt.fromInt
