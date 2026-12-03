-- | What `Test.Features.LayoutLegRoles` reads from a drawing: the widths
-- | and heights of the legs, whether the first leg clears the line's
-- | words, and the clearance faults, in EB Garamond with the hang gap at
-- | 76 or at the reference settings.
module Test.Features.LayoutLegRolesChecks
  ( smallHangGap
  , widthOf
  , legsClearOfLine
  , legHeightsAndFaults
  , legsAndLabels
  , faultsAndLegs
  ) where

import Prelude

import Data.Array as Array
import Domain.Geometry (Point(..), fromInt, toBigInt)
import Domain.Primitive (Drawing, Primitive(..), Segment, strokeWidth)
import Domain.TextMetrics (TextMetrics, lengthUnits)
import Features.Layout.Style (Settings)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.DrawingChecks (clearanceFaults)
import Test.GaramondLayout (garamondSettings)
import Test.LayoutLegChecks (levelLegs)

-- | EB Garamond's settings with the hang gap at 76: above half the
-- | Primary width, 75, as T04b ruling 4 requires, and well short of the
-- | reach of the line's descenders; built when called.
smallHangGap ∷ Unit → Settings
smallHangGap _ = (garamondSettings unit) { hangGap = fromInt 76 }

widthOf ∷ Segment → BigInt
widthOf segment = toBigInt (strokeWidth segment.stroke)

-- | The clearance faults at the small hang gap, and for each leg whether
-- | it lies clear of the line.
legsClearOfLine
  ∷ TextMetrics → Drawing → { faults ∷ Array String, clear ∷ Array Boolean }
legsClearOfLine metrics drawing =
  { faults: clearanceFaults metrics (smallHangGap unit).textGap drawing
  , clear: map (clearOfLine metrics) (levelLegs drawing)
  }

-- | The heights of the legs, top to bottom, and the clearance faults at
-- | the small hang gap.
legHeightsAndFaults
  ∷ TextMetrics
  → Drawing
  → { heights ∷ Array BigInt, faults ∷ Array String }
legHeightsAndFaults metrics drawing =
  { heights: Array.sort (map (yOf <<< _.from) (levelLegs drawing))
  , faults: clearanceFaults metrics (smallHangGap unit).textGap drawing
  }

-- | The legs and every label, without the other strokes: the short
-- | ascent's descenders, 320 below words that stand 76 off their lines,
-- | cross those lines by design (T04b ruling 1), so only the legs are
-- | judged against the words.
legsAndLabels ∷ Drawing → Drawing
legsAndLabels drawing = drawing
  { primitives = Array.filter isLabel drawing.primitives
      <> map SegmentPrimitive (levelLegs drawing)
  }
  where
  isLabel (LabelPrimitive _) = true
  isLabel _ = false

-- | The clearance faults in EB Garamond, and how many legs are drawn.
faultsAndLegs
  ∷ TextMetrics → Drawing → { faults ∷ Array String, legs ∷ Int }
faultsAndLegs metrics drawing =
  { faults: clearanceFaults metrics (garamondSettings unit).textGap drawing
  , legs: Array.length (levelLegs drawing)
  }

-- | Whether the leg's top, half its width above its centre, lies at
-- | least max(hang gap, descent - text gap + em / 16) below the centre
-- | of the line, y = 0; in halves, 2 y - width ≥ 2 × that.
clearOfLine ∷ TextMetrics → Segment → Boolean
clearOfLine metrics leg = BigInt.fromInt 2 * yOf leg.from - widthOf leg
  >= BigInt.fromInt 2 * max hangGap descenders
  where
  settings = smallHangGap unit
  hangGap = toBigInt settings.hangGap
  descent = toBigInt (lengthUnits metrics.descent)
  descenders = descent - toBigInt settings.textGap + sixteenth
  sixteenth = BigInt.fromInt 100

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
