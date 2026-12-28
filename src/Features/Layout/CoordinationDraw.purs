-- | What joined modifiers draw once their conjuncts are placed
-- | (`Features.Layout.Coordination`; G4b step 6): each conjunct before
-- | the last with its slant from the line down to where it hangs, the
-- | last as it hangs from the line, its slant one stroke through the
-- | dashed line; one dashed line at its depth from the first slant to the
-- | last; and each gap's conjunction standing on it, its left clearance
-- | and half the room its gap leaves from the left slant
-- | (`Features.Layout.CoordinationGaps`). The dashed line ends where it
-- | meets the first and the last slant's center line, to the nearer whole
-- | unit outward. It is recorded with the strokes of its own conjuncts'
-- | slants, the only strokes it may cross, the last one's as one stroke,
-- | and with the conjunctions standing on it (`Domain.Fragment`,
-- | `Crossing`). A last conjunct whose own word has a modifier is drawn
-- | as the others are (owner's ruling R13).
module Features.Layout.CoordinationDraw
  ( Placement
  , Frame
  , drawnCoordination
  ) where

import Prelude

import Domain.Slope (modifierDimensions)

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Tuple (Tuple(..))
import Domain.Diagram (Role)
import Domain.Extent (extentOf)
import Domain.Fragment (Anchors, Fragment, unconnected)
import Domain.Geometry
  ( Offset(..)
  , Point
  , Units
  , displace
  , divideRoundingDown
  , divideRoundingUp
  , negateUnits
  , times
  )
import Domain.Primitive
  ( Label
  , Primitive(..)
  , Segment
  , rightward
  , segmentBounds
  )
import Features.Layout.CoordinationGaps (Gap)
import Features.Layout.CoordinationHanging (splitRows)
import Features.Layout.CoordinationSpacing
  ( Margins
  , hangingSteps
  , labelBaseline
  , labelOffset
  , lineDepth
  )
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Hanging (Hanging)
import Features.Layout.LineShapes (straightOf)
import Features.Layout.Reserved (overlayClear)
import Features.Layout.Slant (lineFragment)
import Features.Layout.StrokePolygon (levelPolygon)
import Features.Layout.Style (Style, settingsOf, strokeFor)
import Features.Layout.TextBox
  ( TextSize
  , levelTextBox
  , levelTextPolygon
  )

-- | A conjunct placed: how far right of the first it hangs, and its
-- | fragment moved there.
type Placement = { offset ∷ Units, fragment ∷ Fragment }

-- | Where the coordination hangs, its margins, the role of its dashed
-- | line, and whether its last conjunct hangs below that line as the
-- | others do (owner's ruling R13).
type Frame =
  { hanging ∷ Hanging
  , margins ∷ Margins
  , joinerRole ∷ Role
  , lastBelow ∷ Boolean
  }

-- | A gap's label where it stands, with its size.
type PlacedLabel = { label ∷ Label, size ∷ TextSize }

-- | Each conjunct after its slant from the line, then the dashed line,
-- | then the labels; refused if a shape of one meets a ray of another,
-- | since a phrase among them is lowered down its slant, where u stays
-- | as it was (P3-T02a ruling 3, `Features.Layout.Reserved`).
drawnCoordination
  ∷ Style
  → Frame
  → Array Gap
  → NonEmptyArray Placement
  → Either LayoutFailure Fragment
drawnCoordination style frame gaps rows = overlayClear style
  "a conjunct lowered among the conjuncts"
  anchors
  ( NonEmptyArray.appendArray
      (NonEmptyArray.snoc' conjunctFragments dashed)
      labels
  )
  where
  anchors = anchorsOf frame.hanging rows
  { below, fromLine } = splitRows frame.lastBelow rows
  withUpper row =
    [ lineFragment style anchors (upperSlant style frame row), row.fragment ]
  conjunctFragments = (below >>= withUpper) <> map _.fragment fromLine
  crossed = (below >>= conjunctSlants style frame)
    <> (fromLine >>= slantFromLine frame)
  dashed = crossingFragment style anchors (dashedLine style frame rows)
    { slants: crossed, labels: map _.label placed }
  placed = Array.zipWith (gapLabel style frame) gaps
    (Array.zip (NonEmptyArray.init rows) (NonEmptyArray.tail rows))
  labels = map (labelFragment style anchors) placed

-- | Each slant's attachment on the line: the first is the coordination's.
anchorsOf ∷ Hanging → NonEmptyArray Placement → Anchors
anchorsOf hanging rows =
  { left: NonEmptyArray.head points
  , right: NonEmptyArray.last points
  , attachments: NonEmptyArray.toArray points
  , marked:
      { first: NonEmptyArray.head points, last: NonEmptyArray.last points }
  }
  where
  points = map (alongLine hanging <<< _.offset) rows

-- | A conjunct's slant from the line to where the conjunct hangs, in the
-- | role the coordination hangs in.
upperSlant ∷ Style → Frame → Placement → Segment
upperSlant style frame row =
  { from, to: displace from (stepsDown steps), stroke }
  where
  from = alongLine frame.hanging row.offset
  steps = hangingSteps frame.margins
  stroke = strokeFor style frame.hanging.role

-- | The stretches of a conjunct's slant the dashed line may cross: its
-- | slant from the line, and the stroke the conjunct draws on from where
-- | it hangs.
conjunctSlants ∷ Style → Frame → Placement → Array Segment
conjunctSlants style frame row =
  Array.cons upper (startingAt upper.to row.fragment)
  where
  upper = upperSlant style frame row

-- | A conjunct's slant from the line, one stroke through the dashed line.
slantFromLine ∷ Frame → Placement → Array Segment
slantFromLine frame row = startingAt (alongLine frame.hanging row.offset)
  row.fragment

-- | The dashed line drawn, recorded with the slants it may cross, its
-- | own conjuncts' alone, and the labels standing on it
-- | (`Domain.Fragment`, `crossings`; review round 3, F4).
crossingFragment
  ∷ Style
  → Anchors
  → Segment
  → { slants ∷ Array Segment, labels ∷ Array Label }
  → Fragment
crossingFragment style anchors line { slants, labels } =
  (levelFragment style anchors line)
    { crossings = [ { line, slants, labels } ] }

-- | Each straight stroke the fragment draws from the point: where a
-- | conjunct hangs, its own slant, or the slant of its corner.
startingAt ∷ Point → Fragment → Array Segment
startingAt point fragment =
  Array.filter startsThere (Array.concatMap straightOf fragment.primitives)
  where
  startsThere segment = segment.from == point

-- | The dashed line from the first slant to the last at its depth.
dashedLine ∷ Style → Frame → NonEmptyArray Placement → Segment
dashedLine style frame rows =
  { from: atDepth (NonEmptyArray.head rows).offset across
  , to: atDepth (NonEmptyArray.last rows).offset acrossUp
  , stroke: strokeFor style frame.joinerRole
  }
  where
  depth = lineDepth frame.margins
  across = divideRoundingDown (times modifierDimensions.run depth)
    modifierDimensions.fall
  acrossUp = divideRoundingUp (times modifierDimensions.run depth)
    modifierDimensions.fall
  atDepth offset run = displace (alongLine frame.hanging offset)
    (Offset { x: run, y: depth })

-- | The label of the gap between two rows, on the labels' baseline,
-- | where its gap's width puts it.
gapLabel ∷ Style → Frame → Gap → Tuple Placement Placement → PlacedLabel
gapLabel style frame gap (Tuple left right) =
  { label:
      { text: gap.text
      , start
      , fontSize: (settingsOf style).fontSize
      , direction: rightward
      }
  , size: gap.size
  }
  where
  width = right.offset <> negateUnits left.offset
  offset = labelOffset gap.clearances width gap.size.advance
  start = displace (alongLine frame.hanging left.offset)
    (Offset { x: offset, y: labelBaseline frame.margins })

-- | A level label at its start, with its exact box.
labelFragment ∷ Style → Anchors → PlacedLabel → Fragment
labelFragment style anchors { label, size } = unconnected
  { bounds: levelTextBox size label.start
  , anchors
  , primitives: [ LabelPrimitive label ]
  , shapes: [ polygon ]
  , extent: extentOf (settingsOf style).bandHeight polygon
  , junctions: []
  , crossings: []
  }
  where
  polygon = levelTextPolygon size label.start

-- | A level stroke, with its exact rectangle.
levelFragment ∷ Style → Anchors → Segment → Fragment
levelFragment style anchors segment = unconnected
  { bounds: segmentBounds segment
  , anchors
  , primitives: [ SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: extentOf (settingsOf style).bandHeight polygon
  , junctions: []
  , crossings: []
  }
  where
  polygon = levelPolygon segment

-- | The point on the line the offset right of the coordination's
-- | attachment.
alongLine ∷ Hanging → Units → Point
alongLine hanging offset =
  displace hanging.attachment (Offset { x: offset, y: mempty })

-- | `steps` steps along the slant.
stepsDown ∷ Units → Offset
stepsDown steps = Offset
  { x: times modifierDimensions.run steps
  , y: times modifierDimensions.fall steps
  }
