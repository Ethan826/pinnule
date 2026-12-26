-- | Fork stacking (P2-T04 ruling 4; Phase 2 adversarial review, sections
-- | 3 and 5), on diagrams built so that each failure would show:
-- |
-- | - a short middle conjunct between two long ones on an opening fork,
-- |   the first with a slant hanging far right below the second's line:
-- |   fitted against the conjunct above alone, the third would rise into
-- |   that slant;
-- | - a short conjunct above a long one on a closing fork, the long one's
-- |   object a fork rising beside the short one: fitted without the
-- |   reserved strips, the long one's fork would rise into the columns the
-- |   short one leaves open, and the short one's line, run on to the
-- |   joiner, would cross it;
-- | - an outer line moved off its 56-unit lattice is refused by the
-- |   oracle's exact stroke check, since its arm is no longer steep; an
-- |   inner line moved so is accepted, having no arm.
module Test.Features.LayoutForkStacking (layoutForkStackingSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Diagram
  ( Port(..)
  , Branch(..)
  , Conjunct
  , Diagram(..)
  , Divider(..)
  , Part(..)
  , Role(..)
  , Sides(..)
  , Slot
  )
import Domain.Geometry (Point(..), Units, fromInt)
import Domain.Primitive (Drawing, Primitive(..), downward)
import Effect.Aff (Aff)
import Features.Layout.Style (settingsAt)
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.Features.LayoutClosingAngle (compoundRelative)
import Test.ForkReading
  ( armRuns
  , closingArms
  , joinersOf
  , labelNamed
  , separateClosingArms
  , threeFour
  )
import Test.LayoutFixtures (drawnDiagram)
import Test.Metrics (referenceMetrics)
import Test.OpeningForkReading (openingArms)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

layoutForkStackingSpec ∷ Spec Unit
layoutForkStackingSpec = describe "Features.Layout, fork stacking" do
  it "clears a short middle conjunct's neighbors by the accumulated fit"
    $ deferred \_ →
        withDrawn shortMiddle \drawing → faultsOf drawing `shouldEqual` []
  it "keeps a long conjunct's rising fork below a short one's line"
    $ deferred \_ →
        withDrawn shortAboveLong \drawing → faultsOf drawing `shouldEqual` []
  it "recognizes each fork's own arms in either nesting"
    $ deferred \_ → do
        withDrawn shortAboveLong (checkNested 2 0)
        withDrawn openingOutside (checkNested 0 2)
  it "refuses an outer line off the lattice and accepts an inner one"
    $ deferred \_ →
        withDrawn threeSubjects \drawing →
          { outer: Array.null (faultsOf (outerMoved drawing))
          , inner: Array.null (faultsOf (innerMoved drawing))
          }
            `shouldEqual` { outer: false, inner: true }
  where
  checkNested opening kept drawing =
    { closing: Array.length (closingArms drawing)
    , opening: Array.length (openingArms drawing)
    , cornered: Array.length (Array.filter threeFour (armRuns drawing))
    , faults: faultsOf drawing
    } `shouldEqual` { closing: 2, opening, cornered: kept, faults: [] }

withDrawn ∷ Diagram → (Drawing → Aff Unit) → Aff Unit
withDrawn diagram use =
  either fail use (drawnDiagram (settingsAt (fromInt 1600)) diagram)

faultsOf ∷ Drawing → Array String
faultsOf drawing = boundsFaults referenceMetrics drawing
  <> clearanceFaults referenceMetrics textGap drawing
  where
  textGap = (settingsAt (fromInt 1600)).textGap

-- | "s | x and y and z" with the predicate a fork of three parts: a long
-- | first whose last slant hangs far right, a short middle, a long last.
shortMiddle ∷ Diagram
shortMiddle = clauseWith (Plain (word "s" []))
  ( fork Opening (line (word "Wwwwwwwwwwww" deep))
      [ line (word "x" []), line (word "Wwwwwwwwwwwwwwwwwwwwww" []) ]
  )
  where
  deep = map slantOf [ "a", "b", "c", "d", "Mmmmmmmmmmmmmmmmmmmm" ]

-- | A closing subject fork joined by "&", whose label needs little room:
-- | a short first conjunct above a long one whose object is a fork of
-- | three conjuncts, rising high beside the short one.
shortAboveLong ∷ Diagram
shortAboveLong = clauseWith
  ( forkJoinedBy "&" Closing (line (word "x" []))
      [ { first: word "y" []
        , rest:
            [ { divider: DirectObject Primary
              , slot: fork Opening (line (word "Wwwwwwwwww" []))
                  [ line (word "Wwwwwwwwww" []), line (word "Mmmmm" []) ]
              }
            ]
        }
      ]
  )
  (Plain (word "v" []))

openingOutside ∷ Diagram
openingOutside = clauseWith (Plain (word "s" []))
  ( fork Opening
      { first: word "x" []
      , rest:
          [ { divider: DirectObject Primary
            , slot: Plain ((word "man" []) { clauses = [ compoundRelative ] })
            }
          ]
      }
      [ line (word "v" []) ]
  )

-- | A closing subject fork of three one-word conjuncts.
threeSubjects ∷ Diagram
threeSubjects = clauseWith
  ( fork Closing (line (word "a" []))
      [ line (word "b" []), line (word "c" []) ]
  )
  (Plain (word "v" []))

-- | The drawing with the first arm's square cap moved down one unit.
outerMoved ∷ Drawing → Drawing
outerMoved drawing = drawing
  { primitives = changedFirst movedArm drawing.primitives }
  where
  arms = separateClosingArms drawing
  movedArm primitive = case primitive of
    SegmentPrimitive arm | Array.elem arm arms → dropped arm
    _ → Nothing
  dropped arm = Just (SegmentPrimitive arm { from = down arm.from })

-- | Move the middle subject's line and its own word down one unit.
innerMoved ∷ Drawing → Drawing
innerMoved drawing = fromMaybe drawing do
  label ← labelNamed "b" drawing
  joiner ← Array.head (joinersOf drawing)
  pure (movedAll label joiner.from)
  where
  movedAll middle joiner = drawing
    { primitives = map (movedOn middle joiner) drawing.primitives }
  isInner start joiner segment = yOf segment.from == atHeight
    && yOf segment.to == atHeight
    && xOf segment.to == xOf joiner
    && xOf segment.from <= xOf start
    && xOf start <= xOf segment.to
    where
    atHeight = yOf start <> textGap
  movedOn middle joiner primitive = case primitive of
    SegmentPrimitive segment | isInner middle.start joiner segment →
      segmentDown segment
    LabelPrimitive label | label == middle && label.direction /= downward →
      labelDown label
    _ → primitive
  segmentDown segment = SegmentPrimitive segment
    { from = down segment.from, to = down segment.to }
  labelDown label = LabelPrimitive label { start = down label.start }
  textGap = (settingsAt (fromInt 1600)).textGap

-- | The primitives with the first one the function changes changed.
changedFirst
  ∷ (Primitive → Maybe Primitive) → Array Primitive → Array Primitive
changedFirst change primitives =
  case Array.findIndex isChanged primitives of
    Nothing → primitives
    Just index → Array.mapWithIndex (changedAt index) primitives
  where
  isChanged primitive = change primitive /= Nothing
  changedAt index at primitive
    | at == index = fromMaybe primitive (change primitive)
    | otherwise = primitive

down ∷ Point → Point
down (Point point) = Point point { y = point.y <> fromInt 1 }

xOf ∷ Point → Units
xOf (Point point) = point.x

yOf ∷ Point → Units
yOf (Point point) = point.y

clauseWith ∷ Part → Part → Diagram
clauseWith subject predicate = ClauseDiagram
  { role: Primary
  , first: subject
  , rest: [ { divider: SubjectPredicate Primary, slot: predicate } ]
  }

fork ∷ Sides → Conjunct → Array Conjunct → Part
fork = forkJoinedBy "and"

-- | A fork whose every gap the word given labels.
forkJoinedBy ∷ String → Sides → Conjunct → Array Conjunct → Part
forkJoinedBy joiner sides first rest = Forked
  { role: Primary
  , joinerRole: Connector
  , sides
  , first
  , rest: fromMaybe (NonEmptyArray.singleton (gap first)) gaps
  , correlative: Nothing
  , shared: []
  }
  where
  gaps = NonEmptyArray.fromArray (map gap rest)
  gap conjunct = { joiner, conjunct }

line ∷ Slot → Conjunct
line first = { first, rest: [] }

word ∷ String → Array Branch → Slot
word text branches =
  { words: NonEmptyArray.singleton text
  , branches
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }

slantOf ∷ String → Branch
slantOf text = Slant { role: Secondary, word: text, dependents: [] }
