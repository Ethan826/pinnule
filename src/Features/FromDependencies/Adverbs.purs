-- | Adverbs and adjectives with the adverbs that modify them (P2-T06
-- | ruling 3): an adverb's or an adjective's `advmod` children are its
-- | adverbs, recursively ("very quietly"), one level below it; any other
-- | child is refused. An adverb below the deepest level is refused unread
-- | (`Features.FromDependencies.Levels`). A conjunct is read from the
-- | children its coordination leaves it (`adverbWith`, `adjectiveWith`).
module Features.FromDependencies.Adverbs
  ( adverbOf
  , adverbWith
  , adjectiveOf
  , adjectiveWith
  ) where

import Prelude

import Data.Array as Array
import Data.Traversable (traverse)
import Domain.Grammar.Adverb (AdjectivePhrase(..), AdverbPhrase(..))
import Features.FromDependencies.Levels (beyond, isBeyond)
import Features.FromDependencies.Mapped (Mapped)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Relations (adverbModifier)
import Features.FromDependencies.Role (AdverbOf(..), Role(..))
import Features.FromDependencies.Rules
  ( hasRelation
  , inSentenceOrder
  , unreadEach
  )
import Features.FromDependencies.Tree (Tree, childrenOf)

-- | The adverb the node heads, at the level.
adverbOf ∷ Tree → Int → Node → Mapped AdverbPhrase
adverbOf tree level node = adverbWith tree level node (childrenOf tree node)

-- | The adverb the node heads, at the level, from the children given.
adverbWith ∷ Tree → Int → Node → Array Node → Mapped AdverbPhrase
adverbWith tree level node children
  | isBeyond level = beyond (AdverbRole OfModifier) node
  | otherwise = adverbWithin tree level node children

-- | The adjective the node heads, at a level its caller has checked.
adjectiveOf ∷ Tree → Int → Node → Mapped AdjectivePhrase
adjectiveOf tree level node =
  adjectiveWith tree level node (childrenOf tree node)

-- | The adjective the node heads, from the children given.
adjectiveWith ∷ Tree → Int → Node → Array Node → Mapped AdjectivePhrase
adjectiveWith tree level node children = ado
  modifiers ← adverbsAmong tree (level + 1) children
  in AdjectivePhrase { word: node.label, modifiers }

-- | The adverb the node heads, at a level within the deepest.
adverbWithin ∷ Tree → Int → Node → Array Node → Mapped AdverbPhrase
adverbWithin tree level node children = ado
  modifiers ← adverbsAmong tree (level + 1) children
  in AdverbPhrase { word: node.label, modifiers }

-- | The adverbs among the children at the level, in sentence order, the
-- | other children refused.
adverbsAmong ∷ Tree → Int → Array Node → Mapped (Array AdverbPhrase)
adverbsAmong tree level children = ado
  adverbs ← traverse (adverbOf tree level) (inSentenceOrder tree sorted.yes)
  _ ← unreadEach sorted.no
  in adverbs
  where
  sorted = Array.partition (hasRelation adverbModifier) children
