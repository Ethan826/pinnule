-- | A relative possessive's port (P3-T02c ruling 4; HL 59.16, p. 104,
-- | owner rulings 2026-12-09 and R4): the possessive hangs as the first
-- | slant under its clause's subject, and its clause's connector cannot
-- | end on that slant, which it runs parallel to. So the connector ends
-- | at a port on the level of the slant's middle, left of the whole
-- | clause, and a level dashed leg runs right from the port to that
-- | middle, touching the slant there alone, as R&K's printed diagram
-- | shows it. The middle is the whole point of the slant's lattice, a
-- | whole number of steps along the slant from its attachment, nearest its
-- | middle, the upper where two are as near; where the leg from there
-- | would meet the ink of its word's descenders, the nearest point from
-- | which it would not, or the slant's foot where none is clear (R7, R8,
-- | `Features.Layout.LegContact`). The slot
-- | marks that point as its port (`Features.Layout.SlotClauses`); once
-- | the clause is measured, the port moves left along that level until
-- | its upward ray clears every shape of the clause above it
-- | (`leftOfAllAbove`), and at least the least leg, the style's
-- | `possessiveLeg`, an em and a half (R4), and the leg is drawn as the
-- | stroke the connector's end sits on.
-- | Both ends are whole points, so the lattice drop holds. These are the
-- | design's rules adapted (`Features.Layout.ConnectorPort`), with no
-- | published source of their own.
module Features.Layout.PortFoot
  ( middlePorted
  , slantMiddleOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Domain.Diagram (Role(..))
import Domain.Fragment (Fragment, overlayAll)
import Domain.Geometry (Point)
import Domain.Primitive (Primitive(..), Segment)
import Domain.Shear (Heading(..), rayOn)
import Features.Layout.ConnectorPort (leftOfAllAbove)
import Features.Layout.ConnectorStroke (connectorWidth)
import Features.Layout.LegContact (legContactOf)
import Features.Layout.PortRun (segmentFragment)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm, strokeFor)
import Features.Layout.StrokePolygon (levelPolygon)

-- | The clause with its one port, the middle of its possessive's slant,
-- | moved left to clear the clause, the leg drawn from it to the middle
-- | and its upward ray kept, sitting on the leg; a clause without exactly
-- | one port as it is, for `withPending` to refuse.
middlePorted ∷ Style → Fragment → Fragment
middlePorted style level = case level.ports of
  [ middle ] → withLeg style level middle (portOf style level middle)
  _ → level

-- | Where the leg meets the slant of the first branch given, if it has
-- | one: the slant's middle, the lattice point nearest it whose leg
-- | clears its word's descender ink, or the slant's foot
-- | (`Features.Layout.LegContact`).
slantMiddleOf ∷ Style → Array Fragment → Maybe Point
slantMiddleOf style branches = do
  branch ← Array.head branches
  slant ← Array.find (leaving branch.anchors.left)
    (Array.mapMaybe segmentOf branch.primitives)
  pure (legContactOf style branch slant)

-- | Where the port stands: left along the middle's level as far as its
-- | ray needs, and at least the least leg, the style's `possessiveLeg`
-- | (R4).
portOf ∷ Style → Fragment → Point → Point
portOf style level middle = leftOfAllAbove
  { margin: sixteenthOfEm settings, width: connectorWidth style }
  settings.possessiveLeg
  middle
  level.shapes
  where
  settings = settingsOf style

-- | The clause with the leg from the port to the middle, its port there,
-- | and the port's upward ray, which carries the leg as its support.
withLeg ∷ Style → Fragment → Point → Point → Fragment
withLeg style level middle port = legged
  { ports = [ port ]
  , rays = Array.snoc legged.rays
      (rayOn Upward (connectorWidth style) port [ levelPolygon leg ])
  }
  where
  leg = { from: port, to: middle, stroke: strokeFor style Connector }
  legged = overlayAll level.anchors
    (NonEmptyArray.cons' level [ segmentFragment style leg ])

segmentOf ∷ Primitive → Maybe Segment
segmentOf primitive = case primitive of
  SegmentPrimitive segment → pure segment
  _ → Nothing

leaving ∷ Point → Segment → Boolean
leaving point segment = segment.from == point
