-- | A dependency parse mapped onto the grammar (P2-T06 rulings 2 and 3,
-- | P2-T06b rulings 1 to 3): a deterministic top-down tree transduction
-- | (Engelfriet, "Top-down tree transducers with regular look-ahead",
-- | Mathematical Systems Theory 10, 1977), whose rules, one per UD v2
-- | relation, are ours.
-- |
-- | The parse's words are aligned with the written words by position
-- | (`Features.FromDependencies.Alignment`), screened for what is refused
-- | by name (`Features.FromDependencies.Screen`), and read from the root
-- | down (`Features.FromDependencies.Clause`), as deep as JSON v2 nests
-- | (`Features.FromDependencies.Levels`). Below each word that reading
-- | stops at, refused where it stands or nested too deep, the same rules
-- | are applied again (`Features.FromDependencies.Survey`), so every
-- | refusal in the tree is gathered, however far the reading went (P2-T06
-- | review F9), and the first in `Refusal`'s order is reported: the
-- | report does not depend on the order or the depth the tree is read
-- | to.
-- |
-- | A coordination's conjuncts may share dependents. The tree is read
-- | once sharing nothing, to find the candidates, however deep they lie,
-- | then once for each reading the enhanced edges or the candidates give
-- | (`Features.FromDependencies.Readings`), none over the cap. Only where
-- | each candidate attaches varies between readings (owner, session
-- | ruling R2, 2026-12-05). The sentence's faults are what is refused
-- | whatever the tree, the enhanced edges' and the plan's refusals, and
-- | what the tree refuses with the candidates detached, each candidate's
-- | own subtree read in the part its coordination reads it in; each keeps
-- | its place in ruling 3's order. A fault any other reading meets is
-- | that reading's: the reading is dropped, and so is one equal to an
-- | earlier one. When none is left and every reading met a fault of its
-- | own, `no-reading` takes its place among the sentence's faults
-- | (P2-T06b review 1 F2, F6; review 3 F3, F4). An analysis it gives
-- | still goes through `Features.Validate`.
module Features.FromDependencies
  ( module Features.FromDependencies.Refusal
  , analysisOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap)
import Data.Either (Either(..), either, hush)
import Data.Maybe (maybe)
import Data.Set (Set)
import Data.Set as Set
import Data.Variant (Variant, inj)
import Domain.Dependencies (Dependencies, WordId, rootHead)
import Domain.Grammar (Analysis, Clause, Sentence(..))
import Features.FromDependencies.Alignment (alignmentRefusals)
import Features.FromDependencies.Candidate (Candidate)
import Features.FromDependencies.Clause (clauseOf)
import Features.FromDependencies.Drawable (noReading)
import Features.FromDependencies.Enhanced (enhancedOf)
import Features.FromDependencies.Mapped
  ( Mapped
  , candidatesOf
  , checked
  , mappedEither
  , noted
  , pendingOf
  , refused
  )
import Features.FromDependencies.Nodes
  ( Node
  , fusedClitics
  , nodesOf
  , tokensOf
  )
import Features.FromDependencies.Readings (planOf)
import Features.FromDependencies.Refusal
  ( Culprit(..)
  , DependencyErrors
  , Refusal
  , RefusalKind(..)
  , culpritText
  , firstRefusal
  , refusalCode
  )
import Features.FromDependencies.Role (Pending)
import Features.FromDependencies.Screen (screenRefusals)
import Features.FromDependencies.Survey (surveyed)
import Features.FromDependencies.Tree
  ( Tree
  , detached
  , isPlaced
  , sharing
  , spanningTree
  )
import Type.Proxy (Proxy(..))

noRoot ∷ Refusal
noRoot =
  { kind: UnsupportedRelation
  , culprit: WholeSentence
  , says: "no word the bridge reads is the root"
  }

-- | The analysis, or the first refusal.
analysisOf
  ∷ ∀ r. Dependencies → Either (Variant (DependencyErrors r)) Analysis
analysisOf sentence = bimap refuse analysisWith (readingsIn sentence)
  where
  refuse refusals = inj (Proxy ∷ Proxy "refusedDependencies")
    (firstRefusal refusals)
  analysisWith clauses =
    { sentence: sentence.text, alternatives: map SimpleSentence clauses }

-- | Every reading that can be drawn, in order, or every refusal: the
-- | sentence's faults, and `no-reading` when no reading can be drawn for
-- | faults of its own (session ruling R2).
readingsIn
  ∷ Dependencies → Either (NonEmptyArray Refusal) (NonEmptyArray Clause)
