-- | A dependency parse mapped onto the grammar (P2-T06 rulings 2 and 3):
-- | a deterministic top-down tree transduction (Engelfriet, "Top-down
-- | tree transducers with regular look-ahead", Mathematical Systems
-- | Theory 10, 1977), whose rules, one per UD v2 relation, are ours. It
-- | reads sentences without coordination; P2-T06b reads coordination.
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
-- | to. An analysis it gives still goes through `Features.Validate`.
module Features.FromDependencies
  ( module Features.FromDependencies.Refusal
  , analysisOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap)
import Data.Maybe (maybe)
import Data.Variant (Variant, inj)
import Data.Either (Either)
import Domain.Dependencies (Dependencies, rootHead)
import Domain.Grammar (Analysis, Clause, Sentence(..))
import Features.FromDependencies.Alignment (alignmentRefusals)
import Features.FromDependencies.Clause (clauseOf)
import Features.FromDependencies.Mapped
  ( Mapped
  , checked
  , mappedEither
  , pendingOf
  , refused
  )
import Features.FromDependencies.Nodes
  ( Node
  , fusedClitics
  , nodesOf
  , tokensOf
  )
import Features.FromDependencies.Refusal
  ( Culprit(..)
  , DependencyErrors
  , Refusal
  , RefusalKind(..)
  , culpritText
  , firstRefusal
  , refusalCode
  )
import Features.FromDependencies.Screen (screenRefusals)
import Features.FromDependencies.Survey (surveyed)
import Features.FromDependencies.Tree (Tree, isPlaced, spanningTree)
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
analysisOf sentence = bimap refuse analysisWith
  (mappedEither (clauseIn sentence <* checked (sentenceRefusals sentence)))
  where
  refuse refusals = inj (Proxy ∷ Proxy "refusedDependencies")
    (firstRefusal refusals)
  analysisWith clause =
    { sentence: sentence.text
    , alternatives: NonEmptyArray.singleton (SimpleSentence clause)
    }

-- | What is refused whatever the tree: by name, a fused clitic, and the
-- | alignment with the written words.
sentenceRefusals ∷ Dependencies → Array Refusal
sentenceRefusals sentence = screenRefusals sentence
  <> fusedClitics sentence
  <> alignmentRefusals sentence.text (tokensOf sentence)

-- | The clause the first root heads, with each node the root does not
-- | reach refused.
clauseIn ∷ Dependencies → Mapped Clause
clauseIn sentence = maybe (refused noRoot) clauseFrom
  (Array.find isRoot nodes)
  where
  nodes = nodesOf sentence
  isRoot node = node.head == rootHead
  clauseFrom root = treeClause (spanningTree nodes root) nodes root

-- | The clause, with every refusal the survey finds below the words it
-- | stopped at, and each node the root does not reach.
treeClause ∷ Tree → Array Node → Node → Mapped Clause
treeClause tree nodes root = clause
  <* checked (surveyed tree (pendingOf clause))
  <* checked (map unplaced (Array.filter (not <<< isPlaced tree) nodes))
  where
  clause = clauseOf tree root

unplaced ∷ Node → Refusal
unplaced node =
  { kind: UnplacedWord
  , culprit: WordAt node.id
  , says: show node.label <> " is reached by no head from the root"
  }
