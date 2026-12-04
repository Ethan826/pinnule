-- | The shapes the descender clearance reads off a line (P2-T04d ruling
-- | 3): each descender box of the words standing on it, as a rectangle in
-- | tenths from the baseline down, and each segment of each straight
-- | stroke hanging from it. A slant hangs from the line when it starts on
-- | it and runs down along a positive multiple of (3, 4); a stroke that
-- | starts where a hanging segment ends and runs on down along (3, 4) is
-- | a further segment of the same slant, as a coordination of modifiers
-- | carries each conjunct's slant on below its dotted line.
module Features.Layout.LineShapes
  ( boxPolygon
  , hangingSlants
  , modifierSlants
  ) where

import Prelude

import Data.Array as Array
import Domain.Extent (TenthPoint)
import Domain.Geometry (Point(..), Units, toBigInt)
import Domain.Primitive (Primitive(..), Segment, cornerSegments)
import Domain.TextMetrics (DescenderBox)
import Features.Layout.TextBox (slopeFall, slopeRun)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

tenthsPerUnit ∷ BigInt
tenthsPerUnit = BigInt.fromInt 10

-- | The polygon, in tenths, of a descender box of words whose baseline
-- | starts at the point given.
boxPolygon ∷ Point → DescenderBox → Array TenthPoint
boxPolygon (Point start) box =
  [ corner box.left zero
  , corner box.right zero
  , corner box.right (toBigInt box.depth)
  , corner box.left (toBigInt box.depth)
  ]
  where
  corner x y =
    { x: tenthsPerUnit * (toBigInt start.x + toBigInt x)
    , y: tenthsPerUnit * (toBigInt start.y + y)
    }

-- | Every segment of the slants among the primitives that hang from the
-- | line at the height given: each straight stroke, a corner's two
-- | included, that runs down along a positive multiple of (3, 4) from a
-- | point on the line, or from where such a segment ends.
hangingSlants ∷ Units → Array Primitive → Array Segment
hangingSlants = modifierSlants []

-- | As `hangingSlants`, less each slant that leaves the line at one of
-- | the x given, where a fork's apex opens its arms, with every segment
-- | after it: an arm is no modifier's slant, and is never moved for a
-- | descender (P2-T04d, owner ruling R2).
modifierSlants ∷ Array Units → Units → Array Primitive → Array Segment
modifierSlants apexes height primitives = slantsOnFrom slants hanging hanging
  where
  slants = Array.filter runsDown (Array.concatMap straightOf primitives)
  hanging = Array.filter leavesTheLine slants
  leavesTheLine segment = startsAt (toBigInt height) segment
    && not (Array.elem (xOf segment.from) (map toBigInt apexes))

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

-- | A primitive's straight strokes: a segment, or a corner's two.
straightOf ∷ Primitive → Array Segment
straightOf primitive = case primitive of
  SegmentPrimitive segment → [ segment ]
  CornerPrimitive corner → bothOf (cornerSegments corner)
  LabelPrimitive _ → []
  CurvePrimitive _ → []
  where
  bothOf parts = [ parts.first, parts.second ]

-- | Whether the stroke starts on the line at the height given.
startsAt ∷ BigInt → Segment → Boolean
startsAt height segment = yOf segment.from == height

-- | Whether the stroke runs down along a positive multiple of (3, 4).
runsDown ∷ Segment → Boolean
runsDown segment = run.x > zero
  && run.x * BigInt.fromInt slopeFall == run.y * BigInt.fromInt slopeRun
  where
  run =
    { x: xOf segment.to - xOf segment.from
    , y: yOf segment.to - yOf segment.from
    }

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
