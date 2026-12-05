-- | Adverbs and adjectives with the adverbs that modify them (P2-T06
-- | ruling 3): an adverb's or an adjective's `advmod` children are its
-- | adverbs, recursively ("very quietly"), one level below it; any other
-- | child is refused. An adverb below the deepest level is refused unread
-- | (`Features.FromDependencies.Levels`).
module Features.FromDependencies.Adverbs
  ( adverbOf
  , adjectiveOf
  ) where

import Prelude

import Data.Array as Array
import Data.Traversable (traverse)
import Domain.Grammar.Adverb (AdjectivePhrase(..), AdverbPhrase(..))
import Features.FromDependencies.Levels (beyond, isBeyond)
import Features.FromDependencies.Mapped (Mapped)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Relations (adverbModifier)
import Features.FromDependencies.Role (Role(..))
import Features.FromDependencies.Rules
  ( hasRelation
  , inSentenceOrder
  , unreadEach
  )
import Features.FromDependencies.Tree (Tree, childrenOf)

-- | The adverb the node heads, at the level.
adverbOf ∷ Tree → Int → Node → Mapped AdverbPhrase
adverbOf tree level node
  | isBeyond level = beyond AdverbRole node
  | otherwise = adverbWithin tree level node

-- | The adjective the node heads, at a level its caller has checked.
adjectiveOf ∷ Tree → Int → Node → Mapped AdjectivePhrase
adjectiveOf tree level node = ado
  modifiers ← adverbsOf tree (level + 1) node
  in AdjectivePhrase { word: node.label, modifiers }

-- | The adverb the node heads, at a level within the deepest.
adverbWithin ∷ Tree → Int → Node → Mapped AdverbPhrase
adverbWithin tree level node = ado
  modifiers ← adverbsOf tree (level + 1) node
  in AdverbPhrase { word: node.label, modifiers }

-- | The node's adverbs at the level, in sentence order, its other
-- | children refused.
adverbsOf ∷ Tree → Int → Node → Mapped (Array AdverbPhrase)
adverbsOf tree level node = ado
  adverbs ← traverse (adverbOf tree level) (inSentenceOrder tree sorted.yes)
  _ ← unreadEach sorted.no
  in adverbs
  where
  sorted = Array.partition (hasRelation adverbModifier) (childrenOf tree node)
