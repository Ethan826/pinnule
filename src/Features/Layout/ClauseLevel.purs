-- | Where pending clauses stop (the design's "Rays, the shelf, and where
-- | pending clauses stop"; P3-T02b rulings 4 and 5): at the nearest
-- | enclosing clause, the sentence's or a relative clause's, or fork
-- | conjunct. A clause's level is its line, its baseline drawn in pieces
-- | in its role under its parts, with every clause pending on it placed
-- | by `placePending`; each ray there is given the line it starts on as
-- | its support (`Features.Layout.ConnectorLines`). A relative clause is
-- | such a level, its port then lengthened along its line until the
-- | port's upward ray clears the whole clause (R2-1): the stretch's end
-- | first cleared the stretch's own words and branches
-- | (`Features.Layout.SlotClauses`), and here a phrase's horizontal, or
-- | the baseline at the line's end, runs on to the port as one stroke,
-- | refused if that would cross anything (`Features.Layout.PortRun`);
-- | the clause is first measured again, its port's phrase lower, until
-- | the run would cross nothing (`Features.Layout.PortFloor`).
-- | A fork conjunct's line is drawn by the fork, so
-- | its level holds the line's polygon alone while its clauses are
-- | placed, run on past every column they reach both ways where the
-- | clauses would otherwise come near the line as the fork draws it
-- | (`Features.Layout.HeldLine`); a conjunct with none is left
-- | as it was. These are the
-- | design's rules, with no published source of their own.
module Features.Layout.ClauseLevel
  ( clauseLevel
  , dependentClause
  , conjunctLevel
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..), maybe)
import Domain.Diagram (Port(..), Role)
import Domain.Fragment (Fragment, Pending(..), overlayAll)
import Domain.Geometry (Point(..), Units)
import Domain.Primitive (Segment)
import Domain.Shear (Heading(..), rayOn)
import Features.Layout.Connector (lengthenToClearRay, placePending)
import Features.Layout.ConnectorLines (linesThrough, supportedRays)
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.Failure (LayoutFailure, connected)
import Features.Layout.HeldLine (heldPlacement)
import Features.Layout.Line (Measured, linePieces)
import Features.Layout.PortFloor (deeperFloor, lowestMet)
import Features.Layout.PortFoot (middlePorted)
import Features.Layout.SlotRaised (raisedPorted)
import Features.Layout.PortRun (runMeets, runOnTo, segmentFragment)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, strokeFor)

-- | Where a relative clause stands in its measurings: the floor it was
-- | measured beneath, how many more measurings it may take, and its
-- | level.
type Measuring = { floor ∷ Maybe Units, left ∷ Int, level ∷ Fragment }

