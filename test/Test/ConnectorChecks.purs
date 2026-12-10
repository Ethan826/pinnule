-- | The independent check of clauses placed under a level (P3-T02a
-- | ruling 7), apart from layout's code: the check the supervising
-- | session's oracles make (`connectors.py`, `depths.py`, `ports.py`),
-- | not their procedure. From the primitives alone, with the polygons
-- | of `Test.Overlap` (through `Test.DrawingShapes`), it reports:
-- |
-- | - two bodies sharing area: a stroke, a corner's mitered join or a
-- |   label of the level or of one clause whose interior meets one of
-- |   another clause or of the level;
-- | - a connector crossing a stroke, a join or a label: its stroke's
-- |   interior meeting any stroke's, join's or label's, the level lines
-- |   through its two ends excepted, which it starts and ends on, or any
-- |   other connector's (joins included since review 3, F6).
-- |
-- | Touching is not crossing.
module Test.ConnectorChecks
  ( Placed
  , placedFaults
  , splitPlaced
  , crossingFaults
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Data.Tuple (Tuple(..))
import Domain.Geometry (Point(..))
import Domain.Primitive (Primitive(..), Segment)
import Domain.TextMetrics (TextMetrics)
import Test.DrawingShapes
  ( Shape
  , cornerOf
  , labelOf
  , meetFault
  , placedJoin
  , placedStroke
  , placedText
  , segmentsOf
  )

-- | A level's own primitives, each clause's as placed, and each
-- | connector, in the order the clauses were placed.
type Placed =
  { level ∷ Array Primitive
  , clauses ∷ Array (Array Primitive)
  , connectors ∷ Array Segment
  }

type Splitting = { placed ∷ Placed, rest ∷ Array Primitive }

-- | The primitives of a level after `placePending`, split as it draws
-- | them: the level's own first, then each clause followed by its
-- | connector, given how many primitives the level and each clause
-- | drew. `Nothing` when they do not add up.
splitPlaced ∷ Int → Array Int → Array Primitive → Maybe Placed
splitPlaced levelCount clauseCounts primitives =
  Array.foldM takeClause start clauseCounts >>= finished
  where
  start =
    { placed:
        { level: Array.take levelCount primitives
        , clauses: []
        , connectors: []
        }
    , rest: Array.drop levelCount primitives
    }
  finished state
    | Array.null state.rest = Just state.placed
    | otherwise = Nothing

takeClause ∷ Splitting → Int → Maybe Splitting
takeClause state count = case Array.index state.rest count of
  Just (SegmentPrimitive connector) → Just (taken state count connector)
  _ → Nothing

-- | The next clause's primitives and its connector taken from the rest.
taken ∷ Splitting → Int → Segment → Splitting
taken state count connector =
  { placed: state.placed
      { clauses = Array.snoc state.placed.clauses
          (Array.take count state.rest)
      , connectors = Array.snoc state.placed.connectors connector
      }
  , rest: Array.drop (count + 1) state.rest
  }

-- | Every fault, described.
placedFaults ∷ TextMetrics → Placed → Array String
placedFaults metrics placed = bodyFaults <> connectorFaults
  where
  bodies = map (shapesOf metrics) ([ placed.level ] <> placed.clauses)
  drawn = placed.level <> Array.concat placed.clauses
  bodyFaults = do
    Tuple first second ← pairs bodies
    a ← first
    b ← second
    meetFault " shares area with " a b
  connectorFaults = do
    Tuple index connector ← Array.mapWithIndex Tuple placed.connectors
    other ← crossable metrics connector drawn
      <> map placedStroke (othersThan index placed.connectors)
    meetFault " crosses " (placedStroke connector) other

-- | Each stroke or label of the primitives the connector crosses, the
-- | level lines through its ends excepted.
crossingFaults ∷ TextMetrics → Segment → Array Primitive → Array String
crossingFaults metrics connector drawn = do
  other ← crossable metrics connector drawn
  meetFault " crosses " (placedStroke connector) other

-- | What a connector must not cross: every label and corner's join, and
-- | every stroke but the level lines through its ends.
crossable ∷ TextMetrics → Segment → Array Primitive → Array Shape
crossable metrics connector drawn =
  map placedStroke (Array.filter (not <<< holdsAnEnd connector) segments)
    <> map placedJoin (Array.mapMaybe cornerOf drawn)
    <> map (placedText metrics) (Array.mapMaybe labelOf drawn)
  where
  segments = Array.concatMap segmentsOf drawn

-- | Every pair of distinct items, the earlier first.
pairs ∷ ∀ a. Array a → Array (Tuple a a)
pairs items = do
  Tuple index first ← Array.mapWithIndex Tuple items
  second ← Array.drop (index + 1) items
  pure (Tuple first second)

othersThan ∷ ∀ a. Int → Array a → Array a
othersThan index items = Array.take index items <> Array.drop (index + 1) items

-- | Every stroke, corner's join and label of the primitives as a shape.
shapesOf ∷ TextMetrics → Array Primitive → Array Shape
shapesOf metrics primitives =
  map placedStroke (Array.concatMap segmentsOf primitives)
    <> map placedJoin (Array.mapMaybe cornerOf primitives)
    <> map (placedText metrics) (Array.mapMaybe labelOf primitives)

-- | Whether the segment is level and passes through an end of the
-- | connector.
holdsAnEnd ∷ Segment → Segment → Boolean
holdsAnEnd connector segment = level segment.from segment.to
  && (through connector.from || through connector.to)
  where
  level (Point from) (Point to) = from.y == to.y
  through end = within end segment.from segment.to
  within (Point end) (Point from) (Point to) = end.y == from.y
    && min from.x to.x <= end.x
    && end.x <= max from.x to.x
