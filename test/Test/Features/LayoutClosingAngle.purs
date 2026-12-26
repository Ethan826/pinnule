-- | The arm angle at the exact tall-letter boundary, read from strokes.
module Test.Features.LayoutClosingAngle
  ( closingAngleSpec
  , compoundRelative
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Diagram
  ( Diagram(..)
  , Baseline
  , Divider(..)
  , Part(..)
  , Port(..)
  , Role(..)
  , Sides(..)
  )
import Domain.Geometry (toBigInt)
import Domain.Primitive
  ( Drawing
  , Pattern(..)
  , strokePattern
  , strokeWidth
  )
import Features.Layout.Style (Style, StyleErrors, mkStyle)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.ForkReading
  ( closingArms
  , cornersOf
  , isPrintArm
  , joinersOf
  , labelNamed
  , levelSolid
  , separateClosingArms
  , xOf
  , yOf
  )
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (drawnDiagram, fixtureSettings, laidOut)
import Test.Metrics (fixedMetrics, oneLongWord)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

closingAngleSpec ∷ Spec Unit
closingAngleSpec = describe "closing fork arm angles and frames" do
  it "uses gentle light arms at exactly 7.4 T and steep arms one step over"
    $ deferred \_ → do
        boundary 4876 `shouldEqual` Right
          (Just { fall: big 3885, run: big 3700 })
        boundary 4877 `shouldEqual` Right
          (Just { fall: big 4760, run: big 2805 })
  it "keeps correlative rooms and centers labels at both angles"
    $ deferred \_ → do
        correlative 1000 `shouldEqual` Right
          ( Just
              { height: big 1806
              , apex: big 3733
              , corner: big 2873
              , first: big (-500)
              , second: big (-5)
              }
          )
        correlative 8000 `shouldEqual` Right
          ( Just
              { height: big 8400
              , apex: big 3855
              , corner: big 1380
              , first: big (-4000)
              , second: big (-5)
              }
          )

  it "miters the light lines and arms of a relative clause's compound subject"
    $ deferred \_ →
        map relativeJoints (drawnDiagram fixtureSettings withRelative)
          `shouldEqual` Right { corners: [ big 75, big 75 ], separate: 0 }
  it "hides both square caps by the least lattice setback at either angle"
    $ deferred \_ → do
        setbacks 4876 Nothing `shouldEqual` Right
          [ Just (big 40), Just (big 40) ]
        setbacks 4877 Nothing `shouldEqual` Right
          [ Just (big 33), Just (big 33) ]
        setbacks 8000 (Just "Both")
          `shouldEqual` Right [ Just (big 33), Just (big 33) ]

-- | "Whom James and John saw", with a simple object holding the port.
compoundRelative ∷ Baseline
compoundRelative =
  { role: Secondary
  , first: Forked
      { role: Secondary
      , sides: Closing
      , joinerRole: Connector
      , first: conjunct "James"
      , rest: NonEmptyArray.singleton
          { joiner: "and", conjunct: conjunct "John" }
      , shared: []
      , correlative: Nothing
      }
  , rest:
      [ { divider: SubjectPredicate Secondary, slot: Plain (slotOf "saw" []) }
      , { divider: DirectObject Secondary
        , slot: Plain ((slotOf "whom" []) { port = LineEnd })
        }
      ]
  }
  where
  conjunct text = { first: slotOf text [], rest: [] }

relativeJoints ∷ Drawing → { corners ∷ Array BigInt, separate ∷ Int }
relativeJoints drawing =
  { corners: map (toBigInt <<< strokeWidth <<< _.stroke) corners
  , separate: Array.length (separateClosingArms drawing)
  }
  where
  corners = Array.filter turnsIntoArm (cornersOf drawing)
  turnsIntoArm corner = yOf corner.from == yOf corner.corner && isPrintArm
    { from: corner.corner, to: corner.to, stroke: corner.stroke }

-- | With width 75, the square cap projects 1575/58 units right at
-- | the gentle angle, so two 20-unit runs are needed. At the steep
-- | angle it projects 4200/130, requiring one 33-unit run.
-- | The starts are 42 or 56 units from the 150-unit line's center.
setbacks ∷ Int → Maybe String → Either String (Array (Maybe BigInt))
setbacks advance link = do
  style ← styleFor "and" advance
  drawing ← laidOut style (twoLines "and" link)
  pure (map (setbackAt drawing) (separateClosingArms drawing))
  where
  setbackAt drawing arm = do
    line ← Array.find (runsThrough arm) (levelSolid drawing)
    let rise = absolute (yOf line.to - yOf arm.from)
    if big 2 * rise < toBigInt (strokeWidth line.stroke) then
      Just (runBehind line arm)
    else Nothing
  runBehind line arm = xOf line.to - xOf arm.from
  runsThrough arm line =
    xOf line.from <= xOf arm.from && xOf line.to >= xOf arm.from
      && (xOf arm.to - xOf arm.from) * (yOf line.to - yOf arm.from)
        == (yOf arm.to - yOf arm.from) * (xOf line.to - xOf arm.from)
  absolute value = max value (negate value)

-- | "The man whom James and John saw ran." The fork's subject lines
-- | have Secondary weight.
withRelative ∷ Diagram
withRelative = ClauseDiagram
  { role: Primary
  , first: Plain ((slotOf "man" [ "The" ]) { clauses = [ compoundRelative ] })
  , rest:
      [ { divider: SubjectPredicate Primary, slot: Plain (slotOf "ran" []) } ]
  }

-- | T is 1050, so the boundary is 7770 or 185 even steps.
-- | The gentle arm needs 1447 units from each corner. One more
-- | unit of label advance gives a gentle trial of 7812. The steep
-- | arm needs 2287 from each corner, so 9451 rounds up to 9520.
boundary ∷ Int → Either String (Maybe { fall ∷ BigInt, run ∷ BigInt })
boundary advance = do
  style ← styleFor "and" advance
  drawing ← laidOut style (twoLines "and" Nothing)
  pure do
    joiner ← Array.head (joinersOf drawing)
    arm ← Array.find (armAt joiner.to joiner.from) (closingArms drawing)
    pure { fall: yOf arm.to - yOf arm.from, run: xOf arm.to - xOf arm.from }
  where
  armAt bottom top segment = segment.from == top && xOf segment.to > xOf top
    && big 2 * yOf segment.to == yOf top + yOf bottom
    && toBigInt (strokeWidth segment.stroke) == big 75
    && strokePattern segment.stroke == Solid

-- | The gentle gap rounds 1775 (the lower word's 1600-unit rise,
-- | the upper line's 75-unit half-stroke and a 100-unit hair) to 1806.
-- | The full text boxes extend 1338 and 3538 past the joiner. With
-- | advances 1000 and 10, the correlative binds the gentle apex:
-- | 3538 + ceil((40 × 5 + 7975) / 42) = 3733. With advance 8000,
-- | the conjunction binds: 1338 + ceil((66 × 4000 + 17875) / 112)
-- | = 3855. The dashed link gives a smaller bound in both cases.
correlative
  ∷ Int
  → Either String
      ( Maybe
          { height ∷ BigInt
          , apex ∷ BigInt
          , corner ∷ BigInt
          , first ∷ BigInt
          , second ∷ BigInt
          }
      )
correlative advance = do
  style ← styleFor "x" advance
  drawing ← laidOut style (twoLines "x" (Just "Both"))
  pure do
    joiner ← Array.head (joinersOf drawing)
    arm ← Array.head (closingArms drawing)
    first ← labelNamed "x" drawing
    second ← labelNamed "Both" drawing
    pure
      { height: yOf joiner.to - yOf joiner.from
      , apex: xOf arm.to - xOf joiner.from
      , corner: xOf arm.from - xOf joiner.from
      , first: yOf first.start - yOf arm.to
      , second: yOf second.start - yOf arm.to
      }

styleFor ∷ String → Int → Either String Style
styleFor label advance = lmap show
  (mkStyle metrics fixtureSettings ∷ Either (Variant (StyleErrors ())) Style)
  where
  metrics = (oneLongWord 1200 label advance)
    { tallLetter = (fixedMetrics 1500).tallLetter }

twoLines ∷ String → Maybe String → Diagram
twoLines joiner linkLabel = ClauseDiagram
  { role: Primary
  , first: Forked
      { role: Primary
      , joinerRole: Connector
      , sides: Closing
      , first: { first: slotOf "cats" [], rest: [] }
      , rest: NonEmptyArray.singleton
          { joiner, conjunct: { first: slotOf "dogs" [], rest: [] } }
      , correlative: linkLabel
      , shared: []
      }
  , rest:
      [ { divider: SubjectPredicate Primary, slot: Plain (slotOf "run" []) } ]
  }

big ∷ Int → BigInt
big = BigInt.fromInt
