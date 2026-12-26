-- | A relative clause's port line run on to its port (P3-T02b rulings 4
-- | and 8; R2-1): the line holding the relative word, a phrase's
-- | horizontal or the baseline at the line's end, is lengthened to the
-- | point the port's ray needs, refused if the run would cross any other
-- | shape of the clause. The line is lengthened as one stroke: the very
-- | segment, or the corner's level leg, that draws it through the port
-- | is made longer where its free end stands short of the point, its
-- | shape with it and every ray carrying that shape as its support. A
-- | piece drawn on beside it would leave the connector's leaning cap
-- | across the stroke it continues, which is no line the connector ends
-- | on (owner's check 20261210-121436, S1). A line whose end on that
-- | side is a corner's, or that already reaches the point, gets a piece
-- | of its own, as before. These are the design's rules, with no
-- | published source of their own.
module Features.Layout.PortRun
  ( runOnTo
  , runMeets
  , segmentFragment
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe, isJust, maybe)
import Domain.Contact (interiorsMeet)
import Domain.Extent (CornerPoint)
import Domain.Fragment
  ( Anchors
  , Fragment
  , extentOfShapes
  , overlayAll
  , unconnected
  )
import Domain.Geometry (Point(..), Units)
import Domain.Primitive
  ( Corner
  , Primitive(..)
  , Segment
  , cornerSegments
  , segmentBounds
  )
import Features.Layout.ConnectorLines (levelThrough)
import Features.Layout.Failure (LayoutFailure, reservedCrossed)
import Features.Layout.Style (Style, settingsOf)
import Features.Layout.StrokePolygon (levelPolygon)

-- | What a port line's run to its port is refused as, if it would cross.
portLine ∷ String
portLine = "a relative clause's line run on to its port"

-- | The refusal of a run that would cross, or has no line to run along.
runRefused ∷ Either LayoutFailure Fragment
runRefused = Left (reservedCrossed { placement: portLine })

-- | The level with the line through the port run on to the point given,
-- | the clause's line made as long if it ends there; refused if the run
-- | would cross any of the level's shapes.
runOnTo
  ∷ Style → Fragment → Point → Point → Either LayoutFailure Fragment
runOnTo style level port moved
  | port == moved = pure level
  | otherwise = ranOn style level port moved

-- | One drawn segment, its polygon its shape.
segmentFragment ∷ Style → Segment → Fragment
segmentFragment style segment = unconnected
  { bounds: segmentBounds segment
  , anchors:
      { left: segment.from
      , right: segment.to
      , attachments: []
      , marked: { first: segment.from, last: segment.to }
      }
  , primitives: [ SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: extentOfShapes (settingsOf style).bandHeight [ polygon ]
  , junctions: []
  , crossings: []
  }
  where
  polygon = levelPolygon segment

-- | The level's shapes the run along the stroke through the port to the
-- | point would cross, the stroke's own left out; none if there is no
-- | such stroke or the point is the port.
runMeets ∷ Fragment → Point → Point → Array (Array CornerPoint)
runMeets level port moved =
  maybe [] (metAlong level port moved) (runThrough level port moved)

-- | The stroke a run from the port to the point would lengthen, if the
-- | point is not the port and a stroke runs through it.
runThrough ∷ Fragment → Point → Point → Maybe Segment
runThrough level port moved
  | port == moved = Nothing
  | otherwise = Array.head (levelThrough port level)

-- | The level's shapes the run along the stroke given would cross, the
-- | stroke's own left out.
metAlong
  ∷ Fragment → Point → Point → Segment → Array (Array CornerPoint)
metAlong level port moved through = Array.filter
  (interiorsMeet (levelPolygon through { from = port, to = moved }))
  (Array.filter (_ /= levelPolygon through) level.shapes)

-- | The run along the stroke through the port, refused if there is none.
ranOn ∷ Style → Fragment → Point → Point → Either LayoutFailure Fragment
ranOn style level port moved = maybe runRefused
  (ranWith style level port moved)
  (Array.head (levelThrough port level))

-- | The run as drawn, or its refusal if it crosses a shape.
ranWith
  ∷ Style
  → Fragment
  → Point
  → Point
  → Segment
  → Either LayoutFailure Fragment
ranWith style level port moved through =
  if crosses then runRefused else pure drawn
  where
  run = through { from = port, to = moved }
  others = Array.filter (_ /= levelPolygon through) level.shapes
  crosses = Array.any (interiorsMeet (levelPolygon run)) others
  pieced = overlayAll (anchorsRunTo port moved level)
    (NonEmptyArray.cons' level [ segmentFragment style run ])
  drawn = maybe pieced (lengthenedIn pieced level through)
    (longerTo through moved)

-- | The level's anchors, its right one moved to the point if it was the
-- | port.
anchorsRunTo ∷ Point → Point → Fragment → Anchors
anchorsRunTo port moved level
  | level.anchors.right == port = level.anchors { right = moved }
  | otherwise = level.anchors

-- | The stroke made longer at its right end to the point, if that end is
-- | short of it.
longerTo ∷ Segment → Point → Maybe Segment
longerTo through moved
  | rightward through && xOf moved > xOf through.to =
      Just (endingAt through moved)
  | not (rightward through) && xOf moved > xOf through.from =
      Just (startingAt through moved)
  | otherwise = Nothing

-- | Whether the segment runs left to right.
rightward ∷ Segment → Boolean
rightward segment = xOf segment.to >= xOf segment.from

endingAt ∷ Segment → Point → Segment
endingAt segment point = segment { to = point }

startingAt ∷ Segment → Point → Segment
startingAt segment point = segment { from = point }

-- | The level with the stroke lengthened in place of the run's piece:
-- | its primitive, its shape and the rays it supports, with the bounds
-- | and the extent the piece gave; the level with the piece if no
-- | primitive draws the stroke with its end free there.
lengthenedIn ∷ Fragment → Fragment → Segment → Segment → Fragment
lengthenedIn pieced level through longer =
  if Array.any isJust replaced then lengthened else pieced
  where
  replaced = map (lengthenedPrimitive through longer) level.primitives
  longerShape = lengthenedShape through longer
  lengthened = pieced
    { primitives = Array.zipWith fromMaybe level.primitives replaced
    , shapes = map longerShape level.shapes
    , rays = map longerRay level.rays
    }
  longerRay ray = ray { support = map longerShape ray.support }

-- | The shape, the stroke's made longer.
lengthenedShape
  ∷ Segment → Segment → Array CornerPoint → Array CornerPoint
lengthenedShape through longer shape =
  if shape == levelPolygon through then levelPolygon longer else shape

-- | The primitive drawing the stroke, with the stroke made longer, if the
-- | end that moves is free: a segment's either end, a corner's own end.
lengthenedPrimitive ∷ Segment → Segment → Primitive → Maybe Primitive
lengthenedPrimitive through longer primitive = case primitive of
  SegmentPrimitive segment → lengthenedSegment through longer segment
  CornerPrimitive corner → lengthenedCorner through longer corner
  -- The level leg of a fork polyline joins two arms and has no free end.
  PolylinePrimitive _ → Nothing
  _ → Nothing

lengthenedSegment ∷ Segment → Segment → Segment → Maybe Primitive
lengthenedSegment through longer segment =
  if segment == through then Just (SegmentPrimitive longer) else Nothing

-- | The corner, as a primitive, with the leg made longer at its own end,
-- | the corner point kept.
lengthenedCorner ∷ Segment → Segment → Corner → Maybe Primitive
lengthenedCorner through longer corner = lengthenedLegs
  (cornerSegments corner)
  where
  lengthenedLegs legs
    | legs.second == through && longer.from == through.from =
        Just (cornerTo corner longer.to)
    | legs.first == through && longer.to == through.to =
        Just (cornerFrom corner longer.from)
    | otherwise = Nothing

cornerTo ∷ Corner → Point → Primitive
cornerTo corner point = CornerPrimitive corner { to = point }

cornerFrom ∷ Corner → Point → Primitive
cornerFrom corner point = CornerPrimitive corner { from = point }

xOf ∷ Point → Units
xOf (Point point) = point.x
