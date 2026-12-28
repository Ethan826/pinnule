-- | How a line makes a phrase hanging from its part's slot ready to hang
-- | again and again, as the slot itself would hang it, so that it can be
-- | passed under what follows it (G4d, `Features.Layout.UnderLine`): at
-- | the branch's own share of the steps, under the slot's words, its
-- | lowering joined with the floor of its clause's port as the slot joins
-- | it (`Features.Layout.PortFloor`).
module Features.Layout.BranchReady (phraseReady) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Domain.Diagram (Branch(..), Part(..), PhraseBranch, Role, Slot)
import Domain.Diagram.Appositive (slotBranches)
import Domain.Geometry (Point)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Leg (Support(..))
import Features.Layout.LineMeasure (Ready, WordStart(..))
import Features.Layout.Lowering (Lowering)
import Features.Layout.Phrase (Measures, readyPhrase)
import Features.Layout.PortFloor (portBelow)
import Features.Layout.Precision (branchPrecisions, precisionAt)
import Features.Layout.Within (Within, atPrecision)

-- | The phrase at the index among the part's slot's branches, made
-- | ready attached at the point, measured as the function given measures
-- | a phrase; nothing for any other branch, or a fork.
phraseReady
  ∷ (Within → Maybe Lowering → Measures)
  → Within
  → (Branch → Role)
  → Part
  → Int
  → Point
  → Maybe (Either LayoutFailure Ready)
phraseReady measuresOf within roleOf part index attachment = case part of
  Plain slot → branchReady slot
  Forked _ → Nothing
  where
  branchReady slot = Array.index slot.branches index >>= readyIn slot
  readyIn slot branch = case branch of
    Phrase phrase → Just (readyOf slot branch phrase)
    _ → Nothing
  readyOf slot branch phrase = portJoined within phrase <$> readyPhrase
    (measuresOf (branchWithin within slot index) Nothing)
    within.style
    { attachment, role: roleOf branch, support: UnderWords within.lineRole }
    phrase

-- | What the branch at the index is measured with, as the slot measures
-- | it (`Features.Layout.BranchSlot`), its word where it starts.
branchWithin ∷ Within → Slot → Int → Within
branchWithin within slot index = (atPrecision within precision)
  { wordStart = OrdinaryStart, lowered = [], lowering = Nothing }
  where
  precision = precisionAt
    (branchPrecisions within.precision (slotBranches slot))
    index

-- | The phrase hung as asked, joined with its clause's port floor.
portJoined ∷ Within → PhraseBranch → Ready → Ready
portJoined within phrase ready = ready
  { lowerable = ready.lowerable { hang = joinedHang } }
  where
  joinedHang lowering =
    ready.lowerable.hang (portBelow within.portRequest.floor phrase lowering)
