-- | Where branches attach along a stretch of line, and each moved there
-- | (P2-T02 ruling 5, P2-T03 ruling 5): a slot's under its words, and a
-- | fork's shared modifiers under its merged segment (P2-T04 ruling 4).
-- | The first attaches at the padding. While no branch so far reaches
-- | below and aside, each next one attaches `attachmentSpacing` after the
-- | one before, as in Phase 1. From the first slant with dependents or
-- | the first phrase on, each attaches at the larger of that and
-- | Kennedy's fit of its whole extent after the merged extent of the
-- | branches before it, an em / 16 apart, the hair text keeps from a
-- | stroke (T04b ruling 1). A stretch with none of them merges and fits no
-- | extent at all (review round 3, F3). The spacing is that of the role
-- | each branch is drawn in. A coordination of modifiers is placed as one
-- | branch, and each of its later slants counts as attached after it
-- | (P2-T04b ruling 4).
module Features.Layout.Attachments
  ( Placed
  , placedBranches
  ) where

import Prelude

import Data.Array as Array
import Data.FoldableWithIndex (foldlWithIndex)
import Data.Maybe (fromMaybe, maybe)
import Data.Tuple (Tuple(..), fst)
import Domain.Diagram (Branch(..), Role)
import Domain.Extent (Extent, fit, merge, noExtent)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Point(..), Units, fromInt)
import Features.Layout.Hanging (hasDependents)
import Features.Layout.Slant (attachmentSpacing)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

-- | The branches placed so far: where each attaches, each moved there,
-- | their merged extent, and whether any reaches below and aside.
type Placed =
  { positions ∷ Array Units
  , fragments ∷ Array Fragment
  , extent ∷ Extent
  , nested ∷ Boolean
  }

-- | Each branch attached along the stretch and moved there.
placedBranches
  ∷ Style → (Branch → Role) → Array (Tuple Branch Fragment) → Placed
placedBranches style roleOf branches =
  foldlWithIndex (placeNext style roleOf slotNested) nothingPlaced branches
  where
  slotNested = Array.any (hasDependents <<< fst) branches
  nothingPlaced =
    { positions: [], fragments: [], extent: noExtent, nested: false }

-- | The next branch placed; its extent merged only in a stretch where
-- | some branch reaches below and aside, which alone fits extents.
placeNext
  ∷ Style
  → (Branch → Role)
  → Boolean
  → Int
  → Placed
  → Tuple Branch Fragment
  → Placed
placeNext style roleOf slotNested index placed (Tuple branch fragment) =
  { positions: placed.positions
      <> Array.cons position (laterSlants branch moved)
  , fragments: Array.snoc placed.fragments moved
  , extent: mergedExtent
  , nested
  }
  where
  nested = placed.nested || hasDependents branch
  position = positionOf style index placed nested (roleOf branch) fragment
  moved = shift position fragment
  mergedExtent
    | slotNested = merge placed.extent moved.extent
    | otherwise = placed.extent

-- | Where a coordination's slants after its first attach along the
-- | stretch, which the stretch must reach and the next branch follow
-- | (P2-T04b ruling 4); no other branch has any.
laterSlants ∷ Branch → Fragment → Array Units
laterSlants branch fragment = case branch of
  Coordination _ → map xOf (Array.drop 1 fragment.anchors.attachments)
  _ → []

-- | Where the branch, drawn in the role given, attaches: the padding for
-- | the first, otherwise the spacing after the one before, and once a
-- | branch that reaches below and aside has come no earlier than its fit,
-- | which only then is computed.
positionOf
  ∷ Style → Int → Placed → Boolean → Role → Fragment → Units
positionOf style index placed nested role fragment =
  if index == 0 then settings.wordPadding else afterPrevious
  where
  afterPrevious = if nested then fittedAfter spaced else spaced
  settings = settingsOf style
  previous = fromMaybe (fromInt 0) (Array.last placed.positions)
  spaced = previous <> attachmentSpacing style role
  fittedAfter least = maybe least (max least)
    (fit (sixteenthOfEm settings) placed.extent fragment.extent)

xOf ∷ Point → Units
xOf (Point point) = point.x
