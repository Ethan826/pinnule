-- | A connector's ends touch only the lines named as theirs, rays of the
-- | clause hung count too, and a generated level never leaves out a
-- | clause (P3-T02a; review 4):
-- |
-- | - "Men" on a line ending at its anchor, (600, 0), with a label whose
-- |   box starts at x = 600, centered on the line's height: the label is
-- |   no support, and the connector across it is refused by name; without
-- |   the label it is drawn (F1);
-- | - a clause whose own clause hangs from its top line 20 units left of
-- |   its port: the outer connector's cap crosses that ray, and is
-- |   refused by name; with the inner clause hung from its bottom line
-- |   under the port, both clauses are drawn (F3);
-- | - a slot "a" with two slants "a", a clause planned under "a" that
-- |   finds no anchor: no level is built, and the generated property
-- |   discards it rather than check it without its clause (F5).
module Test.Features.LayoutConnectorIdentity
  ( layoutConnectorIdentitySpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), isLeft)
import Data.Lazy (force)
import Data.Maybe (Maybe(..), isNothing)
import Domain.Diagram (Branch(..), Part(..), Port(..), Role(..))
import Domain.Fragment
  ( Fragment
  , Pending(..)
  , extentOfShapes
  , overlayAll
  , unconnected
  )
import Domain.Extent (CornerPoint)
import Domain.Geometry
  ( Box
  , Offset(..)
  , Point(..)
  , displace
  , divideRoundingDown
  , fromInt
  , negateUnits
  )
import Domain.Primitive (Primitive(..), Segment, rightward, segmentBounds)
import Features.Layout.Branch (partFragment)
import Features.Layout.Connector
  ( ConnectorFailure(..)
  , connectorFailure
  , placePending
  , withPendingOn
  )
import Features.Layout.Style (Style, settingsOf, sizeOf, strokeFor)
import Features.Layout.StrokePolygon (levelPolygon)
import Features.Layout.TextBox (boxPolygon, levelTextBox)
import Test.ConnectorClauses (clauseFragment)
import Test.ConnectorLevels (anchoredLevel, levelOf)
import Test.ConnectorLines (linesAt)
import Test.ConnectorPlaced (Failure, described)
import Test.Deferred (deferred)
import Test.Generators (at)
import Test.LayoutFixtures (referenceStyle)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutConnectorIdentitySpec ∷ Spec Unit
layoutConnectorIdentitySpec =
  describe "Features.Layout.Connector, the lines a connector may touch" do
    it "refuses a connector across a label standing where a line would"
      $ deferred \_ → labelAtAnchor unit
          `shouldEqual` Right
            { labeled: Left (connectorFailure (ConnectorCrossesBody anchor))
            , plain: Right 0
            }
    it "refuses a connector whose cap crosses a ray its clause keeps"
      $ deferred \_ → nestedAt { x: -20, y: 0 } unit
          `shouldEqual` Right
            (Left (connectorFailure (ConnectorCrossesRay anchor)))
    it "places a clause and the clause it keeps when the ray stands clear"
      $ deferred \_ → nestedAt { x: 0, y: 1600 } unit
          `shouldEqual` Right (Right 0)
    it "builds no level when a planned clause finds no anchor"
      $ deferred \_ → unanchored unit
          `shouldEqual` Right { discarded: true, refused: true }

-- | Where the clause hangs from: on the line, under "Men".
anchor ∷ Point
anchor = at 600 0

-- | "Men", a line from (0, 0) to its anchor at (600, 0), named as the
-- | anchor's line, and a clause pending there; with and without the
-- | label "who" whose box starts at x = 600, centered on y = 0 (review 4,
-- | F1): how many clauses are left pending once placed.
labelAtAnchor
  ∷ Unit
  → Either String { labeled ∷ Either Failure Int, plain ∷ Either Failure Int }
