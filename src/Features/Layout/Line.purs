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
  , lineAt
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
import Features.Layout.LineDescenders (clearAcross)
import Features.Layout.StrokePolygon (uprightPolygon)
import Features.Layout.Style (Style, settingsOf, strokeFor)

-- | A part measured on its line: its fragment, and the stretches of the
-- | line, from one x to a greater, that are not drawn.
type Measured = { fragment ∷ Fragment, gaps ∷ Array Gap }

type Gap = { from ∷ Units, to ∷ Units }

-- | A divider and the height of the line it stands on.
type Standing = { divider ∷ Divider, height ∷ Units }

-- | How a part is measured, given its place along the line from 0, its
-- | line's left end at x = 0 on the line's height.
type MeasurePart = Int → Part → Either LayoutFailure Measured

-- | The line's parts side by side and the dividers between them, the
-- | line at y = 0, or the first failure in the line's order.
lineOf
  ∷ Style
  → MeasurePart
  → Part
  → Array Continuation
  → Either LayoutFailure Measured
lineOf style = lineAt style (fromInt 0)

-- | The line's parts side by side and the dividers between them, the
-- | line at the height given, where a fork that holds coordinated
-- | modifiers measures its conjuncts' lines (`Features.Layout.ForkPlaced`,
-- | P2-T04b review round 4, F2), or the first failure in the line's
-- | order.
lineAt
  ∷ Style
  → Units
  → MeasurePart
  → Part
  → Array Continuation
  → Either LayoutFailure Measured
lineAt style height measure first rest = do
  measuredFirst ← measure 0 first
  foldWithIndexM appendAt measuredFirst rest
  where
  appendAt index = appendPart style height (measure (index + 1))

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
  → Units
  → (Part → Either LayoutFailure Measured)
  → Measured
  → Continuation
  → Either LayoutFailure Measured
appendPart style height measure soFar continuation =
  measure continuation.slot >>= joined
  where
  joined next = placedAfter style soFar
    { divider: continuation.divider, height }
    next

-- | The divider fitted after the line so far, no earlier than the last of
-- | its words and attachments; then the next part fitted after both, its
-- | first word or attachment no earlier than the divider, and moved on
-- | until its slants and the line so far's clear each other's descenders
-- | (`Features.Layout.LineDescenders`). Neither floor counts the empty
-- | padding of a stretch, which occupies no band.
placedAfter
  ∷ Style → Measured → Standing → Measured → Either LayoutFailure Measured
placedAfter style soFar divider next = joinedAt <$> clearAcross style
  divider.height
  soFar
  next
  fitted
  where
  before = soFar.fragment
  measured = next.fragment
  gap = (settingsOf style).slotGap
  placed = dividerAfter style before divider
  slotFloor = placed.at <> negateUnits (xOf measured.anchors.marked.first)
  fitted = placement gap slotFloor placed.fragment measured
  joinedAt distance = joinedParts soFar placed.fragment
    { distance, part: shift distance measured, gaps: next.gaps }

-- | The line so far with its divider, then the part moved along it, its
-- | gaps moved with it.
joinedParts
  ∷ Measured
  → Fragment
  → { distance ∷ Units, part ∷ Fragment, gaps ∷ Array Gap }
  → Measured
joinedParts soFar withDivider next =
  { fragment: overlayAll
      (joinedAnchors soFar.fragment.anchors next.part.anchors)
      (NonEmptyArray.cons' withDivider [ next.part ])
  , gaps: soFar.gaps <> map (movedGap next.distance) next.gaps
  }

-- | The divider fitted after the line so far, no earlier than the last of
-- | its words and attachments: where it stands, and the line with it.
dividerAfter
  ∷ Style → Fragment → Standing → { at ∷ Units, fragment ∷ Fragment }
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

-- | A divider standing on the line at x = 0: the subject–predicate
-- | divider crosses the line, rising and descending; the direct-object
-- | divider rises from it and does not descend (notation reference 2.2,
-- | 2.3).
dividerFragment ∷ Style → Standing → Fragment
dividerFragment style standing = case standing.divider of
  SubjectPredicate role → upright role subjectTop settings.subjectDividerDrop
  DirectObject role → upright role (fromInt 0) objectTop
  where
  settings = settingsOf style
  subjectTop = negateUnits settings.subjectDividerRise
  objectTop = negateUnits settings.objectDividerRise
  upright role fromY toY = uprightFragment style role standing.height
    { from: fromY, to: toY }

-- | An upright stroke at x = 0 on the line at the height given, from and
-- | to the heights given from the line.
uprightFragment
  ∷ Style → Role → Units → { from ∷ Units, to ∷ Units } → Fragment
uprightFragment style role height ends =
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
  , crossings: []
  }
  where
  polygon = uprightPolygon segment
  segment =
    { from: Point { x: fromInt 0, y: height <> ends.from }
    , to: Point { x: fromInt 0, y: height <> ends.to }
    , stroke: strokeFor style role
    }
  origin = Point { x: fromInt 0, y: height }

xOf ∷ Point → Units
xOf (Point point) = point.x
