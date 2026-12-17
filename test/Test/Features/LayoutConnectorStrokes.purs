-- | The connector as drawn, the shelf fit beside the drop, and the
-- | independent check itself (P3-T02a; review 3):
-- |
-- | - a connector whose cap, above its anchor's line, meets a divider is
-- |   refused by name, and drawn without the divider (F1); one ending on
-- |   a predicate's line shorter than it is thick is drawn, its end
-- |   meeting that line as intended;
-- | - two pending clauses fitted side by side by layout's own fit both
-- |   place, the next anchor's column exactly the gap clear of the first
-- |   clause's shelf (F3);
-- | - the independent check sees a connector crossing a corner's miter
-- |   alone (F6);
-- | - with the shelf as the only guard (`Test.ConnectorShelfOnly`), the
-- |   levels of `sideBySide` and `menAndChairs` hang uncrossed: a faulty
-- |   shelf rule shows there as a crossing the check sees (F8).
module Test.Features.LayoutConnectorStrokes
  ( layoutConnectorStrokesSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..))
import Data.Lazy (force)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.String (Pattern(..), contains)
import Domain.Diagram (Part(..), Port(..), Role(..))
import Domain.Fragment (Fragment, overlayAll, shift)
import Domain.Geometry (Offset(..), Point, displace, fromInt)
import Domain.Primitive (Primitive(..))
import Domain.Reserve (fitClear)
import Domain.Shear (connectorReach, fromUnits, shearPoint, toShearedParts)
import Features.Layout.Branch (partFragment)
import Features.Layout.Connector
  ( ConnectorFailure(..)
  , connectorFailure
  , placePending
  , withPending
  )
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, strokeFor)
import Test.ConnectorChecks (crossingFaults)
import Test.ConnectorClauses (clauseFragment)
import Test.ConnectorLevels (SlotPlan, levelOf)
import Test.ConnectorPlaced (Failure, described, faultsOf)
import Test.ConnectorShelfOnly (hungByShelf)
import Test.Deferred (deferred)
import Test.Features.LayoutConnectors (menAndChairs, sideBySide)
import Test.Features.LayoutReservedPlacements (boxFragment, connectorWidth)
import Test.Generators (at)
import Test.LayoutFixtures (referenceStyle)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutConnectorStrokesSpec ∷ Spec Unit
layoutConnectorStrokesSpec =
  describe "Features.Layout.Connector, the stroke and the shelf fit" do
    it "refuses a connector whose cap meets a divider above its anchor"
      $ deferred \_ → capAcross unit
          `shouldEqual` Right
            { divided: Left (connectorFailure (ConnectorCrossesBody anchor))
            , plain: Right 0
            }
    it "places a clause whose predicate's line is shorter than it is thick"
      $ deferred \_ → shortPredicate unit `shouldEqual` Right (Right 0)
    it "places two clauses fitted side by side, the column exactly clear"
      $ deferred \_ → fittedPair unit
          `shouldEqual` Right { pending: Right 0, clearance: true }
    it "finds a connector crossing a corner's miter alone"
      $ deferred \_ → miterCrossings unit `shouldEqual` Right [ true ]
    it "hangs clauses side by side uncrossed, the shelf the only guard"
      $ deferred \_ → shelfOnly sideBySide
          `shouldEqual` Right { faults: [], connectors: 2 }
    it "hangs clauses at two depths uncrossed, the shelf the only guard"
      $ deferred \_ → shelfOnly menAndChairs
          `shouldEqual` Right { faults: [], connectors: 2 }

-- | Where the clause hangs from: on the line, under "Men".
anchor ∷ Point
anchor = at 600 0

-- | "Men" with a clause pending at (600, 0), with and without a divider,
-- | a box from x = 630 to 632 and y = -19 to -15, beside the cap of the
-- | connector at (600 + 37.5 × 56/65, -37.5 × 33/65) (review 3, F1).
-- | How
-- | many clauses are left pending once placed.
capAcross
  ∷ Unit
  → Either String { divided ∷ Either Failure Int, plain ∷ Either Failure Int }
