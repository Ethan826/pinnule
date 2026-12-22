-- | G2e1 extension operates on the solved last stretch, carrying its
-- | entire fragment. These tests compare the two placements directly.
module Test.Features.LayoutClosingPlacement (closingPlacementSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), note)
import Data.Maybe (Maybe(..))
import Domain.Diagram
  ( Apposition(..)
  , Baseline
  , Continuation
  , Part(..)
  , Port(..)
  , Role(..)
  , Sides(..)
  , Divider(..)
  )
import Domain.Fragment (shift)
import Domain.Geometry (Offset(..), Point(..), Units, fromInt)
import Domain.Optimization.LineWidths (Location(..))
import Domain.Primitive (Pattern(..), Primitive(..), strokePattern)
import Domain.Shear (Heading(..), connectorReach, fromUnits, rayFrom)
import Domain.Translation (translatePrimitive)
import Features.Layout.Branch (partFragment)
import Features.Layout.ForkRows (wallRows)
import Features.Layout.Line (LinePlan, linePlanAt)
import Features.Layout.LinePlacement (renderedLine)
import Features.Layout.LineStretch (contentOf)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.Features.LayoutReservedPlacements (boxFragment)
import Test.Generators (at)
import Test.LayoutDiagrams (slotOf)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

closingPlacementSpec ∷ Spec Unit
closingPlacementSpec = describe "G2e1 last stretch extension" do
  it "keeps the first stretch and moves the last word and modifier together"
    $ deferred \_ →
        map extendedPlain (twoStretches (Plain (slotOf "cat" [ "the" ])))
          `shouldEqual` Right true
  it "re-centers both words and the parentheses of a simple apposition"
    $ deferred \_ → map extendedPlain (twoStretches apposed)
        `shouldEqual` Right true
  it "keeps a last fork slot's offset and undrawn gaps"
    $ deferred \_ → map extendedFork (twoStretches forked)
        `shouldEqual` Right true
  it "retains an earlier stretch grown by the least solve at the common end"
    $ deferred \_ → map grownDividers (threeStretches unit)
        `shouldEqual` Right [ fromInt 2080, fromInt 10000 ]
  it "moves the entire placed clause with the same distance as its stretch"
    $ deferred \_ → map translatedClause (planned subject [])
        `shouldEqual` Right true
  it "carries a placed clause's nonempty ray, shelf and port together"
    $ deferred \_ → reservationMoves unit `shouldEqual` Right true
  it "keeps the held line polygon out of the stretch's width"
    $ deferred \_ → do
        let bare = wallPlan (Plain (slotOf longWord []))
        let
          withClause = wallPlan
            (Plain ((slotOf longWord []) { clauses = [ relative ] }))
        -- The clause fits inside the long word's own span. A held
        -- polygon reaching the span's edge would require another hair.
        map _.width withClause `shouldEqual` map _.width bare
  where
  longWord = "extraordinarylongsubject"

-- | Each one-letter stretch has width 2080. A distance of 10000
-- | between the first and last origins grows the middle to 7920,
-- | since its width contributes in full. At E = 20000 a fresh
-- | lexicographic solve could shrink that middle stretch.
threeStretches ∷ Unit → Either String LinePlan
threeStretches _ = do
  style ← checkedStyle fixtureSettings
  lmap show
    ( linePlanAt style Primary mempty true (const rows)
        (const (partFragment style Primary))
        (word "a")
        [ next "b", next "c" ]
    )
  where
  word text = Plain (slotOf text [])
  next text = { divider: DirectObject Primary, slot: word text }
  rows = [ { first: Content 0, last: Content 2, bound: BigInt.fromInt 10000 } ]

grownDividers ∷ LinePlan → Array Units
grownDividers plan = Array.mapMaybe divider
  (plan.atWidth (fromInt 20000)).fragment.primitives
  where
  divider (SegmentPrimitive segment) = Just (rightX segment.from)
  divider _ = Nothing

twoStretches ∷ Part → Either String LinePlan
twoStretches last = planned (Plain (slotOf "see" []))
  [ { divider: DirectObject Primary, slot: last } ]

planned ∷ Part → Array Continuation → Either String LinePlan
planned first rest = do
  style ← checkedStyle fixtureSettings
  lmap show
    ( linePlanAt style Primary mempty true (const [])
        (const (partFragment style Primary))
        first
        rest
    )

