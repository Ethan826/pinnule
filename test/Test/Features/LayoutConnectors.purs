-- | Placing pending clauses (P3-T02a rulings 4 and 5), on levels built
-- | from real slots (`Test.ConnectorLevels`) and synthetic clauses
-- | (`Test.ConnectorClauses`), each result checked apart from layout's
-- | code (`Test.ConnectorPlaced`).
module Test.Features.LayoutConnectors
  ( layoutConnectorsSpec
  , sideBySide
  , menAndChairs
  , word
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), note)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Branch(..), Part(..), Port(..), Role(..), Slot)
import Domain.Fragment (Fragment, overlayAll)
import Domain.Geometry (Point(..), fromInt)
import Domain.Shear (Heading(..), rayFrom, shearPoint)
import Test.Features.LayoutReservedPlacements (connectorWidth)
import Features.Layout.Branch (partFragment)
import Features.Layout.Connector
  ( ConnectorFailure(..)
  , connectorFailure
  , placePending
  , withPending
  )
import Features.Layout.Style (Style)
import Test.ConnectorClauses (ClauseShape, clauseFragment)
import Test.ConnectorLevels (SlotPlan, levelOf)
import Test.ConnectorPlaced
  ( Checked
  , Failure
  , described
  , faultsOf
  , latticeFaults
  , placedWithAnchors
  )
import Test.Deferred (deferred)
import Test.LayoutFixtures (referenceStyle)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutConnectorsSpec ∷ Spec Unit
layoutConnectorsSpec = describe "Features.Layout.Connector" do
  it "places two clauses side by side, the left one wide, uncrossed"
    $ deferred \_ →
        (faultsOf referenceMetrics <<< _.placed <$> placed sideBySide)
          `shouldEqual` Right { faults: [], connectors: 2 }
  it "places clauses on anchors at two depths, uncrossed"
    $ deferred \_ →
        (faultsOf referenceMetrics <<< _.placed <$> placed menAndChairs)
          `shouldEqual` Right { faults: [], connectors: 2 }
  it "hangs every connector on the lattice, from its anchor to its port"
    $ deferred \_ → (latticeFaults <$> placed sideBySide)
        `shouldEqual` Right { faults: [], connectors: 2 }
  it "refuses a second clause on one anchor, by name"
    $ deferred \_ → secondOnOneAnchor unit
        `shouldEqual` Right (Left (twoOn anchorPoint))
  it "refuses a second clause in one anchor's column, by name"
    $ deferred \_ → secondInOneColumn unit
        `shouldEqual` Right (Left (twoOn columnPoint))
  it "refuses to place two clauses pending on one anchor, by name"
    $ deferred \_ → placedTwoOnOneAnchor unit
        `shouldEqual` Right (Left (twoOn anchorPoint))
  it "keeps a pending clause it was not asked to place"
    $ deferred \_ → (keptOf <$> keptLevel unit) `shouldEqual` Right 1
  it "refuses an overlaid level with two clauses in one column, one asked"
    $ deferred \_ → placedOneOfOneColumn unit
        `shouldEqual` Right (Left (twoOn columnPoint))
  it "refuses a connector across a ray the level keeps, by name"
    $ deferred \_ → connectorAcross unit
        `shouldEqual` Right
          (Left (connectorFailure (ConnectorCrossesRay anchorPoint)))
  it "keeps the shelf interval and the ray of a clause it did not place"
    $ deferred \_ → keptReserves unit
        `shouldEqual` Right { interval: true, ray: true }

-- | "Men who … sat": two slots, each with a clause, the left one wide.
sideBySide ∷ Array SlotPlan
sideBySide =
  [ planned (word "Men") "Men"
      { word: "who", width: 3000, right: 14000, depth: 2400 }
  , planned (word "sat") "sat"
      { word: "it", width: 2000, right: 1000, depth: 1600 }
  ]

-- | "Men who wrote long letters sat on chairs that broke": one anchor on
-- | the baseline and one on the phrase's horizontal, deeper.
menAndChairs ∷ Array SlotPlan
menAndChairs =
  [ planned (word "Men") "Men"
      { word: "who", width: 3000, right: 14000, depth: 2400 }
  , planned (onChairs "sat") "chairs"
      { word: "that", width: 2000, right: 3000, depth: 1600 }
  ]

placed ∷ Array SlotPlan → Either String Checked
placed plans = do
  style ← force referenceStyle
  placedWithAnchors style referenceMetrics plans

planned ∷ Slot → String → ClauseShape → SlotPlan
planned slot under shape = { slot, clause: Just { under, shape } }

word ∷ String → Slot
word text =
  { words: NonEmptyArray.singleton text
  , branches: []
  , appositive: Nothing
  , clauses: []
  , port: NoPort
  }

