-- | Layout: from a diagram to a drawing (T03, with R1 and R3). A
-- | bottom-up fold measures each slot as a fragment with its own origin
-- | (`Features.Layout.Slot`, `Features.Layout.Slant`): its bounds, its
-- | anchors, its primitives and its extent, the x-interval it occupies in
-- | each horizontal band of the style's band height, above and below the
-- | baseline (`Domain.Extent`).
-- |
-- | The clause joins the slots on one baseline by Kennedy's algorithm for
-- | extents ("Drawing Trees", Journal of Functional Programming 6(3),
-- | 1996): each divider, then each slot, is placed at the least offset at
-- | which it starts the slot gap after everything before it ends, in
-- | every band both occupy (Kennedy's fit), and the extents are then
-- | joined band by band (Kennedy's merge). So a subject's slants may run
-- | under the predicate's line when nothing of the predicate's is below
-- | there, and a divider stands as close after the previous slot's words
-- | as its own extent allows. Within a band the occupancy is a rectangle,
-- | as in Knuth's boxes and glue (The TeXbook, 1984, chapters 11 and 12):
-- | fixed glue that neither stretches nor shrinks.
module Features.Layout (layout) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Foldable (foldM)
import Data.Variant (Variant, expand)
import Domain.Diagram (Continuation, Diagram(..), Divider(..), Role)
import Domain.Extent (extentOf)
import Domain.Fragment (Anchors, Fragment, overlayAll, placement, shift)
import Domain.Geometry (Point(..), Units, fromInt, negateUnits)
import Domain.Primitive (Drawing, Primitive(..), segmentBounds)
import Domain.TextMetrics (MeasureErrors)
import Features.Layout.Branch (slotFragment)
import Features.Layout.Failure (LayoutFailure, PlacementErrors)
import Features.Layout.StrokePolygon (uprightPolygon)
import Features.Layout.Style (Style, settingsOf, strokeFor)

-- | The clause's slots side by side, the dividers in the gaps between
-- | them, and one baseline from the first slot's left end to the last
-- | slot's right end, drawn first; or the first failure in the clause's
-- | order: a word holding a character the font cannot measure, or a
-- | phrase whose adverb cannot be hung (`Features.Layout.Failure`).
layout
  ∷ ∀ r
  . Style
  → Diagram
  → Either (Variant (MeasureErrors (PlacementErrors r))) Drawing
layout style (ClauseDiagram baseline) =
  either (Left <<< expand) (Right <<< drawingOf style baseline.role) clause
  where
  clause = do
    first ← slotFragment style baseline.first
    foldM (appendSlot style) first baseline.rest

-- | The clause's fragment under one baseline of the role.
drawingOf ∷ Style → Role → Fragment → Drawing
drawingOf style role clause =
  { bounds: segmentBounds line <> clause.bounds
  , primitives: Array.cons (SegmentPrimitive line) clause.primitives
  }
  where
  line =
    { from: clause.anchors.left
    , to: clause.anchors.right
    , stroke: strokeFor style role
    }

-- | The divider fitted after the clause so far, no earlier than the last
-- | of its words and attachments; then the next slot fitted after both,
-- | its first word or attachment no earlier than the divider. Neither
-- | floor counts the empty padding of a stretch, which occupies no band.
appendSlot
  ∷ Style → Fragment → Continuation → Either LayoutFailure Fragment
appendSlot style soFar continuation =
  placedAfter style soFar continuation.divider
    <$> slotFragment style continuation.slot

placedAfter ∷ Style → Fragment → Divider → Fragment → Fragment
placedAfter style soFar divider measured =
  overlayAll (joinedAnchors soFar.anchors slot.anchors)
    (NonEmptyArray.cons' withDivider [ slot ])
  where
  gap = (settingsOf style).slotGap
  standing = dividerFragment style divider
  dividerFloor = xOf soFar.anchors.marked.last
  dividerAt = placement gap dividerFloor soFar standing
  withDivider = overlayAll soFar.anchors
    (NonEmptyArray.cons' soFar [ shift dividerAt standing ])
  slotFloor = dividerAt <> negateUnits (xOf measured.anchors.marked.first)
  slot = shift (placement gap slotFloor withDivider measured) measured

-- | The anchors of the clause so far and of the slot placed after it:
-- | from the first's left end to the second's right end.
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
  , primitives: [ SegmentPrimitive segment ]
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
