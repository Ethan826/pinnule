-- | Each relative clause of a drawing found from its primitives alone
-- | (P3-T02b; the correction's F2 and F5), apart from layout's code. A
-- | level draws first, then each clause it places and that clause's
-- | connector (`Features.Layout.Connector`), and a clause draws its own
-- | line first, in pieces, then its parts and the clauses placed at its
-- | level (`Features.Layout.ClauseLevel`). So a clause is found by a word
-- | on its own line, its verb, as drawn, all its words one label: its run
-- | starts at the first piece of the line that word stands on, and ends
-- | at its connector, the one whose port lies on a line of the run, or
-- | tops a raised slant standing on one, and whose anchor does not. Its level
-- | is what was drawn before it at the level it was placed at: from the
-- | start of the innermost clause whose run holds its run, or of the
-- | drawing.
module Test.RelativeRuns
  ( Clause
  , Relatives
  , PortAt(..)
  , Run
  , runsOf
  , standsOn
  , holds
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, note)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..), snd)
import Domain.Geometry (Point)
import Domain.Primitive (Drawing, Label, Primitive(..), Segment)
import Test.DrawingShapes (labelOf, segmentsOf)
import Test.RelativeConnectors (connectorsOf)
import Test.RelativeDrawn (x, y)

-- | A clause of a row: the verb on its own line and its relative word,
-- | as drawn.
type Clause = { verb ∷ String, relative ∷ String }

-- | Where a row's ports stand on the line holding the relative: the
-- | line's right end, or the stretch's end, left of the clause's subject
-- | divider, the line running on through it.
data PortAt = AtLineEnd | BeforeDivider

-- | A row's clauses, and where its ports stand.
type Relatives = { clauses ∷ Array Clause, port ∷ PortAt }

-- | A clause as drawn: its connector, the indices of its first primitive,
-- | of its connector and of its level's first, and its line's pieces.
type Run =
  { clause ∷ Clause
  , connector ∷ Segment
  , start ∷ Int
  , end ∷ Int
  , levelStart ∷ Int
  , line ∷ Array Segment
  }

-- | Every clause given found in the drawing, or why one is not.
runsOf ∷ Drawing → Array Clause → Either String (Array Run)
runsOf drawing clauses = withLevels <$> traverse (openRun drawing) clauses
  where
  withLevels runs = map (levelled runs) runs

-- | The run with its level's start: the innermost run holding it.
levelled ∷ Array Run → Run → Run
levelled runs run = run
  { levelStart = fromMaybe 0
      (Array.last (Array.sort (map _.start (Array.filter holding runs))))
  }
  where
  holding other = other.start < run.start && other.end > run.end

-- | The clause's run, its level's start not yet known.
openRun ∷ Drawing → Clause → Either String Run
openRun drawing clause = do
  label ← note ("no label " <> show clause.verb)
    (Array.find (named clause.verb) (Array.mapMaybe labelOf primitives))
  Tuple index _ ← note ("no line under " <> show clause.verb)
    (standsOn primitives label)
  let start = firstPiece primitives index
  Tuple end connector ← note ("no connector for " <> show clause.verb)
    (Array.find (ownedFrom start) (indexedConnectors drawing))
  pure
    { clause
    , connector
    , start
    , end
    , levelStart: 0
    , line: piecesFrom primitives start
    }
  where
  primitives = drawing.primitives
  named text label = label.text == text
  ownedFrom start (Tuple end connector) = end > start
    && not (onLineIn (Array.slice start end primitives) connector.from)
    && portIn (Array.slice start end primitives) connector.to

-- | The index of the level stroke the label stands on, the nearest below
-- | its start that runs under it, and that stroke: a segment, or a
-- | corner's level leg.
standsOn ∷ Array Primitive → Label → Maybe (Tuple Int Segment)
standsOn primitives label = Array.head
  (Array.sortWith (y <<< _.from <<< snd) (Array.filter under strokes))
  where
  strokes = do
    Tuple index primitive ← Array.mapWithIndex Tuple primitives
    segment ← Array.filter level (segmentsOf primitive)
    pure (Tuple index segment)
  under (Tuple _ segment) = y segment.from > y label.start
    && min (x segment.from) (x segment.to) <= x label.start
    && x label.start <= max (x segment.from) (x segment.to)

-- | The first of the line's pieces, level segments at one height drawn
-- | one after another, the one at the index among them.
firstPiece ∷ Array Primitive → Int → Int
firstPiece primitives index =
  if index > 0 && sameLine then earlier unit else index
  where
  earlier _ = firstPiece primitives (index - 1)
  sameLine = fromMaybe false
    ( samePiece <$> pieceAt primitives (index - 1)
        <*> pieceAt primitives index
    )
  samePiece a b = y a.from == y b.from

-- | The line's pieces from the index on, level segments at its height
-- | drawn one after another.
piecesFrom ∷ Array Primitive → Int → Array Segment
piecesFrom primitives start = maybe [] consecutive (pieceAt primitives start)
  where
  consecutive first = Array.mapMaybe pieceOf
    (Array.takeWhile (atHeightOf first) (Array.drop start primitives))
  atHeightOf first primitive = maybe false (sameHeight first)
    (pieceOf primitive)
  sameHeight first segment = y segment.from == y first.from

-- | The level segment at the index, if one is there.
pieceAt ∷ Array Primitive → Int → Maybe Segment
pieceAt primitives index = Array.index primitives index >>= pieceOf

pieceOf ∷ Primitive → Maybe Segment
pieceOf primitive = case primitive of
  SegmentPrimitive segment | level segment → Just segment
  _ → Nothing

-- | Each connector with its index among the primitives.
indexedConnectors ∷ Drawing → Array (Tuple Int Segment)
indexedConnectors drawing = Array.mapMaybe connectorAt
  (Array.mapWithIndex Tuple drawing.primitives)
  where
  connectors = connectorsOf drawing
  connectorAt (Tuple index primitive) = case primitive of
    SegmentPrimitive segment
      | Array.elem segment connectors → Just (Tuple index segment)
    _ → Nothing

-- | Whether the point is a port of the primitives: on a level stroke of
-- | them, a line's end or a leg to a relative possessive's slant, or at
-- | the top of a stroke of them whose foot stands lower on one, a
-- | relative adverb's raised slant (P3-T02c ruling 5).
portIn ∷ Array Primitive → Point → Boolean
portIn primitives point = onLineIn primitives point
  || Array.any raisedFrom (Array.concatMap segmentsOf primitives)
  where
  raisedFrom segment = segment.from == point
    && y segment.to > y point
    && onLineIn primitives segment.to

-- | Whether a level stroke of the primitives passes through the point.
onLineIn ∷ Array Primitive → Point → Boolean
onLineIn primitives point = Array.any (holds point)
  (Array.filter level (Array.concatMap segmentsOf primitives))

-- | Whether the point lies on the level segment, its ends included.
holds ∷ Point → Segment → Boolean
holds point segment = y point == y segment.from
  && min (x segment.from) (x segment.to) <= x point
  && x point <= max (x segment.from) (x segment.to)

level ∷ Segment → Boolean
level segment = y segment.from == y segment.to
