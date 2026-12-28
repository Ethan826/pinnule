-- | What a drawing of a forced analysis shows of the features the
-- | generator forces into it (`Test.CoordinatedForcedGenerators`; G4b),
-- | read from the crossings layout records,
-- | so that a generator that stopped forcing one is seen to fail: three
-- | dashed lines (the subject's group, the group in its first phrase's
-- | object, the verb's group), a recorded "yet", a word ending in "g",
-- | and the subject's group's size. And the four overlaps an oracle must
-- | report, each planted on its own beside a recorded conjunction: a
-- | second label over it, a slant through it, a word across its dashed
-- | line, and a stroke across that line.
module Test.CoordinatedForced
  ( Features
  , featuresOf
  , plantings
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import Data.String (Pattern(..), stripSuffix)
import Domain.Fragment (Crossing)
import Domain.Geometry (Offset(..), Point, displace, fromInt)
import Domain.Primitive (Label, Primitive(..), Segment, rightward)
import Features.Layout (Crossed)
import Test.CoordinatedForcedGenerators (descendingJoiner)
import Test.DrawingShapes (labelOf)

-- | The features a forced drawing shows.
type Features =
  { lines ∷ Int
  , descendingJoiner ∷ Boolean
  , descendingWord ∷ Boolean
  , subjectGroup ∷ Int
  }

-- | The features the drawing shows: how many dashed lines it records,
-- | whether one records "yet", whether a word ends in "g", and how many
-- | conjuncts the subject's own group has. That group is the one whose
-- | first conjunction is "yet": the generator writes "yet" nowhere else,
-- | since its words have no "t", and the group in the first phrase's
-- | object, which layout records first, has two conjuncts always.
featuresOf ∷ Crossed → Features
featuresOf checked =
  { lines: Array.length checked.crossings
  , descendingJoiner: Array.any (Array.elem descendingJoiner) joinerTexts
  , descendingWord: Array.any endsInG labels
  , subjectGroup: maybe 0 conjunctsOf subjects
  }
  where
  joinerTexts = map (map _.text <<< _.labels) checked.crossings
  subjects = Array.find startsWithYet checked.crossings
  startsWithYet crossing =
    map _.text (Array.head crossing.labels) == Just descendingJoiner
  labels = Array.mapMaybe labelOf checked.drawing.primitives
  endsInG label = stripSuffix (Pattern "g") label.text /= Nothing
  conjunctsOf crossing = Array.length crossing.labels + 1

-- | Each overlap planted beside the first recorded conjunction, named, or
-- | nothing if no conjunction is recorded.
plantings ∷ Crossed → Array { name ∷ String, planted ∷ Crossed }
plantings checked = maybe [] plantedBeside first
  where
  first = do
    crossing ← Array.head checked.crossings
    label ← Array.head crossing.labels
    pure { crossing, label }
  plantedBeside { crossing, label } =
    [ { name: "a second label over it"
      , planted: with [ LabelPrimitive (movedLabel label) ]
      }
    , { name: "a slant through it"
      , planted: with [ SegmentPrimitive (slantThrough crossing label) ]
      }
    , { name: "a word across its line"
      , planted: with [ LabelPrimitive (wordAcross crossing label) ]
      }
    , { name: "a stroke across its line"
      , planted: with [ SegmentPrimitive (strokeAcross crossing) ]
      }
    ]
  with extra = checked
    { drawing = checked.drawing
        { primitives = checked.drawing.primitives <> extra }
    }

-- | The label one unit to the right.
movedLabel ∷ Label → Label
movedLabel label = label { start = by 1 0 label.start }

-- | Ten steps along (33, 56) through the label's middle.
slantThrough ∷ Crossing → Label → Segment
slantThrough crossing label =
  { from: by 300 (-900) label.start
  , to: by 630 (-340) label.start
  , stroke: crossing.line.stroke
  }

-- | A level word "w" standing 200 below the line's start, its letters
-- | across the line.
wordAcross ∷ Crossing → Label → Label
wordAcross crossing label =
  { text: "w"
  , start: by 100 200 crossing.line.from
  , fontSize: label.fontSize
  , direction: rightward
  }

-- | An upright stroke through the line 200 past its start.
strokeAcross ∷ Crossing → Segment
strokeAcross crossing =
  { from: by 200 (-500) crossing.line.from
  , to: by 200 500 crossing.line.from
  , stroke: crossing.line.stroke
  }

by ∷ Int → Int → Point → Point
by x y point = displace point (Offset { x: fromInt x, y: fromInt y })