labelAtAnchor _ = do
  style ← force referenceStyle
  men ← wordFragment style "Men"
  clause ← clauseFragment style
    { word: "who", width: 3000, right: 2000, depth: 1600 }
  size ← lmap show (sizeOf style "who")
  let
    line = { from: at 0 0, to: anchor, stroke: strokeFor style Primary }
    lined = overlayAll men.anchors
      (NonEmptyArray.cons' men [ segmentFragment style line ])
    start = Point
      { x: fromInt 600
      , y: divideRoundingDown (size.ascent <> negateUnits size.descent) 2
      }
    box = levelTextBox size start
    label = drawnFragment style
      [ LabelPrimitive
          { text: "who"
          , start
          , fontSize: (settingsOf style).fontSize
          , direction: rightward
          }
      ]
      [ boxPolygon box ]
      (segmentBounds { from: start, to: start, stroke: line.stroke } <> box)
  level ← lmap described
    (withPendingOn style anchor [ levelPolygon line ] clause lined)
  let
    labeled = overlayAll level.anchors (NonEmptyArray.cons' level [ label ])
    placed fragment = Array.length <<< _.pending <$>
      placePending style [ anchor ] fragment
  pure { labeled: placed labeled, plain: placed level }

-- | "Men" with a clause pending at (600, 0) that keeps a clause of its
-- | own pending on one of its lines, the offset given from its port, its
-- | ray carrying that line (review 4, F3): the outer placed, then the
-- | inner; how many clauses are left pending.
nestedAt ∷ { x ∷ Int, y ∷ Int } → Unit → Either String (Either Failure Int)
nestedAt offset _ = do
  style ← force referenceStyle
  men ← wordFragment style "Men"
  outer ← clauseFragment style
    { word: "who", width: 3000, right: 4000, depth: 1600 }
  inner ← clauseFragment style
    { word: "it", width: 2000, right: 1000, depth: 1600 }
  port ← case outer.ports of
    [ port ] → Right port
    _ → Left "the outer clause has not one port"
  let
    innerAnchor = displace port
      (Offset { x: fromInt offset.x, y: fromInt offset.y })
  keeping ← lmap described
    (withPendingOn style innerAnchor (linesAt innerAnchor outer) inner outer)
  level ← lmap described (withPendingOn style anchor [] keeping men)
  pure do
    hung ← placePending style [ anchor ] level
    both ← placePending style (map anchorOf hung.pending) hung
    pure (Array.length both.pending)
  where
  anchorOf (Pending pending) = pending.anchor

-- | A slot "a" with two slants "a", and a clause planned under "a" that
-- | finds no anchor whose connector crosses nothing of the slot (review
-- | 4, F5): whether the level is one the generated property discards,
-- | and whether `levelOf` refuses it.
unanchored ∷ Unit → Either String { discarded ∷ Boolean, refused ∷ Boolean }
unanchored _ = do
  style ← force referenceStyle
  let
    slant = Slant { role: Secondary, word: "a", dependents: [] }
    plans =
      [ { slot:
            { words: NonEmptyArray.singleton "a"
            , branches: [ slant, slant ]
            , appositive: Nothing
            , clauses: []
            , port: NoPort
            }
        , clause: Just
            { under: "a"
            , shape: { word: "who", width: 3000, right: 2000, depth: 1600 }
            }
        }
      ]
  found ← anchoredLevel style referenceMetrics plans
  pure
    { discarded: isNothing found
    , refused: isLeft (levelOf style referenceMetrics plans)
    }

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

-- | The segment drawn alone.
segmentFragment ∷ Style → Segment → Fragment
segmentFragment style segment = drawnFragment style
  [ SegmentPrimitive segment ]
  [ levelPolygon segment ]
  (segmentBounds segment)

-- | What draws the primitives, with the shapes and bounds given.
drawnFragment
  ∷ Style → Array Primitive → Array (Array CornerPoint) → Box → Fragment
drawnFragment style primitives shapes bounds = unconnected
  { bounds
  , anchors:
      { left: at 0 0
      , right: at 0 0
      , attachments: []
      , marked: { first: at 0 0, last: at 0 0 }
      }
  , primitives
  , shapes
  , extent: extentOfShapes (settingsOf style).bandHeight shapes
  , junctions: []
  , crossings: []
  }
