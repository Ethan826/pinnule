-- | Drawn things moved by an offset, exactly: primitives, segments, boxes
-- | and points in corner parts of a unit. A fragment moves everything it draws
-- | with these (`Domain.Fragment`).
module Domain.Translation
  ( translatePrimitive
  , translateSegment
  , translatedBox
  , translateCornerPoint
  , translateLabel
  ) where

import Prelude

import Domain.Slope (cornerPartsPerUnit)

import Domain.Geometry
  ( Box
  , Offset(..)
  , boxOf
  , displace
  , maxCorner
  , minCorner
  , toBigInt
  )
import Domain.Primitive (Corner, Curve, Label, Polyline, Primitive(..), Segment)
import JS.BigInt (BigInt)

translatePrimitive ∷ Offset → Primitive → Primitive
translatePrimitive offset primitive = case primitive of
  SegmentPrimitive segment → SegmentPrimitive (translateSegment offset segment)
  CornerPrimitive corner → CornerPrimitive (translateCorner offset corner)
  PolylinePrimitive path → PolylinePrimitive (translatePolyline offset path)
  LabelPrimitive label → LabelPrimitive (translateLabel offset label)
  CurvePrimitive curve → CurvePrimitive (translateCurve offset curve)

translateSegment ∷ Offset → Segment → Segment
translateSegment offset segment = segment
  { from = displace segment.from offset, to = displace segment.to offset }

translatedBox ∷ Offset → Box → Box
translatedBox offset box =
  boxOf (displace (minCorner box) offset) (displace (maxCorner box) offset)

-- | A point in corner parts moved by the offset, which is in units.
translateCornerPoint
  ∷ Offset → { x ∷ BigInt, y ∷ BigInt } → { x ∷ BigInt, y ∷ BigInt }
translateCornerPoint (Offset offset) point =
  { x: point.x + inCornerParts offset.x, y: point.y + inCornerParts offset.y }
  where
  inCornerParts units = toBigInt units * cornerPartsPerUnit

translateLabel ∷ Offset → Label → Label
translateLabel offset label = label { start = displace label.start offset }

translateCurve ∷ Offset → Curve → Curve
translateCurve offset curve = curve
  { from = displace curve.from offset
  , control = displace curve.control offset
  , to = displace curve.to offset
  }

translateCorner ∷ Offset → Corner → Corner
translateCorner offset corner = corner
  { from = displace corner.from offset
  , corner = displace corner.corner offset
  , to = displace corner.to offset
  }

translatePolyline ∷ Offset → Polyline → Polyline
translatePolyline offset path = path
  { from = displace path.from offset
  , firstCorner = displace path.firstCorner offset
  , secondCorner = displace path.secondCorner offset
  , to = displace path.to offset
  }
