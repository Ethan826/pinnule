-- | A compound appositive's parts read from a drawing's primitives alone
-- | (P2-T05b rulings 3 and 4): its curves, its apexes, the line's level
-- | pieces at a height, and the attachment points of the slants and
-- | phrases hanging from given heights.
module Test.CompoundAppositiveReading
  ( Piece
  , curvesIn
  , openingApexAt
  , closingApexAt
  , levelPiecesAt
  , conjunctHeights
  , attachmentsAt
  , phraseCornerFrom
  , rightmostStrokeEnd
  , chordX
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (maximum)
import Data.Maybe (Maybe(..))
import Domain.Geometry (Units)
import Domain.Primitive
  ( Corner
  , Curve
  , Drawing
  , Primitive(..)
  , Segment
  , strokeWidth
  )
import JS.BigInt (BigInt)
import Test.ForkReading
  ( closingArms
  , cornersOf
  , segmentsOf
  , xOf
  , yOf
  )
import Test.OpeningForkReading (openingApexes, openingArms)

-- | A level stroke from one x to a greater.
type Piece = { from ∷ BigInt, to ∷ BigInt }

curvesIn ∷ Drawing → Array Curve
curvesIn drawing = Array.mapMaybe curveOf drawing.primitives
  where
  curveOf primitive = case primitive of
    CurvePrimitive curve → Just curve
    _ → Nothing

-- | The x of a curve's chord.
chordX ∷ Curve → BigInt
chordX curve = xOf curve.from

-- | The apex an opening fork's upper arm rises from, on the line at the
-- | height given.
openingApexAt ∷ BigInt → Drawing → Maybe BigInt
openingApexAt height drawing = xOf <$> Array.find atHeight
  (openingApexes drawing)
  where
  atHeight point = yOf point == height

-- | The apex of a both-sided appositive at the height given, read from
-- | its closing arms.
closingApexAt ∷ BigInt → Drawing → Maybe BigInt
closingApexAt height drawing = xOf <<< _.to <$> Array.find meeting
  (closingArms drawing)
  where
  meeting segment = yOf segment.to == height

-- | The level strokes on the line at the height given, each from its
-- | lesser x to its greater.
levelPiecesAt ∷ BigInt → Drawing → Array Piece
levelPiecesAt height drawing =
  map pieceOf (Array.filter onLine (segmentsOf drawing))
  where
  onLine segment = yOf segment.from == height && yOf segment.to == height
  pieceOf segment =
    { from: min (xOf segment.from) (xOf segment.to)
    , to: max (xOf segment.from) (xOf segment.to)
    }

-- | The heights of an opening fork's top and bottom conjunct lines, from
-- | its arms at the apex height given.
conjunctHeights ∷ BigInt → Drawing → Maybe { top ∷ BigInt, bottom ∷ BigInt }
conjunctHeights height drawing = ado
  top ← Array.head (Array.filter (_ < height) ends)
  bottom ← Array.head (Array.filter (_ > height) ends)
  in { top, bottom }
  where
  apex = openingApexAt height drawing
  fromApex corner = yOf corner.from == height
    && Just (xOf corner.from) == apex
  armFromApex arm = yOf arm.from == height && Just (xOf arm.from) == apex
  ends = map (yOf <<< _.to) (Array.filter armFromApex (openingArms drawing))
    <> map (yOf <<< _.corner) (Array.filter fromApex (cornersOf drawing))

-- | Where each slant of the width given and each phrase hangs from a line
-- | at one of the heights given, apart from a fork's arms leaving an apex
-- | there.
attachmentsAt
  ∷ Units → Array BigInt → Array BigInt → Drawing → Array BigInt
attachmentsAt width heights apexes drawing = map xOf
  ( map _.from (Array.filter slantFrom (segmentsOf drawing))
      <> map _.from (Array.filter phraseFrom (cornersOf drawing))
  )
  where
  onAHeight point = Array.elem (yOf point) heights
  arms = closingArms drawing
  slantFrom segment = onAHeight segment.from && slanted segment
    && strokeWidth segment.stroke == width
    && not (Array.elem segment arms)
    && not (Array.elem (xOf segment.from) apexes)
  phraseFrom corner = onAHeight corner.from
    && yOf corner.corner > yOf corner.from
    && not (Array.elem (xOf corner.from) apexes)
  slanted segment = xOf segment.to - xOf segment.from > zero
    && yOf segment.to - yOf segment.from > zero

-- | The corner of a phrase hanging from the line at the height given.
phraseCornerFrom ∷ BigInt → Drawing → Maybe Corner
phraseCornerFrom height drawing = Array.find hanging (cornersOf drawing)
  where
  hanging corner = yOf corner.from == height
    && yOf corner.corner > yOf corner.from

-- | The greatest x any straight stroke reaches.
rightmostStrokeEnd ∷ Drawing → Maybe BigInt
rightmostStrokeEnd drawing = maximum
  ( Array.concatMap segmentEnds (segmentsOf drawing)
      <> Array.concatMap cornerEnds (cornersOf drawing)
  )
  where
  segmentEnds (segment ∷ Segment) = [ xOf segment.from, xOf segment.to ]
  cornerEnds (corner ∷ Corner) =
    [ xOf corner.from, xOf corner.corner, xOf corner.to ]
