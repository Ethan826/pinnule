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
-- | A centered horizontal is measured again at the required width
-- | (`Features.Layout.CenteredPort`, G2c ruling 8).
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
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), isNothing, maybe, maybe')
import Domain.Diagram (Port(..), Role)
import Domain.Fragment (Fragment, Pending(..), overlayAll)
import Domain.Geometry (Point, Units)
import Domain.Shear (Heading(..), rayOn)
import Features.Layout.Connector (lengthenToClearRay, placePending)
import Features.Layout.ClauseBaseline (baselineOf)
import Features.Layout.CenteredPort
  ( Growth
  , WidthRequest
  , blockingGrowth
  , nextGrowth
  , noGrowth
  , requestWidth
  )
import Features.Layout.ConnectorLines (linesThrough, supportedRays)
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.Failure (LayoutFailure, connected, reservedCrossed)
import Features.Layout.HeldLine (heldPlacement)
import Features.Layout.Line (Measured)
import Features.Layout.PortFloor
  ( PortRequest
  , deeperFloor
  , initialRequest
  , lowestMet
  )
import Features.Layout.PortFoot (middlePorted)
import Features.Layout.SlotRaised (raisedPorted)
import Features.Layout.PortRun (runMeets, runOnTo)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

-- | A relative clause's measured level, remaining lowerings, and
-- | recent excess widths needed to clear its port.
type Measuring =
  { request ∷ PortRequest
  , centered ∷ Boolean
  , left ∷ Int
  , level ∷ Fragment
  , growth ∷ Growth
  }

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
  → Boolean
  → (PortRequest → Either LayoutFailure Measured)
  → Either LayoutFailure Fragment
dependentClause style role port centered beneath = case port of
  SlantMiddle → finishedWith middlePorted
  RaisedSlant _ → finishedWith raisedPorted
  _ → lineEndPorted style role centered beneath
  where
  finishedWith finish =
    finish style <$> (clauseLevel style role =<< beneath initialRequest)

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
  → Boolean
  → (PortRequest → Either LayoutFailure Measured)
  → Either LayoutFailure Fragment
lineEndPorted style role centered beneath = do
  first ← clauseLevel style role =<< beneath initialRequest
  portedBelow style role beneath
    { request: initialRequest
    , centered
    , left: Array.length first.shapes
    , level: first
    , growth: noGrowth
    }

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
  → (PortRequest → Either LayoutFailure Measured)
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
  → (PortRequest → Either LayoutFailure Measured)
  → Measuring
  → Point
  → Either LayoutFailure Fragment
portedOrLowered style role beneath measuring port =
  maybe' portedOrWider lowered (floorAsked style measuring port)
  where
  againAt next = do
    level ← clauseLevel style role =<< beneath next.request
    portedBelow style role beneath (next { level = level })
  lowered floor = againAt
    ( measuring
        { request = { floor: Just floor, width: mempty }
        , left = measuring.left - 1
        , growth = noGrowth
        }
    )
  portedOrWider _ = case widthAsked style measuring port of
    Just width → widened width
    Nothing → portedAt style measuring.level port
  widened found = maybe' refused (withWidth found.width)
    (nextGrowth measuring.growth found.excess)
  withWidth width growth = againAt
    ( measuring
        { request = measuring.request { width = width }, growth = growth }
    )
  refused _ = Left (reservedCrossed { placement: "centered port" })

-- | The port's horizontal is measured with the requested width so the
-- | words remain centered after the line lengthens (G2c ruling 8).
widthAsked ∷ Style → Measuring → Point → Maybe WidthRequest
widthAsked style measuring port =
  if measuring.centered then wanted measuring.level else Nothing
  where
  wanted level = requestWidth level port (moved style level port)

-- | The floor the port's run asks for, if measurings are left and it
-- | meets something lower than the floor already set.
floorAsked ∷ Style → Measuring → Point → Maybe Units
floorAsked style measuring port
  | measuring.left <= 0 = Nothing
  | otherwise = deeperFloor measuring.request.floor
      (metBelow style measuring port)

-- | The lowest point of what the port's run would meet.
metBelow ∷ Style → Measuring → Point → Maybe Units
metBelow style measuring port =
  lowestMet (runMeets level port (moved style level port) <> blockers)
  where
  level = measuring.level
  blockers = if stalled then blocking else []
  blocking = blockingGrowth style level port (moved style level port)
  stalled = maybe false exhausted (widthAsked style measuring port)
  exhausted found = isNothing (nextGrowth measuring.growth found.excess)

-- | Where the port moves along its line for its upward ray to clear the
-- | clause.
moved ∷ Style → Fragment → Point → Point
moved style level port = lengthenToClearRay
  { margin: sixteenthOfEm (settingsOf style), width: connectorWidth style }
  { port, lines: linesThrough port level }
  level.shapes

anchorOf ∷ Pending → Point
anchorOf (Pending pending) = pending.anchor
