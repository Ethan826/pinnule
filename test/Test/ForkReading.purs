-- | A fork's parts read from a drawing's primitives alone, for the worked
-- | fork tests (`Test.Features.LayoutForks`): its outer lines turning
-- | into arms, its rising arms, its joiners, the dividers, and labels by
-- | their text.
module Test.ForkReading
  ( segmentsOf
  , cornersOf
  , labelsIn
  , labelNamed
  , closingArms
  , separateClosingArms
  , armsMeeting
  , closingTriangle
  , isPrintArm
  , upperOpeningCorners
  , risingSegments
  , crossingUprights
  , standingUprights
  , joinersOf
  , dashedLevels
  , levelSolid
  , armRuns
  , threeFour
  , xOf
  , yOf
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..))
import Domain.Geometry (Point(..), toBigInt)
import Domain.Primitive
  ( Corner
  , Drawing
  , Label
  , Pattern(..)
  , Primitive(..)
  , Segment
  , cornerSegments
  , polylineCorners
  , strokePattern
  , strokeWidth
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt

segmentsOf ∷ Drawing → Array Segment
segmentsOf drawing = Array.mapMaybe segmentOf drawing.primitives
  where
  segmentOf primitive = case primitive of
    SegmentPrimitive segment → Just segment
    _ → Nothing

cornersOf ∷ Drawing → Array Corner
cornersOf drawing = Array.concatMap corners drawing.primitives
  where
  corners primitive = case primitive of
    CornerPrimitive corner → [ corner ]
    PolylinePrimitive path → bothOf (polylineCorners path)
    _ → []
  bothOf path = [ path.first, path.second ]

labelsIn ∷ Drawing → Array Label
labelsIn drawing = Array.mapMaybe labelOf drawing.primitives
  where
  labelOf primitive = case primitive of
    LabelPrimitive label → Just label
    _ → Nothing

labelNamed ∷ String → Drawing → Maybe Label
labelNamed word drawing = Array.find named (labelsIn drawing)
  where
  named label = label.text == word

-- | The sides of a closing fork's frame. Each begins at the end of its
-- | tine, even when the drawn arm starts inside the heavier stroke.
closingArms ∷ Drawing → Array Segment
closingArms drawing = Array.mapMaybe fromTine (separateClosingArms drawing)
  <> Array.filter (armsMeeting cornerLines) turns
  where
  corners = map cornerSegments (cornersOf drawing)
  turns = map _.second corners
  cornerLines = map _.first corners <> turns
  fromTine arm = map (atEnd arm)
    (Array.find (joinsTine arm) (levelSolid drawing))
  atEnd arm line = arm { from = line.to }

-- | The drawn strokes of a closing pair with square caps.
separateClosingArms ∷ Drawing → Array Segment
separateClosingArms drawing = Array.filter (armsMeeting strokes) strokes
  where
  strokes = segmentsOf drawing

-- | The arm passes through the line's right end. Its square cap starts
-- | within the span and half-width of the stroke carrying that end.
joinsTine ∷ Segment → Segment → Boolean
joinsTine arm line =
  solid line && level line && start.x <= zero
    && xOf line.from <= xOf arm.from
    && along.x > zero
    && start.x * along.y == start.y * along.x
    && absolute start.y + absolute start.y <= toBigInt (strokeWidth line.stroke)
  where
  start = runOf line.to arm.from
  along = runOf line.to arm.to

-- | Check an arm's direction and tine and find its reflection in the apex.
armsMeeting ∷ Array Segment → Segment → Boolean
armsMeeting strokes arm = isPrintArm arm && hasTine arm
  && Array.any reflected strokes
  where
  hasTine candidate = Array.any (joinsTine candidate) strokes
  reflected other = solid other && arm.to == other.to
    && xOf arm.from == xOf other.from
    && yOf arm.from /= yOf other.from
    && yOf arm.from + yOf other.from == yOf arm.to + yOf arm.to
    && hasTine other

-- | Read an ordinary closing triangle from its dashed side and its arms.
closingTriangle ∷ Array Segment → Segment → Maybe Point
closingTriangle arms joiner = do
  upper ← Array.find ((_ == joiner.from) <<< _.from) arms
  lower ← Array.find ((_ == joiner.to) <<< _.from) arms
  if upper.to == lower.to then Just upper.to else Nothing

isPrintArm ∷ Segment → Boolean
isPrintArm arm = solid arm && run.x > zero && fall > zero
  && (run.x * big 21 == fall * big 20 || run.x * big 56 == fall * big 33)
  where
  run = runOf arm.from arm.to
  fall = absolute run.y
  big = BigInt.fromInt

-- | An opening fork's upper arm: rising from the apex to its line.
upperOpeningCorners ∷ Drawing → Array Corner
upperOpeningCorners drawing = Array.filter rising (cornersOf drawing)
  where
  rising corner = yOf corner.corner < yOf corner.from

-- | Separate rising strokes of forks that also open.
risingSegments ∷ Drawing → Array Segment
risingSegments drawing = Array.filter rising (segmentsOf drawing)
  where
  rising segment = solid segment && yOf segment.to < yOf segment.from
    && xOf segment.to > xOf segment.from
    && threeFour (runOf segment.from segment.to)

-- | Solid uprights crossing y = 0: subject dividers.
crossingUprights ∷ Drawing → Array Segment
crossingUprights drawing = Array.filter crossing (segmentsOf drawing)
  where
  crossing segment = solid segment && upright segment
    && yOf segment.from < zero
    && yOf segment.to > zero

-- | Solid uprights standing on y = 0: object dividers.
standingUprights ∷ Drawing → Array Segment
standingUprights drawing = Array.filter standing (segmentsOf drawing)
  where
  standing segment = solid segment && upright segment
    && yOf segment.from == zero
    && yOf segment.to < zero

joinersOf ∷ Drawing → Array Segment
joinersOf drawing = Array.filter dashedUpright (segmentsOf drawing)
  where
  dashedUpright segment = not (solid segment) && upright segment

dashedLevels ∷ Drawing → Array Segment
dashedLevels drawing = Array.filter dashedLevel (segmentsOf drawing)
  where
  dashedLevel segment = not (solid segment) && level segment

levelSolid ∷ Drawing → Array Segment
levelSolid drawing = Array.filter levelLine (segmentsOf drawing)
  where
  levelLine segment = solid segment && level segment

-- | The run of every arm: each corner's slanted stroke, and each rising
-- | segment.
armRuns ∷ Drawing → Array { x ∷ BigInt, y ∷ BigInt }
armRuns drawing = map cornerRun (cornersOf drawing)
  <> map segmentRun (risingSegments drawing)
  where
  cornerRun corner =
    if yOf corner.from == yOf corner.corner then runOf corner.corner corner.to
    else runOf corner.from corner.corner
  segmentRun segment = runOf segment.from segment.to

-- | Whether a run is a multiple of (3, ±4).
threeFour ∷ { x ∷ BigInt, y ∷ BigInt } → Boolean
threeFour run = absolute run.x * BigInt.fromInt 4
  == absolute run.y * BigInt.fromInt 3

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y

runOf ∷ Point → Point → { x ∷ BigInt, y ∷ BigInt }
runOf from to = { x: xOf to - xOf from, y: yOf to - yOf from }

absolute ∷ BigInt → BigInt
absolute value = if value < zero then negate value else value

solid ∷ Segment → Boolean
solid segment = strokePattern segment.stroke == Solid

upright ∷ Segment → Boolean
upright segment = xOf segment.from == xOf segment.to

level ∷ Segment → Boolean
level segment = yOf segment.from == yOf segment.to
