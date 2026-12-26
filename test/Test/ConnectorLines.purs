-- | The lines an anchor sits on, named as a caller names them to
-- | `withPendingOn` (P3-T02a; review 4, F1): the strokes a fragment drew
-- | level through the point, each the polygon the fragment holds, so that
-- | the ray carries the very stroke drawn there and nothing standing
-- | there by chance.
module Test.ConnectorLines
  ( linesAt
  , linesUnder
  , labelLine
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import Domain.Fragment (Fragment)
import Domain.Geometry (Point(..), Units, displace, offsetBetween, toBigInt)
import Domain.Primitive
  ( Corner
  , Label
  , Primitive(..)
  , Segment
  , polylineSegments
  )
import Domain.Shear (Stroke)
import Domain.Translation (translateCornerPoint)
import Features.Layout.Style (Style, settingsOf)
import Features.Layout.StrokePolygon (levelPolygon)
import JS.BigInt (BigInt)
import Test.DrawingShapes (labelOf, segmentsOf)
import Test.OwnLine (zoneCrossers)

-- | The strokes of the fragment the point sits on, as the fragment drew
-- | them: each line, or part of a corner, drawn level through the point,
-- | if its polygon is among the fragment's shapes: the horizontal of a
-- | phrase under its object, a fork's line under its conjunct.
linesAt ∷ Point → Fragment → Array Stroke
linesAt point fragment = Array.filter (_ `Array.elem` fragment.shapes)
  ( map levelPolygon
      ( Array.filter (through point)
          (Array.concatMap partsOf fragment.primitives)
      )
  )

-- | The strokes the whole draws through the point of the part, in the
-- | part's own coordinates: the part placed where its label of the text
-- | given went in the whole.
linesUnder ∷ String → Fragment → Point → Fragment → Array Stroke
linesUnder text whole point part = case startOf part, startOf whole of
  Just before, Just after → brought before after
  _, _ → []
  where
  startOf fragment = _.start <$> Array.find ((_ == text) <<< _.text)
    (Array.mapMaybe labelOf fragment.primitives)
  brought before after = map (translateCornerPoint (offsetBetween after before))
    <$> linesAt (displace point (offsetBetween before after)) whole

-- | The carrier below a phrase's label is already drawn. A plain slot's
-- | carrier is still to be laid, at the configured primary gap.
labelLine ∷ Style → Fragment → Label → BigInt → Point
labelLine style fragment label advance = Point { x: start.x, y: carrierY }
  where
  Point start = label.start
  gap = (settingsOf style).textGap
  segments = Array.concatMap segmentsOf fragment.primitives
  carrier =
    (zoneCrossers { label, advance, textGap: toBigInt gap } segments).carrier
  carrierY = maybe (start.y <> gap) (yOf <<< _.from)
    (carrier >>= Array.index segments)

-- | The straight parts of a line or a corner, each in the order drawn.
partsOf ∷ Primitive → Array Segment
partsOf primitive = case primitive of
  SegmentPrimitive segment → [ segment ]
  CornerPrimitive corner → cornerParts corner
  PolylinePrimitive path → polylineSegments path
  _ → []

cornerParts ∷ Corner → Array Segment
cornerParts corner =
  [ { from: corner.from, to: corner.corner, stroke: corner.stroke }
  , { from: corner.corner, to: corner.to, stroke: corner.stroke }
  ]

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
