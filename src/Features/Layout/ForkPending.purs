-- | Clauses still pending on the parts of a conjunct before its line is
-- | solved. An inner fork places its own conjuncts' clauses, leaving only
-- | clauses on its shared branches for the enclosing line.
module Features.Layout.ForkPending (conjunctsHoldClauses) where

import Prelude

import Data.Array as Array
import Data.Foldable (any)
import Data.Maybe (maybe)
import Domain.Diagram
  ( Branch(..)
  , Conjunct
  , CoordinationBranch
  , Fork
  , Part(..)
  , PhraseBranch
  , Slot
  )
import Domain.Diagram.Appositive (compoundOf, slotBranches)

conjunctsHoldClauses ∷ Fork → Boolean
conjunctsHoldClauses fork = conjunctHolds fork.first
  || any (conjunctHolds <<< _.conjunct) fork.rest

conjunctHolds ∷ Conjunct → Boolean
conjunctHolds conjunct = slotHolds conjunct.first
  || Array.any (partHolds <<< _.slot) conjunct.rest

partHolds ∷ Part → Boolean
partHolds part = case part of
  Plain slot → slotHolds slot
  Forked fork → anyHold fork.shared

slotHolds ∷ Slot → Boolean
slotHolds slot = not (Array.null slot.clauses)
  || anyHold (slotBranches slot)
  || maybe false (anyHold <<< _.shared) (compoundOf slot)

anyHold ∷ Array Branch → Boolean
anyHold branches = Array.any branchHolds branches

branchHolds ∷ Branch → Boolean
branchHolds branch = case branch of
  Slant slant → anyHold slant.dependents
  Phrase phrase → phraseHolds phrase
  Coordination coordination → coordinationHolds coordination

phraseHolds ∷ PhraseBranch → Boolean
phraseHolds phrase = partHolds phrase.object
  || anyHold phrase.dependents
  || anyHold phrase.phraseDependents

coordinationHolds ∷ CoordinationBranch → Boolean
coordinationHolds coordination = branchHolds coordination.first
  || any (branchHolds <<< _.branch) coordination.rest
