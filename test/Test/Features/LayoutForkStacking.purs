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
-- | - an outer line moved off the 4-unit lattice is refused by the
-- |   oracle's 3:4 check, since its arm is then no multiple of (3, 4); an
-- |   inner line moved so is accepted, having no arm.
module Test.Features.LayoutForkStacking (layoutForkStackingSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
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
import Domain.Geometry (Point(..), Units, fromInt, negateUnits)
import Domain.Primitive (Drawing, Primitive(..))
import Effect.Aff (Aff)
import Features.Layout.Style (settingsAt)
import Test.Deferred (deferred)
import Test.DrawingChecks (boundsFaults, clearanceFaults)
import Test.LayoutFixtures (drawnDiagram)
import Test.Metrics (referenceMetrics)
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
  it "refuses an outer line off the lattice and accepts an inner one"
    $ deferred \_ →
        withDrawn threeSubjects \drawing →
          { outer: Array.null (faultsOf (outerMoved drawing))
          , inner: Array.null (faultsOf (innerMoved drawing))
          }
            `shouldEqual` { outer: false, inner: true }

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

-- | A closing subject fork of three one-word conjuncts.
threeSubjects ∷ Diagram
threeSubjects = clauseWith
  ( fork Closing (line (word "a" []))
      [ line (word "b" []), line (word "c" []) ]
  )
  (Plain (word "v" []))

-- | The drawing with the first outer line's corner moved down one unit.
outerMoved ∷ Drawing → Drawing
outerMoved drawing = drawing
  { primitives = changedFirst movedCorner drawing.primitives }
  where
  movedCorner primitive = case primitive of
    CornerPrimitive corner | levelFirst corner → Just (cornerDown corner)
    _ → Nothing
  levelFirst corner = yOf corner.from == yOf corner.corner
  cornerDown corner = CornerPrimitive corner
    { from = down corner.from, corner = down corner.corner }

-- | The drawing with the inner conjunct, a level stroke from x = 0 off
-- | the apex's height and the word standing on it, moved down one unit.
innerMoved ∷ Drawing → Drawing
innerMoved drawing =
  maybe drawing movedAll (Array.findMap innerLine drawing.primitives)
  where
  movedAll y = drawing { primitives = map (movedOn y) drawing.primitives }
  innerLine primitive = case primitive of
    SegmentPrimitive segment | isInner segment → Just (yOf segment.from)
    _ → Nothing
  isInner segment = yOf segment.from == yOf segment.to
    && yOf segment.from /= fromInt 0
    && xOf segment.from == fromInt 0
  movedOn y primitive = case primitive of
    SegmentPrimitive segment | isInner segment && yOf segment.from == y →
      segmentDown segment
    LabelPrimitive label | yOf label.start == y <> negateUnits textGap →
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
