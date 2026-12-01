-- | A measured piece of a diagram with its own origin (T03 ruling 6): the
-- | box holding everything it draws, its anchors, its primitives, and its
-- | extent (`Domain.Extent`), what it occupies band by band. Fragments
-- | are moved only along the baseline and joined only by drawing them
-- | where they stand (`overlayAll`); `placement` finds where along the
-- | baseline the next one goes, by Kennedy's fit of their extents. There
-- | is no `Semigroup` instance: placement takes a gap and a floor.
module Domain.Fragment
  ( Anchors
  , Fragment
  , shift
  , overlayAll
  , placement
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldMap)
import Data.Maybe (maybe)
import Domain.Extent (Extent, fit, merge, shiftExtent)
import Domain.Geometry
  ( Box
  , Offset(..)
  , Point
  , Units
  , boxOf
  , displace
  , maxCorner
  , minCorner
  )
import Domain.Primitive (Label, Primitive(..), Segment)

-- | The ends of a fragment's stretch of baseline, the points where its
-- | branches attach, and the first and last of what stands on the line
-- | (`marked`: the ends of its words and its attachment points, never
-- | the empty padding of its stretch), in its own coordinates.
type Anchors =
  { left ∷ Point
  , right ∷ Point
  , attachments ∷ Array Point
  , marked ∷ { first ∷ Point, last ∷ Point }
  }

type Fragment =
  { bounds ∷ Box
  , anchors ∷ Anchors
  , primitives ∷ Array Primitive
  , extent ∷ Extent
  }

-- | The fragment moved along the baseline by a distance.
shift ∷ Units → Fragment → Fragment
shift distance fragment =
  { bounds: translatedBox offset fragment.bounds
  , anchors:
      { left: move fragment.anchors.left
      , right: move fragment.anchors.right
      , attachments: map move fragment.anchors.attachments
      , marked:
          { first: move fragment.anchors.marked.first
          , last: move fragment.anchors.marked.last
          }
      }
  , primitives: map (translatePrimitive offset) fragment.primitives
  , extent: shiftExtent distance fragment.extent
  }
  where
  offset = Offset { x: distance, y: mempty }
  move point = displace point offset

-- | The fragments drawn where they stand, in order, with the given
-- | anchors: the bounds of all of them, their primitives in turn, and
-- | their extents merged.
overlayAll ∷ Anchors → NonEmptyArray Fragment → Fragment
overlayAll anchors fragments =
  { bounds: NonEmptyArray.foldl1 append (map _.bounds fragments)
  , anchors
  , primitives: foldMap _.primitives fragments
  , extent: NonEmptyArray.foldl1 merge (map _.extent fragments)
  }

-- | How far along the baseline to move `next` so that, in every band it
-- | shares with `placed`, it starts at least `gap` after `placed` ends
-- | (Kennedy's fit), and never less than `floor`. The floor plays the
-- | part of Kennedy's zero: it keeps each item after the one before when
-- | they share no band. Layout takes it from `marked`, so empty padding,
-- | which occupies no band, never decides a placement.
placement ∷ Units → Units → Fragment → Fragment → Units
placement gap floor placed next = maybe floor (max floor)
  (fit gap placed.extent next.extent)

translatedBox ∷ Offset → Box → Box
translatedBox offset box =
  boxOf (displace (minCorner box) offset) (displace (maxCorner box) offset)

translatePrimitive ∷ Offset → Primitive → Primitive
translatePrimitive offset primitive = case primitive of
  SegmentPrimitive segment → SegmentPrimitive (translateSegment offset segment)
  LabelPrimitive label → LabelPrimitive (translateLabel offset label)

translateSegment ∷ Offset → Segment → Segment
translateSegment offset segment = segment
  { from = displace segment.from offset, to = displace segment.to offset }

translateLabel ∷ Offset → Label → Label
translateLabel offset label = label { start = displace label.start offset }
