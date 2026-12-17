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
-- | (P2-T04b ruling 4). That position is each branch's floor: it attaches
-- | at the least whole position at or above it at which every slant it
-- | hangs from the line, a coordination's all moved together, keeps an
-- | em / 16 from the descenders of the words on the line
-- | (`Features.Layout.Descenders`, P2-T04d ruling 5); the next floor
-- | follows from where it then stands.
module Features.Layout.Attachments
  ( Placed
  , placedBranches
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldMap)
import Data.FoldableWithIndex (foldlWithIndex)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.Tuple (Tuple(..), fst)
import Domain.Diagram (Branch(..), Role)
import Domain.Extent (Extent, CornerPoint, fit, merge, noExtent)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Point(..), Units, fromInt)
import Domain.Reserve (fitClear)
import Domain.Shear (Ray, ShelfInterval)
import Features.Layout.Descenders (Clearance, clearShift)
import Features.Layout.Hanging (hasDependents)
import Features.Layout.Slant (spacingBetween)
import Features.Layout.Style (Style, settingsOf, sixteenthOfEm)

-- | The branches placed so far: where each attaches, each moved there,
-- | their merged extent, and whether any reaches below and aside.
type Placed =
  { positions ∷ Array Units
  , fragments ∷ Array Fragment
  , extent ∷ Extent
  , nested ∷ Boolean
  , lastRole ∷ Maybe Role
  }

-- | What placing each branch reads: the style, each branch's role, the
-- | descenders to clear, and whether any branch reaches below and aside.
type Placing =
  { style ∷ Style
  , roleOf ∷ Branch → Role
  , clearance ∷ Clearance
  , slotNested ∷ Boolean
  }

-- | Each branch attached along the stretch and moved there, its slants
-- | clear of the descenders the clearance names.
placedBranches
  ∷ Style
  → (Branch → Role)
  → Clearance
  → Array (Tuple Branch Fragment)
  → Placed
placedBranches style roleOf clearance branches =
  foldlWithIndex (placeNext placing) nothingPlaced branches
  where
  placing = { style, roleOf, clearance, slotNested }
  slotNested = Array.any (hasDependents <<< fst) branches
  nothingPlaced =
    { positions: []
    , fragments: []
    , extent: noExtent
    , nested: false
    , lastRole: Nothing
    }

-- | The next branch placed at the least position at or above its floor
-- | at which its slants clear the descenders (P2-T04d ruling 5), a
-- | coordination's slants all moving with it; its extent merged only in
-- | a stretch where some branch reaches below and aside, which alone
-- | fits extents.
placeNext ∷ Placing → Int → Placed → Tuple Branch Fragment → Placed
placeNext placing index placed (Tuple branch fragment) =
  { positions: placed.positions
      <> Array.cons position (laterSlants branch moved)
  , fragments: Array.snoc placed.fragments moved
  , extent: mergedExtent
  , nested
  , lastRole: Just role
  }
  where
  style = placing.style
  slotNested = placing.slotNested
  nested = placed.nested || hasDependents branch
  role = placing.roleOf branch
  floor = positionOf style index placed nested role
    fragment
  position = clearShift placing.clearance fragment.primitives floor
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
  if index == 0 then settings.wordPadding else clearOfReserved afterPrevious
  where
  afterPrevious = if nested then fittedAfter spaced else spaced
  settings = settingsOf style
  previous = fromMaybe (fromInt 0) (Array.last placed.positions)
  precedingRole = fromMaybe role placed.lastRole
  spaced = previous <> spacingBetween style precedingRole role
  fittedAfter least = maybe least (max least)
    (fit (sixteenthOfEm settings) placed.extent fragment.extent)
  clearOfReserved least = maybe least (max least)
    (fitClear (sixteenthOfEm settings) (reservedOf placed.fragments) fragment)

-- | The branches placed so far as one side of a fit of their rays and
-- | shelf alone, at every branch, whether or not extents are fitted
-- | (P3-T02a ruling 3): their shapes, rays and shelf, and no extent.
reservedOf
  ∷ Array Fragment
  → { extent ∷ Extent
    , shapes ∷ Array (Array CornerPoint)
    , rays ∷ Array Ray
    , shelf ∷ Array ShelfInterval
    }
reservedOf fragments =
  { extent: noExtent
  , shapes: foldMap _.shapes fragments
  , rays: foldMap _.rays fragments
  , shelf: foldMap _.shelf fragments
  }

xOf ∷ Point → Units
xOf (Point point) = point.x
