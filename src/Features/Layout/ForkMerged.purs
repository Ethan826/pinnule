-- | A fork's merged segment, the stretch of line that stands for the
-- | whole compound (P2-T04 ruling 4), and the fork as a slot's parts
-- | (`Features.Layout.Fork`). The segment is as long as a slot's stretch
-- | with no words, the padding at each end and every attachment point
-- | between (T03 ruling 6), and the shared modifiers hang from it as from
-- | a slot (`Features.Layout.Attachments`).
module Features.Layout.ForkMerged
  ( Merged
  , mergedOf
  , partsOf
  , anchorsOf
  , firstMarked
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Foldable (foldl)
import Data.Maybe (maybe)
import Data.Tuple (Tuple(..))
import Domain.Diagram (Branch, Role)
import Domain.Extent (Extent, merge, noExtent)
import Domain.Fragment (Anchors, Fragment, overlayAll, unconnected)
import Domain.Geometry (Point(..), Units, boxOf, fromInt, times)
import Features.Layout.Attachments (placedBranches)
import Features.Layout.Slot (SlotParts)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

-- | The shared modifiers placed along the merged segment, where each
-- | attaches, their extent, and the segment's length.
type Merged =
  { fragments ∷ Array Fragment
  , positions ∷ Array Units
  , extent ∷ Extent
  , length ∷ Units
  }

-- | The shared modifiers along the merged segment, and its length: the
-- | padding at each end and every attachment point between. The segment
-- | carries no words, so no descender moves them (P2-T04d ruling 4).
mergedOf
  ∷ Style → (Branch → Role) → Array Branch → Array Fragment → Merged
mergedOf style roleOf branches hung =
  { fragments: placed.fragments
  , positions: placed.positions
  , extent: foldl merge noExtent (map _.extent placed.fragments)
  , length: max (times 2 padding)
      (maybe padding (_ <> padding) (Array.last placed.positions))
  }
  where
  padding = (settingsOf style).wordPadding
  placed = placedBranches style roleOf noWords
    (Array.zipWith Tuple branches hung)
  noWords =
    { height: fromInt 0, margin: sixteenthOfEm (settingsOf style), boxes: [] }

-- | The fork as a slot's parts: no words, the branches given, all drawn
-- | with the anchors, and the junction steps given, in the order the
-- | fork records them (`Features.Layout.Fork`).
partsOf ∷ Array Fragment → Anchors → Array Units → SlotParts
partsOf branches anchors junctions =
  { fragment: whole { junctions = junctions }, words: stretch, branches }
  where
  whole = overlayAll anchors (NonEmptyArray.cons' stretch branches)
  stretch = unconnected
    { bounds: boxOf anchors.left anchors.right
    , anchors
    , primitives: []
    , shapes: []
    , extent: noExtent
    , junctions: []
    , crossings: []
    }

-- | Anchors on y = 0 from the left x to the right, marking the first and
-- | last x given.
anchorsOf ∷ Units → Units → Units → Units → Anchors
anchorsOf left right first last =
  { left: onLine left
  , right: onLine right
  , attachments: []
  , marked: { first: onLine first, last: onLine last }
  }
  where
  onLine x = Point { x, y: fromInt 0 }

-- | The first of what stands on the merged segment: its first attachment,
-- | or the padding.
firstMarked ∷ Style → Merged → Units
firstMarked style shared = foldl min padding shared.positions
  where
  padding = (settingsOf style).wordPadding