capAcross _ = do
  style ← force referenceStyle
  men ← wordFragment style "Men"
  clause ← clauseFragment style
    { word: "who", width: 3000, right: 2000, depth: 1600 }
  level ← lmap described (withPending style anchor clause men)
  let
    divider = boxFragment style 630 (-19) 632 (-15)
    divided = overlayAll level.anchors (NonEmptyArray.cons' level [ divider ])
    placed fragment = Array.length <<< _.pending <$>
      placePending style [ anchor ] fragment
  pure { divided: placed divided, plain: placed level }

-- | "Men" with a clause pending at (600, 0) whose predicate's line runs
-- | on 27 units past the port, less than the 150 its stroke is thick, as
-- | the generated property's clauses may: the connector ends on that
-- | line as on the top line, so the clause is placed. How many clauses
-- | are left pending.
shortPredicate ∷ Unit → Either String (Either Failure Int)
shortPredicate _ = do
  style ← force referenceStyle
  men ← wordFragment style "Men"
  clause ← clauseFragment style
    { word: "who", width: 3000, right: 27, depth: 1600 }
  level ← lmap described (withPending style anchor clause men)
  pure
    (Array.length <<< _.pending <$> placePending style [ anchor ] level)

-- | "Men", a wide clause pending at (600, 0), and "sat", a clause pending
-- | at (600, 0) on it, moved right by layout's own fit (`fitClear`), as
-- | `Features.Layout.Line` moves it, then both placed (review 3, F3): how
-- | many are left pending, and whether the second anchor's u lies the
-- | connector's reach and the gap, and less than a unit more, past the
-- | right end of the first clause's shelf.
fittedPair
  ∷ Unit
  → Either String { pending ∷ Either Failure Int, clearance ∷ Boolean }
fittedPair _ = do
  style ← force referenceStyle
  wide ← clauseFragment style
    { word: "who", width: 3000, right: 14000, depth: 2400 }
  narrow ← clauseFragment style
    { word: "it", width: 2000, right: 1000, depth: 1600 }
  men ← wordFragment style "Men"
  sat ← wordFragment style "sat"
  first ← lmap described (withPending style anchor wide men)
  second ← lmap described (withPending style anchor narrow sat)
  let
    gap = sixteenthOfEm (settingsOf style)
    offset = fromMaybe (fromInt 0) (fitClear gap first second)
    level = overlayAll first.anchors
      (NonEmptyArray.cons' first [ shift offset second ])
    secondAnchor = displace anchor (Offset { x: offset, y: fromInt 0 })
    needed = fromUnits gap <> connectorReach (connectorWidth style)
    roomAfter interval = toShearedParts (shearPoint secondAnchor).u
      - toShearedParts interval.right
    exact room = room >= toShearedParts needed
      && room < toShearedParts (needed <> fromUnits (fromInt 1))
    rooms = map roomAfter first.shelf
  pure
    { pending: Array.length <<< _.pending <$>
        placePending style [ anchor, secondAnchor ] level
    , clearance: rooms /= [] && Array.all exact rooms
    }

-- | A connector from (-16, 32) to (-13, 36), on from the corner of a
-- | phrase's slant from (-40, 0) turning level at (-16, 32) to (40, 32):
-- | it starts on the horizontal and meets the slant's stroke edge to
-- | edge, so only the miter lies across it (review 3, F6). Whether each
-- | crossing found is the miter's.
miterCrossings ∷ Unit → Either String (Array Boolean)
miterCrossings _ = do
  style ← force referenceStyle
  let
    corner =
      { from: at (-40) 0
      , corner: at (-16) 32
      , to: at 40 32
      , stroke: strokeFor style Secondary
      }
    connector =
      { from: at (-16) 32, to: at (-13) 36, stroke: strokeFor style Connector }
  pure
    ( map (contains (Pattern "crosses join at"))
        (crossingFaults referenceMetrics connector [ CornerPrimitive corner ])
    )

-- | The level built, its clauses hung with the shelf as the only guard,
-- | and checked.
shelfOnly
  ∷ Array SlotPlan → Either String { faults ∷ Array String, connectors ∷ Int }
shelfOnly plans = do
  style ← force referenceStyle
  built ← levelOf style referenceMetrics plans
  faultsOf referenceMetrics <$> hungByShelf style built

wordFragment ∷ Style → String → Either String Fragment
wordFragment style text = lmap show
  (_.fragment <$> partFragment style Primary (Plain (word text)))
  where
  word value =
    { words: NonEmptyArray.singleton value
    , branches: []
    , appositive: Nothing
    , clauses: []
    , port: NoPort
    }
