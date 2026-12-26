-- | The lines a connector's ends sit on (P3-T02a review 4, F1; P3-T02b
-- | ruling 4): the strokes a fragment draws level through a point, each
-- | the very polygon the fragment holds. A slot does not draw its own
-- | line, so a clause left pending under a word, or a port at a stretch's
-- | end, gets its ray's support where the line is drawn: at the stopping
-- | level, once the clause's baseline, a phrase's horizontal or a fork's
-- | line stands there (`supportedRays`). A ray already carrying a support
-- | keeps it.
module Features.Layout.ConnectorLines
  ( linesThrough
  , levelThrough
  , supportedRays
  , pendingSupportedBy
  ) where

import Prelude

import Data.Array as Array
import Domain.Fragment (Fragment, Pending(..))
import Domain.Geometry (Point(..), Units)
import Domain.Primitive
  ( Primitive(..)
  , Segment
  , cornerSegments
  , polylineSegments
  )
import Domain.Shear (Ray, Stroke, shearPoint)
import Features.Layout.StrokePolygon (levelPolygon)

-- | The strokes of the fragment drawn level through the point, as it
-- | holds them among its shapes: a baseline, a phrase's horizontal.
linesThrough ∷ Point → Fragment → Array Stroke
linesThrough point fragment = map levelPolygon (levelThrough point fragment)

-- | The segments, or parts of a corner, the fragment draws level through
-- | the point, each whose polygon it holds among its shapes.
levelThrough ∷ Point → Fragment → Array Segment
levelThrough point fragment = Array.filter held
  (Array.filter (through point) (Array.concatMap partsOf fragment.primitives))
  where
  held segment = Array.elem (levelPolygon segment) fragment.shapes

-- | The fragment with each ray that carries no support given the lines it
-- | starts on among the points given: the anchors of its pending clauses
-- | and its ports.
supportedRays ∷ Array Point → Fragment → Fragment
supportedRays points fragment = fragment { rays = map supported fragment.rays }
  where
  supported ray
    | Array.null ray.support = ray { support = supportOf ray }
    | otherwise = ray
  supportOf ray = Array.concatMap (linesAtStart ray) points
  linesAtStart ray point
    | startsAt point ray = linesThrough point fragment
    | otherwise = []

-- | The fragment with each ray of a clause pending on it that carries no
-- | support given the lines the fragments given draw through its anchor:
-- | a phrase's horizontal under its object, which the phrase draws, so
-- | that the phrase's own check lets the ray touch it there.
pendingSupportedBy ∷ Array Fragment → Fragment → Fragment
pendingSupportedBy lines fragment = fragment
  { rays = map supported fragment.rays }
  where
  anchors = map anchorOf fragment.pending
  supported ray
    | Array.null ray.support = ray { support = supportOf ray }
    | otherwise = ray
  supportOf ray = Array.concatMap (linesAt ray) anchors
  linesAt ray anchor
    | startsAt anchor ray = linesUnder anchor
    | otherwise = []
  linesUnder anchor = Array.concatMap (linesThrough anchor) lines
  anchorOf (Pending pending) = pending.anchor

-- | A segment, or a corner's two strokes; nothing else draws a line.
partsOf ∷ Primitive → Array Segment
partsOf primitive = case primitive of
  SegmentPrimitive segment → [ segment ]
  CornerPrimitive corner → bothOf (cornerSegments corner)
  PolylinePrimitive path → polylineSegments path
  _ → []
  where
  bothOf parts = [ parts.first, parts.second ]

-- | Whether the ray starts at the point.
startsAt ∷ Point → Ray → Boolean
startsAt point ray = ray.start == shearPoint point

-- | Whether the segment runs level at the point's height and over it.
through ∷ Point → Segment → Boolean
through point segment = yOf segment.from == yOf point
  && yOf segment.to == yOf point
  && min (xOf segment.from) (xOf segment.to) <= xOf point
  && xOf point <= max (xOf segment.from) (xOf segment.to)

xOf ∷ Point → Units
xOf (Point point) = point.x

yOf ∷ Point → Units
yOf (Point point) = point.y
