-- | A line of slots: the first part, then each later one behind its
-- | divider, joined by Kennedy's fit and merge ("Drawing Trees", Journal
-- | of Functional Programming 6(3), 1996), as the clause's baseline is
-- | (T03) and as each conjunct's line of a fork is (P2-T04 ruling 6). Each
-- | divider is placed at the least offset at which it starts the slot gap
-- | after everything before it ends, in every band both occupy, and no
-- | earlier than the last of the words and attachments before it; then
-- | the next part, its first word or attachment no earlier than the
-- | divider. The line itself is drawn by whoever holds it, from the
-- | line's left end to its right, except across its gaps: between the
-- | apexes of a fork that opens and closes again (`Features.Layout.Fork`).
module Features.Layout.Line
  ( Measured
  , Gap
  , MeasurePart
  , lineOf
  , linePieces
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Foldable (foldl)
import Data.FoldableWithIndex (foldWithIndexM)
import Domain.Diagram (Continuation, Divider(..), Part, Role)
import Domain.Extent (extentOf)
import Domain.Fragment (Anchors, Fragment, overlayAll, placement, shift)
import Domain.Geometry (Point(..), Units, fromInt, negateUnits)
import Domain.Primitive (segmentBounds)
import Domain.Primitive (Primitive(..)) as Primitive
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.StrokePolygon (uprightPolygon)
import Features.Layout.Style (Style, settingsOf, strokeFor)

-- | A part measured on its line: its fragment, and the stretches of the
-- | line, from one x to a greater, that are not drawn.
type Measured = { fragment ∷ Fragment, gaps ∷ Array Gap }

type Gap = { from ∷ Units, to ∷ Units }

-- | How a part is measured, given its place along the line from 0, its
-- | line's left end at the origin.
type MeasurePart = Int → Part → Either LayoutFailure Measured

-- | The line's parts side by side and the dividers between them, or the
-- | first failure in the line's order.
lineOf
  ∷ Style
  → MeasurePart
  → Part
  → Array Continuation
  → Either LayoutFailure Measured
lineOf style measure first rest = do
  measuredFirst ← measure 0 first
  foldWithIndexM appendAt measuredFirst rest
  where
  appendAt index = appendPart style (measure (index + 1))

-- | The line from the left end to the right, less its gaps, in order,
-- | each gap clipped to the line's ends; a piece of no length is not
-- | drawn, unless the line is one point.
linePieces ∷ Units → Units → Array Gap → Array Gap
linePieces left right gaps =
  if Array.null pieces then whole else pieces
  where
  whole = [ { from: left, to: right } ]
  cut = foldl cutAt { from: left, pieces: [] } (Array.sortWith _.from gaps)
  cutAt so gap =
    { from: max so.from (min right gap.to)
    , pieces: Array.snoc so.pieces
        { from: so.from, to: max so.from (min right gap.from) }
    }
  pieces = Array.filter hasLength
    (Array.snoc cut.pieces { from: cut.from, to: right })
  hasLength piece = piece.from < piece.to

-- | The divider fitted after the line so far, then the next part fitted
-- | after both (`placedAfter`), its gaps moved with it.
appendPart
  ∷ Style
  → (Part → Either LayoutFailure Measured)
  → Measured
  → Continuation
  → Either LayoutFailure Measured
appendPart style measure soFar continuation =
  joined <$> measure continuation.slot
  where
  joined next = placedAfter style soFar continuation.divider next

-- | The divider fitted after the line so far, no earlier than the last of
-- | its words and attachments; then the next part fitted after both, its
-- | first word or attachment no earlier than the divider. Neither floor
-- | counts the empty padding of a stretch, which occupies no band.
placedAfter ∷ Style → Measured → Divider → Measured → Measured
placedAfter style soFar divider next =
  { fragment: overlayAll (joinedAnchors before.anchors part.anchors)
      (NonEmptyArray.cons' placed.fragment [ part ])
  , gaps: soFar.gaps <> map (movedGap distance) next.gaps
  }
  where
  before = soFar.fragment
  measured = next.fragment
  gap = (settingsOf style).slotGap
  placed = dividerAfter style before divider
  slotFloor = placed.at <> negateUnits (xOf measured.anchors.marked.first)
  distance = placement gap slotFloor placed.fragment measured
  part = shift distance measured

-- | The divider fitted after the line so far, no earlier than the last of
-- | its words and attachments: where it stands, and the line with it.
dividerAfter
  ∷ Style → Fragment → Divider → { at ∷ Units, fragment ∷ Fragment }
dividerAfter style before divider =
  { at: dividerAt
  , fragment: overlayAll before.anchors
      (NonEmptyArray.cons' before [ shift dividerAt standing ])
  }
  where
  standing = dividerFragment style divider
  dividerFloor = xOf before.anchors.marked.last
  dividerAt = placement (settingsOf style).slotGap dividerFloor before standing

-- | The gap moved along the line.
movedGap ∷ Units → Gap → Gap
movedGap distance gap = { from: gap.from <> distance, to: gap.to <> distance }

-- | The anchors of the line so far and of the part placed after it: from
-- | the first's left end to the second's right end.
joinedAnchors ∷ Anchors → Anchors → Anchors
joinedAnchors before after =
  { left: before.left
  , right: after.right
  , attachments: before.attachments <> after.attachments
  , marked: { first: before.marked.first, last: after.marked.last }
  }

-- | A divider standing at the origin: the subject–predicate divider
-- | crosses the line, rising and descending; the direct-object divider
-- | rises from it and does not descend (notation reference 2.2, 2.3).
dividerFragment ∷ Style → Divider → Fragment
dividerFragment style divider = case divider of
  SubjectPredicate role → upright role subjectTop settings.subjectDividerDrop
  DirectObject role → upright role (fromInt 0) objectTop
  where
  settings = settingsOf style
  subjectTop = negateUnits settings.subjectDividerRise
  objectTop = negateUnits settings.objectDividerRise
  upright role fromY toY = uprightFragment style role fromY toY

uprightFragment ∷ Style → Role → Units → Units → Fragment
uprightFragment style role fromY toY =
  { bounds: segmentBounds segment
  , anchors:
      { left: origin
      , right: origin
      , attachments: []
      , marked: { first: origin, last: origin }
      }
  , primitives: [ Primitive.SegmentPrimitive segment ]
  , shapes: [ polygon ]
  , extent: extentOf (settingsOf style).bandHeight polygon
  , junctions: []
  }
  where
  polygon = uprightPolygon segment
  segment =
    { from: Point { x: fromInt 0, y: fromY }
    , to: Point { x: fromInt 0, y: toY }
    , stroke: strokeFor style role
    }
  origin = Point { x: fromInt 0, y: fromInt 0 }

xOf ∷ Point → Units
xOf (Point point) = point.x
