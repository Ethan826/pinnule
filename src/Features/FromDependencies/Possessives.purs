-- | A possessive, `nmod:poss` or `det:poss` (P2-T06 ruling 3): its head
-- | as any noun phrase's, and inside it only what P2-T05 draws on a
-- | possessive: articles, adjectives with their adverbs, attributive
-- | nouns and possessives, nested, each one level below the possessive.
-- | Anything else is refused there, and a modifier below the deepest
-- | level unread (`Features.FromDependencies.Levels`).
module Features.FromDependencies.Possessives
  ( possessiveOf
  , possessiveModifierOf
  , isArticle
  ) where

import Prelude

import Data.Array as Array
import Data.String (toLower)
import Data.Traversable (traverse)
import Domain.Grammar.Adverb (plainAdjective)
import Domain.Grammar.Possessive (Possessive(..), PossessiveModifier(..))
import Features.FromDependencies.Adverbs (adjectiveOf)
import Features.FromDependencies.Heads (headedBy)
import Features.FromDependencies.Levels (beyond, isBeyond)
import Features.FromDependencies.Mapped (Mapped)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Relations
  ( adjectives
  , articles
  , attributive
  , determiner
  , possessives
  )
import Features.FromDependencies.Role (Role(..))
import Features.FromDependencies.Rules
  ( alone
  , hasRelation
  , inSentenceOrder
  , relationIn
  , unreadNode
  )
import Features.FromDependencies.Tree (Tree, childrenOf)

-- | The possessive the node heads, at the level; its modifiers stand one
-- | level below.
possessiveOf ∷ Tree → Int → Node → Mapped Possessive
possessiveOf tree level node = ado
  head ← headed.head
  modifiers ← traverse (possessiveModifierOf tree (level + 1))
    (inSentenceOrder tree headed.rest)
  in Possessive { head, modifiers }
  where
  headed = headedBy tree node (childrenOf tree node)

-- | Whether a determiner is "a", "an" or "the", in any case.
isArticle ∷ Node → Boolean
isArticle node = Array.elem (toLower node.label) articles

-- | A possessive's modifier at the level, read by its relation.
possessiveModifierOf ∷ Tree → Int → Node → Mapped PossessiveModifier
possessiveModifierOf tree level child
  | isBeyond level = beyond PossessiveModifierRole child
  | hasRelation determiner child = alone tree child (determinerOf child)
  | relationIn adjectives child =
      map PossessiveAdjective (adjectiveOf tree level child)
  | hasRelation attributive child = alone tree child (attributiveOf child)
  | relationIn possessives child =
      map NestedPossessive (possessiveOf tree level child)
  | otherwise = unreadNode child

-- | An article, or an adjective for any other determiner.
determinerOf ∷ Node → Mapped PossessiveModifier
determinerOf child
  | isArticle child = pure (PossessiveArticle child.label)
  | otherwise = pure (adjectiveWord child)

adjectiveWord ∷ Node → PossessiveModifier
adjectiveWord child = PossessiveAdjective (plainAdjective child.label)

attributiveOf ∷ Node → Mapped PossessiveModifier
attributiveOf child = pure (PossessiveNoun child.label)
