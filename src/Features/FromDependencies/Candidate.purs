-- | A dependent that every conjunct of its coordination may share (P2-T06b
-- | ruling 2): the dependent, the IDs of the conjuncts of the coordination
-- | it may be shared across, the first first, and the part the
-- | coordination reads it in, shared or its conjunct's own alike.
-- |
-- | Where the coordination has a slot for shared dependents, a
-- | conjunct's dependent may be shared when its relation is one of
-- | `sharable` and its whole subtree lies outside the coordination:
-- | before the first conjunct, on the first, or after the last, on any.
-- | A determiner is never one: it stays with the conjunct it precedes. The
-- | rule is the owner's (2026-12-05: by position); no published one
-- | decides what a coordination shares.
module Features.FromDependencies.Candidate
  ( Candidate
  , Slot
  , candidatesIn
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe, maybe)
import Domain.Dependencies (WordId)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Relations (sharable)
import Features.FromDependencies.Role (Role)
import Features.FromDependencies.Tree (Tree, firstOf, lastOf)

type Candidate = { node ∷ Node, conjuncts ∷ Array WordId, role ∷ Role }

-- | A coordination's slot: whether it takes the conjunct's dependent, and
-- | the part it reads a dependent in.
type Slot = { takes ∷ Node → Node → Boolean, roleIn ∷ Node → Role }

-- | The IDs of the first and last conjuncts, and of every conjunct.
type Span = { first ∷ WordId, last ∷ WordId, conjuncts ∷ Array WordId }

-- | Each conjunct's dependents that may be shared, where the slot given
-- | takes them; the first conjunct and the later ones given.
candidatesIn
  ∷ Tree
  → Maybe Slot
  → Node
  → NonEmptyArray Node
  → Array { node ∷ Node, children ∷ Array Node }
  → Array Candidate
candidatesIn tree slot first later conjuncts = maybe [] fromSlot slot
  where
  span = spanOf first later
  fromSlot taken = Array.concatMap (candidatesOf taken) conjuncts
  candidatesOf taken owner = map (candidateWith taken span)
    (Array.filter (isCandidate tree taken span owner.node) owner.children)

spanOf ∷ Node → NonEmptyArray Node → Span
spanOf first later =
  { first: first.id
  , last: (NonEmptyArray.last later).id
  , conjuncts: Array.cons first.id (map _.id (NonEmptyArray.toArray later))
  }

candidateWith ∷ Slot → Span → Node → Candidate
candidateWith slot span node =
  { node, conjuncts: span.conjuncts, role: slot.roleIn node }

-- | Whether the conjunct's dependent may be shared: its relation, its
-- | place outside the coordination, and what the slot takes.
isCandidate ∷ Tree → Slot → Span → Node → Node → Boolean
isCandidate tree slot span owner child =
  Array.elem child.relation sharable
    && (before || after)
    && slot.takes owner child
  where
  before = owner.id == span.first && lastOf tree child < span.first
  after = firstOf tree child > span.last