-- | The clause's line under its parts, its baseline in the role given,
-- | and its pending clauses placed.
clauseLevel ∷ Style → Role → Measured → Either LayoutFailure Fragment
clauseLevel style role measured =
  connected (placePending style anchors (supportedRays anchors level))
  where
  fragment = measured.fragment
  level = overlayAll fragment.anchors
    (NonEmptyArray.cons' (baselineOf style role measured) [ fragment ])
  anchors = map anchorOf fragment.pending

-- | A relative clause, measured by the function given beneath a port
-- | floor, first with none: its level, and its one port lengthened until
-- | its upward ray clears the clause, that ray kept for its connector.
-- | Where the port's line would run on across what the level placed to
-- | its right, the clause is measured again beneath what the run met
-- | (`Features.Layout.PortFloor`), at most once for each shape the level
-- | first measured holds. A clause without exactly one port is left for
-- | `withPending` to refuse.
dependentClause
  ∷ Style
  → Role
  → Port
  → (Maybe Units → Either LayoutFailure Measured)
  → Either LayoutFailure Fragment
dependentClause style role port beneath = case port of
  SlantMiddle → finishedWith middlePorted
  RaisedSlant _ → finishedWith raisedPorted
  _ → lineEndPorted style role beneath
  where
  finishedWith finish =
    finish style <$> (clauseLevel style role =<< beneath Nothing)

-- | A fork conjunct's line with its pending clauses placed, its line's
-- | polygon, in the role given, held while they are; one with none as it
-- | was.
conjunctLevel ∷ Style → Role → Measured → Either LayoutFailure Measured
conjunctLevel style role measured
  | Array.null measured.fragment.pending = pure measured
  | otherwise = placedConjunct style role measured

-- | A relative clause whose port is at the end of a line, measured again
-- | beneath its port's floor where its run asks for one.
lineEndPorted
  ∷ Style
  → Role
  → (Maybe Units → Either LayoutFailure Measured)
  → Either LayoutFailure Fragment
lineEndPorted style role beneath = do
  first ← clauseLevel style role =<< beneath Nothing
  portedBelow style role beneath
    { floor: Nothing, left: Array.length first.shapes, level: first }

-- | A conjunct's pending clauses placed, its line held while they are.
placedConjunct ∷ Style → Role → Measured → Either LayoutFailure Measured
placedConjunct style role measured = placedOn <$> heldPlacement style role
  (connected <<< placePending style anchors)
  measured.fragment
  where
  anchors = map anchorOf measured.fragment.pending
  placedOn fragment = measured { fragment = fragment }

-- | The clause with its port where its upward ray clears the clause, the
-- | port's line run on to it if it moved.
portedAt ∷ Style → Fragment → Point → Either LayoutFailure Fragment
portedAt style level port = withRay <$> runOnTo style level port clear
  where
  clear = moved style level port
  withRay ran = ran
    { ports = [ clear ]
    , rays = Array.snoc ran.rays
        (rayOn Upward (connectorWidth style) clear (linesThrough clear ran))
    }

-- | The clause's level ported, or, if its port's run would meet what is
-- | placed lower than the floor and measurings are left, measured again
-- | beneath it. A clause without exactly one port is left as it is.
portedBelow
  ∷ Style
  → Role
  → (Maybe Units → Either LayoutFailure Measured)
  → Measuring
  → Either LayoutFailure Fragment
portedBelow style role beneath measuring = case measuring.level.ports of
  [ port ] → portedOrLowered style role beneath measuring port
  _ → pure measuring.level

-- | The clause's level with its one port ported, or measured again
-- | beneath the floor its run asks for.
portedOrLowered
  ∷ Style
  → Role
  → (Maybe Units → Either LayoutFailure Measured)
  → Measuring
  → Point
  → Either LayoutFailure Fragment
portedOrLowered style role beneath measuring port = maybe
  (portedAt style measuring.level port)
  lowered
  (floorAsked style measuring port)
  where
  lowered floor = do
    level ← clauseLevel style role =<< beneath (Just floor)
    portedBelow style role beneath
      { floor: Just floor, left: measuring.left - 1, level }

-- | The floor the port's run asks for, if measurings are left and it
-- | meets something lower than the floor already set.
floorAsked ∷ Style → Measuring → Point → Maybe Units
floorAsked style measuring port
  | measuring.left <= 0 = Nothing
  | otherwise = deeperFloor measuring.floor (metBelow style measuring port)

-- | The lowest point of what the port's run would meet.
metBelow ∷ Style → Measuring → Point → Maybe Units
metBelow style measuring port =
  lowestMet (runMeets level port (moved style level port))
  where
  level = measuring.level

-- | Where the port moves along its line for its upward ray to clear the
-- | clause.
moved ∷ Style → Fragment → Point → Point
moved style level port = lengthenToClearRay
  { margin: sixteenthOfEm (settingsOf style), width: connectorWidth style }
  { port, lines: linesThrough port level }
  level.shapes

-- | The clause's baseline, in pieces, in the role given.
baselineOf ∷ Style → Role → Measured → Fragment
baselineOf style role measured = foldl joined first rest
  where
  fragment = measured.fragment
  Point left = fragment.anchors.left
  pieces = map (segmentFragment style) (baselineSegments style role measured)
  first = maybe (segmentFragment style (emptyAt left)) identity
    (Array.head pieces)
  rest = Array.drop 1 pieces
  joined so next = overlayAll fragment.anchors
    (NonEmptyArray.cons' so [ next ])
  emptyAt point =
    { from: Point point, to: Point point, stroke: strokeFor style role }

-- | The baseline's pieces, between its gaps, in the role given.
baselineSegments ∷ Style → Role → Measured → Array Segment
baselineSegments style role measured =
  map segmentAt (linePieces left.x right.x measured.gaps)
  where
  Point left = measured.fragment.anchors.left
  Point right = measured.fragment.anchors.right
  segmentAt piece =
    { from: Point { x: piece.from, y: left.y }
    , to: Point { x: piece.to, y: left.y }
    , stroke: strokeFor style role
    }

anchorOf ∷ Pending → Point
anchorOf (Pending pending) = pending.anchor
