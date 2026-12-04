-- | Whether a part, a fork or a branch holds coordinated modifiers
-- | anywhere in it (P2-T04b review round 4, F2). A coordination of
-- | phrases chooses its depths by extents in bands fixed to the page
-- | (owner ruling R1), so it must be measured at the height it is drawn:
-- | a fork that holds one is measured with each conjunct's line where it
-- | is drawn (`Features.Layout.ForkHeights`), and a phrase's compound
-- | object that holds one is measured in place at each step its junction
-- | tries (`Features.Layout.ObjectMeasure`). A part that holds none is
-- | measured as before, so that every drawing with no coordinated
-- | modifier stays byte for byte the same (P2-T04b ruling 4).
module Features.Layout.InPlace
  ( partHolds
  , forkHolds
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (maybe)
import Domain.Diagram
  ( Branch(..)
  , Conjunct
  , Fork
  , Part(..)
  , PhraseBranch
  , Slot
  )
import Domain.Diagram.Appositive (compoundOf, slotBranches)

-- | Whether the part holds coordinated modifiers.
partHolds ∷ Part → Boolean
partHolds part = case part of
  Plain slot → slotHolds slot
  Forked fork → forkHolds fork

-- | Whether a conjunct of the fork or a modifier they share holds
-- | coordinated modifiers.
forkHolds ∷ Fork → Boolean
forkHolds fork = Array.any conjunctHolds conjuncts || anyHolds fork.shared
  where
  conjuncts = Array.cons fork.first
    (map _.conjunct (NonEmptyArray.toArray fork.rest))

-- | Whether the slot's branches, or its compound appositive, hold
-- | coordinated modifiers.
slotHolds ∷ Slot → Boolean
slotHolds slot = anyHolds (slotBranches slot)
  || maybe false forkHolds (compoundOf slot)

conjunctHolds ∷ Conjunct → Boolean
conjunctHolds conjunct = slotHolds conjunct.first
  || Array.any (partHolds <<< _.slot) conjunct.rest

-- | Whether any of the branches holds coordinated modifiers; written
-- | with its argument, since a point-free definition in this cycle of
-- | functions would be a cycle of values.
anyHolds ∷ Array Branch → Boolean
anyHolds branches = Array.any branchHolds branches

-- | Whether the branch is, or hangs, coordinated modifiers.
branchHolds ∷ Branch → Boolean
branchHolds branch = case branch of
  Slant slant → anyHolds slant.dependents
  Phrase phrase → phraseHolds phrase
  Coordination _ → true

-- | Whether the phrase's object or any of its adverbs holds coordinated
-- | modifiers.
phraseHolds ∷ PhraseBranch → Boolean
phraseHolds phrase = partHolds phrase.object
  || anyHolds phrase.dependents
  || anyHolds phrase.phraseDependents
