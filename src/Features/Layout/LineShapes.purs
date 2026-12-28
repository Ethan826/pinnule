-- | The shapes the descender clearance reads off a line (P2-T04d ruling
-- | 3): each descender box of the words standing on it, as a rectangle in
-- | corner parts from the baseline down, and each segment of each straight
-- | stroke hanging from it. A slant hangs from the line when it starts on
-- | it and runs down along a positive multiple of the modifier slope. A
-- | stroke that starts where a hanging segment ends and runs down along
-- | the slant continues the same slant, as a coordination of modifiers
-- | carries each conjunct's slant on below its dashed line.
-- | A steep fork arm can share that direction. Its reflected partner
-- | shares its start or end at the apex, even when a nested fork's
-- | apex or first line lies on the line being searched.
-- | This also holds for arms tucked into heavy lines and arms read from
-- | mitered light corners, since their stroke centers are still reflected.
-- | Attachments and ObjectCenter search whole branches; LineDescenders
-- | searches whole measured parts. Each search receives both arms.
module Features.Layout.LineShapes
  ( boxPolygon
  , hangingSlants
  , modifierSlants
  , straightOf
  ) where

import Prelude

import Domain.Slope (modifierDimensions, cornerPartsPerUnit)

import Data.Array as Array
import Domain.Extent (CornerPoint)
import Domain.Geometry (Point(..), Units, toBigInt)
import Domain.Primitive
  ( Pattern(..)
  , Primitive(..)
  , Segment
  , cornerSegments
  , polylineSegments
  , strokePattern
  )
import Domain.TextMetrics (DescenderBox)

import JS.BigInt (BigInt)
import JS.BigInt as BigInt

-- | The polygon, in corner parts, of a descender box of words whose baseline
-- | starts at the point given.
boxPolygon ∷ Point → DescenderBox → Array CornerPoint
boxPolygon (Point start) box =
  [ corner box.left zero
  , corner box.right zero
  , corner box.right (toBigInt box.depth)
  , corner box.left (toBigInt box.depth)
  ]
  where
  corner x y =
    { x: cornerPartsPerUnit * (toBigInt start.x + toBigInt x)
    , y: cornerPartsPerUnit * (toBigInt start.y + y)
    }

-- | Every segment of the slants among the primitives that hang from the
-- | line at the height given: each straight stroke, a corner's two
-- | included, on the modifier slope from a point on the line or where such
-- | a segment ends.
hangingSlants ∷ Units → Array Primitive → Array Segment
hangingSlants = modifierSlants []

-- | As `hangingSlants`, less each slant that leaves the line at one of
-- | the x given, where a fork's apex opens its arms, with every segment
-- | after it: an arm is no modifier's slant, and is never moved for a
-- | descender (P2-T04d, owner ruling R2).
modifierSlants ∷ Array Units → Units → Array Primitive → Array Segment
modifierSlants apexes height primitives = slantsOnFrom slants hanging hanging
  where
  strokes = Array.concatMap straightOf primitives
  rising = Array.filter risesRight strokes
  slants = Array.filter isSlant strokes
  isSlant segment = runsDown segment && not (forkArm rising segment)
  hanging = Array.filter leavesTheLine slants
  leavesTheLine segment = startsAt (toBigInt height) segment
    && not (Array.elem (xOf segment.from) (map toBigInt apexes))

-- | A primitive's straight strokes: a segment, or a corner's two.
straightOf ∷ Primitive → Array Segment
straightOf primitive = case primitive of
  SegmentPrimitive segment → [ segment ]
  CornerPrimitive corner → bothOf (cornerSegments corner)
  PolylinePrimitive path → polylineSegments path
  LabelPrimitive _ → []
  CurvePrimitive _ → []
  where
  bothOf parts = [ parts.first, parts.second ]

-- | An arm and its reflection share a start when opening, or an end
-- | when closing. Tucking preserves the reflection.
forkArm ∷ Array Segment → Segment → Boolean
forkArm rising descending = strokePattern descending.stroke == Solid
  && Array.any opposite rising
  where
  opposite other = other.stroke == descending.stroke &&
    ( reflected other.to other.from descending.to descending.from
        || reflected other.from other.to descending.from descending.to
    )
  reflected apex end otherApex otherEnd = apex == otherApex
    && xOf end == xOf otherEnd
    && yOf end + yOf otherEnd == yOf apex + yOf apex

risesRight ∷ Segment → Boolean
risesRight segment = xOf segment.to > xOf segment.from
  && yOf segment.to < yOf segment.from

-- | The segments found so far, with each of the slants that starts where
-- | a segment of the frontier ends, then on from those. Each round goes
-- | deeper, so the search ends; a loop in tail position.
slantsOnFrom ∷ Array Segment → Array Segment → Array Segment → Array Segment
slantsOnFrom slants found frontier =
  if Array.null next then found
  else slantsOnFrom slants grown next
  where
  grown = found <> next
  ends = map _.to frontier
  next = Array.filter runsOn slants
  runsOn segment = Array.elem segment.from ends
    && not (Array.elem segment found)

-- | Whether the stroke starts on the line at the height given.
startsAt ∷ BigInt → Segment → Boolean
startsAt height segment = yOf segment.from == height

-- | Whether the stroke goes down and right along the modifier slope.
runsDown ∷ Segment → Boolean
runsDown segment = run.x > zero
  && run.x * BigInt.fromInt modifierDimensions.fall == run.y * BigInt.fromInt
    modifierDimensions.run
  where
  run =
    { x: xOf segment.to - xOf segment.from
    , y: yOf segment.to - yOf segment.from
    }

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
