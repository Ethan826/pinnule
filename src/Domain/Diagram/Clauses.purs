-- | Whether a slot holds a relative clause anywhere in it: on its own
-- | words, under any branch to any depth, in a phrase's object, a fork's
-- | conjuncts or shared branches, or an appositive.
module Domain.Diagram.Clauses (slotHoldsClause) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (maybe)
import Domain.Diagram
  ( Apposition(..)
  , Branch(..)
  , Conjunct
  , CoordinationBranch
  , Fork
  , Part(..)
  , PhraseBranch
  , Slot
  )

-- | Whether the slot holds a relative clause anywhere in it.
slotHoldsClause ∷ Slot → Boolean
slotHoldsClause slot = not (Array.null slot.clauses)
  || Array.any branchHolds slot.branches
  || maybe false appositionHolds slot.appositive

appositionHolds ∷ Apposition → Boolean
appositionHolds apposition = case apposition of
  SimpleApposition simple → Array.any branchHolds simple.branches
  CompoundApposition fork → forkHolds fork

branchHolds ∷ Branch → Boolean
branchHolds branch = case branch of
  Slant slant → Array.any branchHolds slant.dependents
  Phrase phrase → phraseHolds phrase
  Coordination coordination → coordinationHolds coordination

phraseHolds ∷ PhraseBranch → Boolean
phraseHolds phrase = partHolds phrase.object
  || Array.any branchHolds phrase.dependents
  || Array.any branchHolds phrase.phraseDependents

coordinationHolds ∷ CoordinationBranch → Boolean
coordinationHolds coordination = branchHolds coordination.first
  || Array.any (branchHolds <<< _.branch)
    (NonEmptyArray.toArray coordination.rest)

partHolds ∷ Part → Boolean
partHolds part = case part of
  Plain slot → slotHoldsClause slot
  Forked fork → forkHolds fork

forkHolds ∷ Fork → Boolean
forkHolds fork = conjunctHolds fork.first
  || Array.any (conjunctHolds <<< _.conjunct) (NonEmptyArray.toArray fork.rest)
  || Array.any branchHolds fork.shared

conjunctHolds ∷ Conjunct → Boolean
conjunctHolds conjunct = slotHoldsClause conjunct.first
  || Array.any (partHolds <<< _.slot) conjunct.rest
