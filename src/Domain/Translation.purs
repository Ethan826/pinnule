-- | Drawn things moved by an offset, exactly: primitives, segments, boxes
-- | and points in tenths of a unit. A fragment moves everything it draws
-- | with these (`Domain.Fragment`).
module Domain.Translation
  ( translatePrimitive
  , translateSegment
  , translatedBox
  , translateTenths
  ) where

import Prelude

import Domain.Geometry
  ( Box
  , Offset(..)
  , boxOf
  , displace
  , maxCorner
  , minCorner
  , toBigInt
  )
import Domain.Primitive (Corner, Curve, Label, Primitive(..), Segment)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

tenthsPerUnit ∷ BigInt
tenthsPerUnit = BigInt.fromInt 10

translatePrimitive ∷ Offset → Primitive → Primitive
translatePrimitive offset primitive = case primitive of
  SegmentPrimitive segment → SegmentPrimitive (translateSegment offset segment)
  CornerPrimitive corner → CornerPrimitive (translateCorner offset corner)
  LabelPrimitive label → LabelPrimitive (translateLabel offset label)
  CurvePrimitive curve → CurvePrimitive (translateCurve offset curve)

translateSegment ∷ Offset → Segment → Segment
translateSegment offset segment = segment
  { from = displace segment.from offset, to = displace segment.to offset }

translatedBox ∷ Offset → Box → Box
translatedBox offset box =
  boxOf (displace (minCorner box) offset) (displace (maxCorner box) offset)

-- | A point in tenths moved by the offset, which is in units.
translateTenths
  ∷ Offset → { x ∷ BigInt, y ∷ BigInt } → { x ∷ BigInt, y ∷ BigInt }
translateTenths (Offset offset) point =
  { x: point.x + inTenths offset.x, y: point.y + inTenths offset.y }
  where
  inTenths units = toBigInt units * tenthsPerUnit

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

translateLabel ∷ Offset → Label → Label
translateLabel offset label = label { start = displace label.start offset }