-- | The verb with "on chairs" hanging from it.
onChairs ∷ String → Slot
onChairs verb = (word verb)
  { branches =
      [ Phrase
          { role: Secondary
          , preposition: "on"
          , dependents: []
          , object: Plain (word "chairs")
          , phraseDependents: []
          }
      ]
  }

twoOn ∷ Point → Failure
twoOn = connectorFailure <<< TwoClausesOnOneAnchor

-- | Where the clauses on one anchor hang from: on the line, under "Men".
anchorPoint ∷ Point
anchorPoint = Point { x: fromInt 600, y: fromInt 0 }

oneClause ∷ Style → Either String Fragment
oneClause style = clauseFragment style
  { word: "who", width: 3000, right: 2000, depth: 1600 }

menFragment ∷ Style → Either String Fragment
menFragment style = lmap show
  (_.fragment <$> partFragment style Primary (Plain (word "Men")))

-- | A second clause pending on the anchor of the first.
secondOnOneAnchor ∷ Unit → Either String (Either Failure Fragment)
secondOnOneAnchor _ = do
  style ← force referenceStyle
  men ← menFragment style
  clause ← oneClause style
  first ← lmap described (withPending style anchorPoint clause men)
  pure (withPending style anchorPoint clause first)

-- | Another point in the column of `anchorPoint`: one step of (33, 56)
-- | down from it, the same u (review 1, F5).
columnPoint ∷ Point
columnPoint = Point { x: fromInt 633, y: fromInt 56 }

-- | A second clause pending at another anchor in the first's column.
secondInOneColumn ∷ Unit → Either String (Either Failure Fragment)
secondInOneColumn _ = do
  style ← force referenceStyle
  men ← menFragment style
  clause ← oneClause style
  first ← lmap described (withPending style anchorPoint clause men)
  pure (withPending style columnPoint clause first)

-- | Two fragments, each with a clause pending on the same point, drawn
-- | together, then placed.
placedTwoOnOneAnchor ∷ Unit → Either String (Either Failure Fragment)
placedTwoOnOneAnchor _ = do
  style ← force referenceStyle
  men ← menFragment style
  clause ← oneClause style
  first ← lmap described (withPending style anchorPoint clause men)
  let both = overlayAll first.anchors (NonEmptyArray.cons' first [ first ])
  pure (placePending style [ anchorPoint ] both)

-- | The level of `sideBySide` with only its first clause placed.
keptLevel ∷ Unit → Either String Fragment
keptLevel _ = do
  style ← force referenceStyle
  built ← levelOf style referenceMetrics sideBySide
  first ← note "no anchor" (Array.head built.anchors)
  lmap described (placePending style [ first ] built.level)

keptOf ∷ Fragment → Int
keptOf fragment = Array.length fragment.pending

-- | Two fragments, one with a clause pending at `anchorPoint` and one at
-- | `columnPoint`, the same u, drawn together; only the first is asked
-- | for (review 2, N1).
placedOneOfOneColumn ∷ Unit → Either String (Either Failure Fragment)
placedOneOfOneColumn _ = do
  style ← force referenceStyle
  men ← menFragment style
  clause ← oneClause style
  first ← lmap described (withPending style anchorPoint clause men)
  second ← lmap described (withPending style columnPoint clause men)
  let both = overlayAll first.anchors (NonEmptyArray.cons' first [ second ])
  pure (placePending style [ anchorPoint ] both)

-- | A clause pending at `anchorPoint`, u = 600, and a ray of the level up
-- | from (2958, 4000), a unit beyond u = 600 (review 2, N2): the drop takes the
-- | clause below the ray's start, and its connector, from the anchor
-- | down to the port, runs up the ray's column above it.
connectorAcross ∷ Unit → Either String (Either Failure Fragment)
connectorAcross _ = do
  style ← force referenceStyle
  men ← menFragment style
  clause ← oneClause style
  level ← lmap described (withPending style anchorPoint clause men)
  let
    up = rayFrom Upward (connectorWidth style)
      (Point { x: fromInt 2958, y: fromInt 4000 })
  pure
    (placePending style [ anchorPoint ] level { rays = level.rays <> [ up ] })

-- | Whether the clause of `sideBySide` left pending keeps, once the
-- | first is placed, its shelf interval and its anchor's ray down.
keptReserves ∷ Unit → Either String { interval ∷ Boolean, ray ∷ Boolean }
keptReserves _ = do
  style ← force referenceStyle
  built ← levelOf style referenceMetrics sideBySide
  first ← note "no anchor" (Array.head built.anchors)
  second ← note "no second anchor" (Array.index built.anchors 1)
  kept ← lmap described (placePending style [ first ] built.level)
  let
    at = (shearPoint second).u
    own = Array.filter (\interval → interval.left == at) built.level.shelf
    isRay ray = ray.heading == Downward && ray.start == shearPoint second
  pure
    { interval: own /= [] && Array.all (_ `Array.elem` kept.shelf) own
    , ray: Array.any isRay kept.rays
    }