wallPlan ∷ Part → Either String LinePlan
wallPlan first = do
  style ← checkedStyle fixtureSettings
  lmap show
    ( linePlanAt style Primary mempty true (wallRows wall)
        (const (partFragment style Primary))
        first
        []
    )
  where
  wall =
    { sides: Closing
    , first: true
    , last: false
    , hair: fromInt 100
    , halfJoiner: fromInt 38
    , bandHeight: fromInt 400
    , height: mempty
    }

-- | An even extension by 1000 adds 500 to the last centered stretch's
-- | offset, with every earlier stretch's placement exactly unchanged.
extendedPlain ∷ LinePlan → Boolean
extendedPlain plan = extended.primitives == before <> map moved after
  && rightX extended.anchors.right == rightX original.anchors.right <> fromInt
    1000
  where
  original = (plan.atWidth plan.width).fragment
  extended = (plan.atWidth (plan.width <> fromInt 1000)).fragment
  before = Array.take 2 original.primitives
  after = Array.drop 2 original.primitives
  moved = translatePrimitive (Offset { x: fromInt 500, y: mempty })

extendedFork ∷ LinePlan → Boolean
extendedFork plan = extended.fragment.primitives == original.fragment.primitives
  && original.gaps == extended.gaps
  && rightX extended.fragment.anchors.right ==
    rightX original.fragment.anchors.right <> fromInt 1000
  where
  original = plan.atWidth plan.width
  extended = plan.atWidth (plan.width <> fromInt 1000)

translatedClause ∷ LinePlan → Boolean
translatedClause plan =
  extended.primitives == moved.primitives
    && extended.shapes == moved.shapes
    && extended.ports == moved.ports
    && extended.rays == moved.rays
    && extended.shelf == moved.shelf
    && extended.anchors.attachments == moved.anchors.attachments
    && Array.any connector original.primitives
  where
  original = (plan.atWidth plan.width).fragment
  extended = (plan.atWidth (plan.width <> fromInt 1000)).fragment
  moved = shift (fromInt 500) original
  connector (SegmentPrimitive segment) = strokePattern segment.stroke /= Solid
  connector _ = false

-- | A placed fragment with each kind of reservation still present.
-- | The same origin moves 500 units when its stretch grows by 1000.
reservationMoves ∷ Unit → Either String Boolean
reservationMoves _ = do
  style ← checkedStyle fixtureSettings
  part ← lmap show (partFragment style Primary (Plain (slotOf "word" [])))
  content ← lmap show (contentOf style Primary mempty 0 part)
  let
    box = boxFragment style 0 500 1000 1000
    point = at 200 700
    width = fromInt 75
    piece = box
      { ports = [ point ]
      , rays = [ rayFrom Downward width point ]
      , shelf =
          [ { left: fromUnits (fromInt 100)
            , right: fromUnits (fromInt 500)
            , reach: connectorReach width
            }
          ]
      }
    prepared =
      { contents: [ content ], clauses: [ { index: 0, fragment: piece } ] }
    placed offset = note "no rendered line"
      ( renderedLine prepared []
          [ { width: BigInt.fromInt (3840 + 2 * offset)
            , offset: BigInt.fromInt offset
            }
          ]
      )
  first ← placed 560
  last ← placed 1060
  let expected = shift (fromInt 500) first.fragment
  pure
    ( not (Array.null first.fragment.rays)
        && not (Array.null first.fragment.shelf)
        && not (Array.null first.fragment.ports)
        && last.fragment.rays == expected.rays
        && last.fragment.shelf == expected.shelf
        && last.fragment.ports == expected.ports
    )

rightX ∷ Point → Units
rightX (Point point) = point.x

apposed ∷ Part
apposed = Plain
  ( (slotOf "cat" [])
      { appositive = Just
          ( SimpleApposition
              { words: NonEmptyArray.singleton "pet"
              , branches: (slotOf "pet" [ "a" ]).branches
              }
          )
      }
  )

forked ∷ Part
forked = Forked
  { role: Primary
  , joinerRole: Connector
  , sides: Opening
  , first: { first: slotOf "cat" [], rest: [] }
  , rest: NonEmptyArray.singleton
      { joiner: "and", conjunct: { first: slotOf "dog" [], rest: [] } }
  , correlative: Nothing
  , shared: []
  }

subject ∷ Part
subject = Plain ((slotOf "man" []) { clauses = [ relative ] })

relative ∷ Baseline
relative =
  { role: Secondary
  , first: Plain ((slotOf "who" []) { port = LineEnd })
  , rest:
      [ { divider: SubjectPredicate Secondary, slot: Plain (slotOf "sang" []) }
      ]
  }
