-- | Modifiers that may be coordinated (P2-T06b ruling 1): a noun's
-- | adjectives (`amod`, `nummod`, `det:predet`) and attributive nouns
-- | (`compound`), and a verb's adverbs (`advmod`, `compound:prt`), each
-- | one modifier or a coordination of them drawn side by side (P2-T04b),
-- | with no correlative and nothing shared. Each conjunct is read as the
-- | modifier alone would be, at the same level.
module Features.FromDependencies.ModifierCoordinations
  ( adjectiveModifierOf
  , attributiveModifierOf
  , verbAdverbOf
  , itemsAs
  ) where

import Prelude

import Data.Maybe (maybe')
import Domain.Grammar.Coordination (Coordinated)
import Domain.Grammar.Modifier (NounModifier(..))
import Domain.Grammar.VerbModifier (VerbModifier, VerbModifierOf(Adverb))
import Domain.Grammar.VerbModifier as VerbModifier
import Features.FromDependencies.Adverbs (adjectiveWith, adverbWith)
import Features.FromDependencies.Coordinations
  ( Conjunct
  , coordinationOf
  , laterConjuncts
  , modifierKind
  , uncorrelated
  )
import Features.FromDependencies.Mapped (Mapped)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Rules (unreadEach)
import Features.FromDependencies.Tree (Tree, childrenOf)

-- | The adjective the node heads, or the coordination of adjectives it
-- | opens, at a level its caller has checked.
adjectiveModifierOf ∷ Tree → Int → Node → Mapped NounModifier
adjectiveModifierOf tree level =
  coordinatedOr tree Coordinate adjective
  where
  adjective conjunct = map Adjective
    (adjectiveWith tree level conjunct.node conjunct.children)

-- | The attributive noun the node is, or the coordination of them it
-- | opens; each takes no children of its own.
attributiveModifierOf ∷ Tree → Node → Mapped NounModifier
attributiveModifierOf tree = coordinatedOr tree Coordinate attributive
  where
  attributive conjunct = unreadEach conjunct.children
    $> AttributiveNoun conjunct.node.label

-- | The verb's adverb the node heads, or the coordination of adverbs it
-- | opens, at the level.
verbAdverbOf ∷ Tree → Int → Node → Mapped VerbModifier
verbAdverbOf tree level = coordinatedOr tree VerbModifier.Coordinate adverb
  where
  adverb conjunct =
    map Adverb (adverbWith tree level conjunct.node conjunct.children)

-- | The coordination with each item changed.
itemsAs ∷ ∀ a b. (a → b) → Coordinated a → Coordinated b
itemsAs change coordinated =
  { first: change coordinated.first
  , rest: map changeGap coordinated.rest
  , correlative: coordinated.correlative
  }
  where
  changeGap gap = gap { item = change gap.item }

-- | The modifier the node heads, read by the function, or the
-- | coordination it opens, wrapped.
coordinatedOr
  ∷ ∀ a
  . Tree
  → (Coordinated a → a)
  → (Conjunct → Mapped a)
  → Node
  → Mapped a
coordinatedOr tree wrap read node = maybe' single coordinated split.later
  where
  split = laterConjuncts (childrenOf tree node)
  single _ = read { node, children: split.rest }
  coordinated later = map wrap
    ( uncorrelated read
        (coordinationOf tree (modifierKind tree) node split.rest later)
    )
