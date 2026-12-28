-- | Measure a slot with the recursive branch and clause measurements
-- | supplied by `Features.Layout.Branch`, at its own precision and role.
module Features.Layout.BranchSlot
  ( SlotMeasure
  , SlotRecursion
  , slotAt
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Domain.Diagram (Baseline, Branch, Role, Slot)
import Domain.Diagram.Appositive (slotBranches)
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Point(..), Units)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.LineMeasure (WordStart(..))
import Features.Layout.Precision (branchPrecisions, precisionAt)
import Features.Layout.Slot (SlotBranches, SlotParts)
import Features.Layout.Style (Style)
import Features.Layout.Within (Within, atPrecision)

-- | Measure a slot at its line's height, with the supplied branches.
type SlotMeasure =
  SlotBranches → Style → Units → Slot → Either LayoutFailure SlotParts

-- | The recursive measurements needed for a slot's attachments.
type SlotRecursion =
  { branchAt ∷
      Within → (Branch → Role) → Point → Branch → Either LayoutFailure Fragment
  , relativeClauseAt ∷ Style → Baseline → Either LayoutFailure Fragment
  }

-- | A slot measured at its line's height, then moved along x. Its last
-- | branch's word starts where the measuring asks (G4c), every other
-- | branch's as usual; each branch hangs as far down as asked (G4d).
slotAt
  ∷ SlotMeasure
  → SlotRecursion
  → Within
  → (Branch → Role)
  → Point
  → Slot
  → Either LayoutFailure SlotParts
slotAt measureSlot recursion within roleOf (Point point) slot =
  moved <$> measureSlot branches within.style point.y slot
  where
  precisions = branchPrecisions within.precision (slotBranches slot)
  measure attachment index =
    recursion.branchAt (startingAt index (precisionAt precisions index))
      roleOf
      attachment
  startingAt index precision = (atPrecision within precision)
    { wordStart = startOf index
    , lowered = []
    , lowering = join (Array.index within.lowered index)
    }
  startOf index
    | index == Array.length slot.branches - 1 = within.wordStart
    | otherwise = OrdinaryStart
  branches =
    { measure
    , roleOf
    , lineRole: within.lineRole
    , clause: recursion.relativeClauseAt within.style
    }
  moved parts =
    { fragment: shift point.x parts.fragment
    , words: shift point.x parts.words
    , branches: map (shift point.x) parts.branches
    }
