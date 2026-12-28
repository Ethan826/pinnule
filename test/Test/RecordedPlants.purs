-- | Faults planted in a drawing of two joined groups and in the records
-- | layout gives with it (`Test.Features.LayoutCoordinatedRecords`): a
-- | label drawn again, moved or recorded with the other group; a stroke
-- | across a dashed line; a slant hanging from it near a descender; a
-- | word whose descender reaches a conjunction; an exact copy of a dashed
-- | line; a line run on past its last slant; and a
-- | record that loses its last slant or hands it to the other group.
module Test.RecordedPlants
  ( plantedIn
  , replacedIn
  , moved
  , aUnit
  , still
  , unlabeled
  , unslanted
  , recordedOnSecond
  , strokeAcross
  , slantBeside
  , descenderOver
  , dashCopied
  , ranOn
  , handedOver
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Fragment (Crossing)
import Domain.Geometry (Offset(..), Point(..), Units, displace, fromInt)
import Domain.Primitive (Label, Pattern(..), Primitive(..), mkStroke)
import Features.Layout (Crossed)

aUnit ∷ Units
aUnit = fromInt 1

still ∷ Units
still = fromInt 0

-- | The drawing with the primitives given drawn last.
plantedWith ∷ Array Primitive → Crossed → Crossed
plantedWith extra laid = laid
  { drawing = laid.drawing
      { primitives = laid.drawing.primitives <> extra }
  }

plantedIn ∷ Crossed → Label → Crossed
plantedIn laid label = plantedWith [ LabelPrimitive label ] laid

-- | The drawing with the first label given drawn as the second instead,
-- | the records unchanged.
replacedIn ∷ Crossed → Label → Label → Crossed
replacedIn laid drawn instead = laid
  { drawing = laid.drawing
      { primitives = map swapped laid.drawing.primitives }
  }
  where
  swapped primitive
    | primitive == LabelPrimitive drawn = LabelPrimitive instead
    | otherwise = primitive

moved ∷ Units → Units → Label → Label
moved x y label = label { start = displace label.start (Offset { x, y }) }

unlabeled ∷ Crossing → Crossing
unlabeled crossing = crossing { labels = [] }

-- | The record without its last slant, so that no word stands on it.
unslanted ∷ Crossing → Crossing
unslanted crossing = crossing
  { slants = fromMaybe crossing.slants (Array.init crossing.slants) }

-- | The label planted, and recorded with the second group's line.
recordedOnSecond ∷ Label → Crossed → Crossed
recordedOnSecond label laid = (plantedIn laid label)
  { crossings = case laid.crossings of
      [ first, second ] → [ first, withLabel second ]
      other → other
  }
  where
  withLabel crossing = crossing { labels = crossing.labels <> [ label ] }

-- | A stroke planted upright through the label, across its dashed line.
strokeAcross ∷ Label → Crossed → Crossed
strokeAcross label laid = plantedWith (map upright stroke) laid
  where
  stroke = Array.take 1 (map _.line.stroke laid.crossings)
  through y = displace label.start (Offset { x: fromInt 480, y: fromInt y })
  upright width = SegmentPrimitive
    { from: through (-1500), to: through 1500, stroke: width }

-- | A slant 65 wide planted hanging from the dashed line that records the
-- | label, one step of (33, 56) long, its lower end 128 less the nearness
-- | given left of the label's start. Its stroke reaches 28 right of its
-- | center there, so it stands 100 - nearness left of the label's first
-- | descender box, and nearer than that on no other axis the descender
-- | check reads (`Test.OverlapMargin`).
slantBeside ∷ Int → Label → Crossed → Crossed
slantBeside nearness label laid =
  plantedWith (Array.fromFoldable (planted <$> width <*> lineY)) laid
  where
  width = mkStroke (fromInt 65) Solid
  lineY = map (lineYOf <<< _.line)
    (Array.find (Array.elem label <<< _.labels) laid.crossings)
  lineYOf line = case line.from of Point from → from.y
  Point start = label.start
  foot = start.x <> fromInt (nearness - 128)
  planted stroke y = SegmentPrimitive
    { from: Point { x: foot <> fromInt (-33), y }
    , to: Point { x: foot, y: y <> fromInt 56 }
    , stroke
    }

-- | A level word "g" standing above the label given, by the fixed metric
-- | at 1600 with a descent of 600 and "g" inked 700 down: its base lies
-- | 1120 + 700 less the overlap given above the label's, so that its "g"'s
-- | descender box reaches the overlap into the label's ink box, a tall
-- | letter high, while its own box ends 100 above that.
descenderOver ∷ Int → Label → Label
descenderOver overlap label =
  moved still (fromInt (overlap - 1820)) label { text = "g" }

-- | An exact copy of the first group's dashed line drawn last, recorded
-- | by nothing: the record answers the line drawn first.
dashCopied ∷ Crossed → Crossed
dashCopied laid = plantedWith (map copied (Array.take 1 laid.crossings)) laid
  where
  copied crossing = SegmentPrimitive crossing.line

-- | The second group's line run on 2000 past its last slant, in the
-- | drawing and in its record.
ranOn ∷ Crossed → Crossed
ranOn laid = laid
  { drawing = laid.drawing { primitives = map longer laid.drawing.primitives }
  , crossings = Array.modifyAt 1 recordLonger laid.crossings
      # fromMaybe laid.crossings
  }
  where
  first = map _.line (Array.index laid.crossings 1)
  runOn line = line { to = displace line.to past }
  past = Offset { x: fromInt 2000, y: still }
  longer primitive = case primitive of
    SegmentPrimitive segment | Just segment == first →
      SegmentPrimitive (runOn segment)
    other → other
  recordLonger crossing = crossing { line = runOn crossing.line }

-- | The second group's last slant recorded with the first group's line.
handedOver ∷ Crossed → Crossed
handedOver laid = laid { crossings = handed laid.crossings }
  where
  handed crossings = case crossings of
    [ first, second ] → fromMaybe crossings (moveLast first second)
    _ → crossings
  moveLast first second = do
    slant ← Array.last second.slants
    rest ← Array.init second.slants
    pure
      [ first { slants = first.slants <> [ slant ] }
      , second { slants = rest }
      ]