readingsIn sentence =
  maybe drawnOrNone Left (NonEmptyArray.fromArray refusals)
  where
  enhanced = enhancedOf sentence
  candidates = candidatesIn sentence
  plan = planOf sentence enhanced candidates
  faults = sentenceRefusals sentence <> enhanced.refusals <> plan.refusals
    <> detachedRefusals sentence candidates
  readings = map (readingSharing sentence) plan.sharings
  drawn = Array.nubEq (Array.mapMaybe hush readings)
  refusals = faults <> undrawnRefusals faults drawn readings
  drawnOrNone = maybe (Left (NonEmptyArray.singleton noReading)) Right
    (NonEmptyArray.fromArray drawn)

-- | The reading that shares the dependents given.
readingSharing
  ∷ Dependencies → Set WordId → Either (NonEmptyArray Refusal) Clause
readingSharing sentence shared =
  mappedEither (clauseIn sentence (sharing shared) [])

-- | The candidates of the tree read sharing nothing, in sentence order.
candidatesIn ∷ Dependencies → Array Candidate
candidatesIn sentence = Array.sortWith _.node.id
  (Array.nubBy (comparing _.node.id) met)
  where
  met = candidatesOf (clauseIn sentence identity [])

-- | What the tree refuses with the candidates detached, each read in its
-- | own part below the tree (session ruling R2).
detachedRefusals ∷ Dependencies → Array Candidate → Array Refusal
detachedRefusals sentence candidates =
  refusalsOf (mappedEither (clauseIn sentence (detached ids) own))
  where
  ids = Set.fromFoldable (map _.node.id candidates)
  own = map ownPart candidates
  ownPart candidate = { role: candidate.role, node: candidate.node }

-- | `no-reading` when none was drawn and every reading met a fault of its
-- | own, beyond the sentence's; none otherwise, as a reading that cannot
-- | be drawn is dropped (ruling 2).
undrawnRefusals
  ∷ ∀ a b
  . Array Refusal
  → Array a
  → Array (Either (NonEmptyArray Refusal) b)
  → Array Refusal
undrawnRefusals faults drawn readings
  | Array.null drawn && Array.all (hasOwnFault faults) readings
      && not (Array.null readings) = [ noReading ]
  | otherwise = []

-- | Whether the reading refuses something not among the sentence's
-- | faults.
hasOwnFault ∷ ∀ a. Array Refusal → Either (NonEmptyArray Refusal) a → Boolean
hasOwnFault faults reading =
  Array.any (not <<< isAmong faults) (refusalsOf reading)

-- | Whether the refusal is one of those given: the same kind at the same
-- | word.
isAmong ∷ Array Refusal → Refusal → Boolean
isAmong refusals refusal = Array.any sameFault refusals
  where
  sameFault other = other.kind == refusal.kind
    && other.culprit == refusal.culprit

-- | The reading's refusals, none if it was drawn.
refusalsOf ∷ ∀ a. Either (NonEmptyArray Refusal) a → Array Refusal
refusalsOf = either NonEmptyArray.toArray (const [])

-- | What is refused whatever the tree: by name, a fused clitic, and the
-- | alignment with the written words.
sentenceRefusals ∷ Dependencies → Array Refusal
sentenceRefusals sentence = screenRefusals sentence
  <> fusedClitics sentence
  <> alignmentRefusals sentence.text (tokensOf sentence)

-- | The clause the first root heads, its tree as the function makes it,
-- | with the words given also read below it, and each node the root does
-- | not reach refused.
clauseIn ∷ Dependencies → (Tree → Tree) → Array Pending → Mapped Clause
clauseIn sentence prepare alsoRead = maybe (refused noRoot) clauseFrom
  (Array.find isRoot nodes)
  where
  nodes = nodesOf sentence
  isRoot node = node.head == rootHead
  clauseFrom root =
    treeClause (prepare (spanningTree nodes root)) nodes root alsoRead

-- | The clause, with every refusal the survey finds below the words it
-- | stopped at and the words given, and each node the root does not
-- | reach.
treeClause ∷ Tree → Array Node → Node → Array Pending → Mapped Clause
treeClause tree nodes root alsoRead = clause
  <* checked below.refusals
  <* noted below.candidates
  <* checked (map unplaced (Array.filter (not <<< isPlaced tree) nodes))
  where
  clause = clauseOf tree root
  below = surveyed tree (pendingOf clause <> alsoRead)

unplaced ∷ Node → Refusal
unplaced node =
  { kind: UnplacedWord
  , culprit: WordAt node.id
  , says: show node.label <> " is reached by no head from the root"
  }
