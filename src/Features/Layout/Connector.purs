-- | Pending clauses and the dashed connectors that hang them (P3-T02a
-- | ruling 5; the design's "Connectors in sheared coordinates", "Ports
-- | and anchors" and "Rays, the shelf, and where pending clauses stop").
-- | Sources: ports on measured subtrees, after Spönemann, Fuhrmann, von
-- | Hanxleden and Mutzel, "Port Constraints in Hierarchical Layout of
-- | Data Flow Diagrams" (2009) and Schulze, Spönemann and von Hanxleden,
-- | "Drawing layered graphs with port constraints" (2014), adapted: one
-- | port per clause, scoped by the grammar; the affine shear u = x - 3y/4
-- | (`Domain.Shear`), faithful; Kennedy's fit on the transposed axis
-- | ("Drawing Trees", 1996), over sheared columns (`Domain.ReserveDrop`).
-- | The shelf and where pending clauses stop are adapted, the design's
-- | own rules, shaped by the review's findings F-A, F-B, F-C, R2-3, R2-5,
-- | R2-6 and R2-9.
-- |
-- | `withPending` leaves a clause pending at an anchor: its anchor's ray
-- | down and its shelf interval, from the anchor's u to the right edge
-- | the clause will have once hung, are known then, since a clause's u
-- | offset is fixed by its anchor and port. `placePending`, at a stopping
-- | level, places the clauses asked for in order of their anchor's u,
-- | each at its fixed u offset, at the least drop on the connector lattice
-- | at which it clears everything placed so far at that level, the rays
-- | of every clause still pending included; then draws the connector
-- | along the connector slope from the anchor to the port, a whole point at
-- | each end.
-- | Each anchor's ray and its port's are consumed by the connector, and
-- | exempt from each other; the stroke as drawn, caps included, is
-- | refused across another ray of the level or of the clause, or a shape
-- | of either but the lines its ends sit on, the strokes its anchor's
-- | ray and its port's carry (`withPendingOn`;
-- | `Features.Layout.ConnectorStroke`; review 2, N2; review 3, F1;
-- | review 4, F1 and F3). A
-- | shelf interval carries its connector's reach, so that the shelf
-- | fit leaves the next anchor's column clear, as the drop needs (review
-- | 3, F3). The level draws first, then each clause and its connector in
-- | turn.
module Features.Layout.Connector
  ( module Features.Layout.ConnectorPort
  , module Features.Layout.ConnectorFailure
  , withPending
  , withPendingOn
  , placePending
  , placedClauseParts
  , latticeDropWith
  ) where

import Prelude

import Domain.Slope
  ( SlopeTable
  , connectorDimensions
  , dimensions
  , shearedScaleFor
  , slopes
  )

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either, note)
import Data.Foldable (foldM)
import Data.Maybe (Maybe(..), maybe)
import Data.Variant (Variant)
import Domain.Fragment (Fragment, Pending(..), lower, overlayAll, shift)
import Domain.Geometry
  ( Offset(..)
  , Point
  , Units
  , displace
  , divideRoundingDown
  , fromBigInt
  , offsetBetween
  , times
  , toBigInt
  )
import Domain.ReserveDrop (Range, dropRange)
import Domain.Shear
  ( Heading(..)
  , Stroke
  , toShearedParts
  )
import Features.Layout.ConnectorFailure
  ( ConnectorErrors
  , ConnectorFailure(..)
  , connectorFailure
  )
import Features.Layout.ConnectorPending
  ( anchoredAmong
  , inColumnOf
  , oneEachColumn
  , pendingAdded
  , pendingRemoved
  , portOf
  , portRayRemoved
  , supportAt
  , twoOn
  , uOfPending
  )
import Features.Layout.ConnectorPort (anchorToClearRay, lengthenToClearRay)
import Features.Layout.ConnectorStroke
  ( connectorFrom
  , connectorWidth
  , strokeClear
  )
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

import JS.BigInt as BigInt

-- | The clause left pending at the anchor, with the anchor's ray and its
-- | shelf interval; refused if the clause has not exactly one port, or a
-- | clause is pending already in the anchor's column, at its u, on that
-- | anchor or another (R2-9; review 1, F5): then no two shelf intervals
-- | start at one u, and placing one clause takes away its own alone.
withPending
  ∷ ∀ r
  . Style
  → Point
  → Fragment
  → Fragment
  → Either (Variant (ConnectorErrors r)) Fragment
withPending style anchor = withPendingOn style anchor []

-- | As `withPending`, the anchor sitting on the strokes given, the lines
-- | of the level its ray and its connector may touch there (review 4,
-- | F1): the caller names them, as it drew them.
withPendingOn
  ∷ ∀ r
  . Style
  → Point
  → Array Stroke
  → Fragment
  → Fragment
  → Either (Variant (ConnectorErrors r)) Fragment
