-- | What a drawing with relative clauses shows, read from its primitives
-- | alone, apart from layout's code (P3-T02b): its level lines, the line
-- | a connector ends on at each end, a label by its text, and whether a
-- | port's upward ray, as wide as the connector's reach and a margin each
-- | side, clears the shapes between its port and its anchor's line. The
-- | ray is a strip along (-3, -4), decided by the separating axis test
-- | (`Test.Overlap`) in sheared parts of a unit, so its reach is exact; the
-- | strokes through its two ends are the lines it starts and ends on.
module Test.RelativeDrawn
  ( Clearing
  , Ends
  , levelSegments
  , portLine
  , anchorLine
  , labelNamed
  , rayClears
  , movedLeft
  , y
  , x
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe, isNothing)
import Domain.Geometry
  ( Offset(..)
  , Point(..)
  , Units
  , displace
  , fromInt
  , toBigInt
  )
import Domain.Primitive (Drawing, Label, Primitive(..), Segment)
import Domain.Shear (connectorReach, fromUnits, toShearedParts)
import Domain.TextMetrics (TextMetrics)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.DrawingShapes (labelOf, placedStroke, placedText, segmentsOf)
import Test.Overlap (Polygon, interiorsMeet)

-- | A connector's width and the margin its ray keeps.
type Clearing = { width ∷ Units, margin ∷ Units }

-- | A connector's two ends.
type Ends = { anchor ∷ Point, port ∷ Point }

-- | Every level stroke, a corner's included.
levelSegments ∷ Drawing → Array Segment
levelSegments drawing = Array.filter level
  (Array.concatMap segmentsOf drawing.primitives)
  where
  level segment = y segment.from == y segment.to

-- | The level stroke the connector's port, its lower end, lies on: a
-- | baseline's stretch, whose end is no drawn segment's end, or a
-- | phrase's horizontal. Where on it the port stands is `rayClears`'s
-- | to decide.
portLine ∷ Drawing → Segment → Maybe Segment
portLine drawing connector = Array.find (holds connector.to)
  (levelSegments drawing)

-- | The level stroke the connector's anchor, its upper end, lies on.
anchorLine ∷ Drawing → Segment → Maybe Segment
anchorLine drawing connector = Array.find (holds connector.from)
  (levelSegments drawing)

-- | The first label with the text.
labelNamed ∷ String → Drawing → Maybe Label
labelNamed text drawing = Array.find named
  (Array.mapMaybe labelOf drawing.primitives)
  where
  named label = label.text == text

-- | Whether the strip of the port's upward ray, from the port to the
-- | anchor's line, its reach and the margin wide each side, meets no
-- | stroke or label of the drawing but the connector, the level strokes
-- | through the port and the anchor, and the labels standing on the
-- | anchor's line or above it, whose descenders the anchor's own rule
-- | clears (R2-21).
rayClears ∷ TextMetrics → Clearing → Drawing → Ends → Boolean
rayClears metrics clearing drawing ends = Array.all clear shapes
  where
  strip = rayStrip clearing ends
  clear polygon = not (interiorsMeet strip (inShearedScale polygon))
  shapes = Array.mapMaybe _.polygon
    ( map placedStroke (Array.filter crossable segments)
        <> map (placedText metrics)
          (Array.filter below (Array.mapMaybe labelOf drawing.primitives))
    )
  below label = y label.start > y ends.anchor
  segments = Array.concatMap segmentsOf
    (Array.filter notConnector drawing.primitives)
  crossable segment = isNothing
    ( Array.find (onEnd segment)
        [ ends.anchor, ends.port ]
    )
  onEnd segment point = y segment.from == y segment.to && holds point segment
  notConnector primitive = case primitive of
    SegmentPrimitive segment → not (theConnector segment)
    _ → true
  theConnector segment = segment.from == ends.anchor
    && y segment.from /= y segment.to

-- | The strip in sheared parts: from the port's height to the anchor's, its
-- | u the port's, give or take the reach and the margin.
rayStrip ∷ Clearing → Ends → Polygon
rayStrip clearing ends =
  [ at (portX - half) portY
  , at (portX + half) portY
  , at (portX + half - rise * runPart) anchorY
  , at (portX - half - rise * runPart) anchorY
  ]
  where
  -- 275210 corner parts × 56 fall units (G4a R12).
  shearedUnit = BigInt.fromInt 15411760
  runPart = BigInt.fromInt 33
  half = toShearedParts
    (connectorReach clearing.width <> fromUnits clearing.margin)
  portX = shearedUnit * x ends.port
  portY = shearedUnit * y ends.port
  anchorY = shearedUnit * y ends.anchor
  rise = (portY - anchorY) / BigInt.fromInt 56
  at u v = { x: u, y: v }

-- | A polygon in corner parts, in sheared parts.
inShearedScale ∷ Polygon → Polygon
inShearedScale = map scaled
  where
  scaled vertex = { x: scale * vertex.x, y: scale * vertex.y }
  scale = BigInt.fromInt 56

-- | The point moved left by the units given.
movedLeft ∷ Int → Point → Point
movedLeft units point =
  displace point (Offset { x: fromInt (negate units), y: fromInt 0 })

-- | Whether the point lies on the level segment, its ends included.
holds ∷ Point → Segment → Boolean
holds point segment = y point == y segment.from
  && min (x segment.from) (x segment.to) <= x point
  && x point <= max (x segment.from) (x segment.to)

x ∷ Point → BigInt
x (Point point) = toBigInt point.x

y ∷ Point → BigInt
y (Point point) = toBigInt point.y