withPendingOn style anchor lines clause level = do
  port ← portOf anchor clause
  if Array.any (inColumnOf anchor) level.pending then twoOn anchor
  else pure (added port)
  where
  added port =
    pendingAdded (connectorWidth style) { anchor, lines } port clause level

-- | The clauses pending at the anchors given placed, those pending
-- | elsewhere kept; refused if two clauses pending at the level hang in
-- | one column, whichever are asked for (a level overlaid from two
-- | fragments never passed through `withPending` whole; review 2, N1),
-- | if one has not exactly one port, or if no drop on the lattice clears
-- | one.
placePending
  ∷ ∀ r
  . Style
  → Array Point
  → Fragment
  → Either (Variant (ConnectorErrors r)) Fragment
placePending style anchors level = do
  _ ← oneEachColumn (Array.sortWith uOfPending level.pending)
  foldM (placedClause style) level chosen
  where
  chosen = Array.sortWith uOfPending
    (Array.filter (anchoredAmong anchors) level.pending)

latticeDropWith ∷ SlopeTable → Maybe Range → Maybe Units
latticeDropWith table found = found >>= allowed
  where
  fall = (dimensions table.shared).fall
  scale = BigInt.fromInt (shearedScaleFor table)
  stride = scale * BigInt.fromInt fall
  allowed range = fitting range.most (onLattice range.least)
  onLattice least = times fall (fromBigInt (max one (ceilingSteps least)))
  ceilingSteps least = negate (negate (toShearedParts least) / stride)
  fitting most drop
    | maybe true ((scale * toBigInt drop) <= _) (toShearedParts <$> most) =
        Just drop
    | otherwise = Nothing

-- | A placed clause and connector, with the consumed reservation
-- | removed from the stopping level. G2e1 keeps these pieces so the
-- | stretch owning the anchor can carry them through its width solve.
placedClauseParts
  ∷ ∀ r
  . Style
  → Fragment
  → Pending
  → Either (Variant (ConnectorErrors r))
      { without ∷ Fragment, clause ∷ Fragment, connector ∷ Fragment }
placedClauseParts style level (Pending pending) = do
  port ← portOf pending.anchor pending.clause
  let
    without = pendingRemoved pending.anchor level
    atAnchor = movedBy style (offsetBetween port pending.anchor)
      pending.clause
  fall ← note (connectorFailure (NoDropClears pending.anchor))
    ( latticeDrop
        ( dropRange (droppingOf style) without
            (portRayRemoved pending.anchor atAnchor)
        )
    )
  let
    ends = { anchor: pending.anchor, port: displace pending.anchor (down fall) }
    hung = movedBy style (down fall) atAnchor
    clause = portRayRemoved ends.port hung
    connector = connectorFrom style without ends
    lines =
      { anchor: supportAt Downward pending.anchor level
      , port: supportAt Upward ends.port hung
      }
  strokeClear style ends { level: without, clause, connector, lines }
  pure { without, clause: clause { ports = [] }, connector }

placedClause
  ∷ ∀ r
  . Style
  → Fragment
  → Pending
  → Either (Variant (ConnectorErrors r)) Fragment
placedClause style level pending = do
  parts ← placedClauseParts style level pending
  pure (hungWith parts.without parts.clause parts.connector)

-- | The level with the clause, its port consumed, and its connector
-- | drawn after it. The drop has cleared the clause of the level's rays,
-- | and `strokeClear` the connector of both (review 2, N2; review 3,
-- | F1).
hungWith ∷ Fragment → Fragment → Fragment → Fragment
hungWith level clause connector = overlayAll level.anchors
  (NonEmptyArray.cons' level [ clause { ports = [] }, connector ])

-- | The least positive lattice drop the range allows.
latticeDrop ∷ Maybe Range → Maybe Units
latticeDrop = latticeDropWith slopes

-- | A lattice drop along the connector slope, with a whole offset on each
-- | axis.
down ∷ Units → Offset
down fall = Offset
  { x: times connectorDimensions.run
      (divideRoundingDown fall connectorDimensions.fall)
  , y: fall
  }

-- | The clause moved by the offset, its extent built anew where it then
-- | stands.
movedBy ∷ Style → Offset → Fragment → Fragment
movedBy style (Offset offset) clause =
  lower (settingsOf style).bandHeight offset.y (shift offset.x clause)

-- | What the drop keeps between a clause and its level: an em / 16, in
-- | sheared columns a band wide.
droppingOf ∷ Style → { gap ∷ Units, column ∷ Units }
droppingOf style =
  { gap: sixteenthOfEm settings, column: settings.bandHeight }
  where
  settings = settingsOf style
