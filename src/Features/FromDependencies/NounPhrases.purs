-- | Noun phrases and prepositional phrases (P2-T06 ruling 3). A noun's
-- | modifiers, in the sentence order of each one's first word: `det` an
-- | article ("a", "an", "the") or else an adjective; `amod`, `nummod` and
-- | `det:predet` adjectives with their adverbs; `nmod:poss` and
-- | `det:poss` possessives; `compound` outside a name an attributive
-- | noun; `nmod` with a `case` child a prepositional phrase. `appos` is
-- | the appositive, one and simple. A phrase's preposition is its one
-- | `case` child, its object the noun phrase it heads, and an `advmod` of
-- | that noun before the preposition modifies the whole phrase ("only in
-- | the atmosphere"). Anything else is refused where it stands. A noun
-- | phrase's modifiers stand at its level, its appositive one level
-- | below; a phrase's object's modifiers and its adverbs one level below
-- | the phrase; a modifier below the deepest level is refused unread
-- | (`Features.FromDependencies.Levels`).
module Features.FromDependencies.NounPhrases
  ( nounPhraseOf
  , phraseOf
  , nounModifierOf
  , simpleAppositiveOf
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (minimum)
import Data.Maybe (Maybe(..), maybe)
import Data.Traversable (traverse)
import Domain.Grammar.Adverb (plainAdjective)
import Domain.Grammar.Modifier
  ( Appositive(..)
  , AppositivePhrase
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  , singleNominal
  )
import Features.FromDependencies.Adverbs (adjectiveOf, adverbOf)
import Features.FromDependencies.Heads (headedBy)
import Features.FromDependencies.Levels (beyond, isBeyond)
import Features.FromDependencies.Mapped (Mapped, refused)
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Possessives (isArticle, possessiveOf)
import Features.FromDependencies.Refusal (Refusal, RefusalKind(..))
import Features.FromDependencies.Relations
  ( adjectives
  , adverbModifier
  , apposition
  , attributive
  , caseMarker
  , determiner
  , nominalModifier
  , possessives
  )
import Features.FromDependencies.Role (Role(..))
import Features.FromDependencies.Rules
  ( alone
  , hasRelation
  , inSentenceOrder
  , othersRefused
  , refusalAt
  , relationIn
  , unreadEach
  , unreadNode
  )
import Features.FromDependencies.Tree (Tree, childrenOf)

-- | A phrase's object and what stands around it: its `case` children,
-- | the adverbs before the first of them, and the object's other
-- | children.
type PhraseParts =
  { cases ∷ Array Node, adverbs ∷ Array Node, rest ∷ Array Node }

-- | The noun phrase the node heads, its modifiers at the level, reading
-- | the children given.
nounPhraseOf ∷ Tree → Int → Node → Array Node → Mapped NounPhrase
nounPhraseOf tree level node children = ado
  phrase ← appositivePhraseOf tree level node sorted.no
  appositive ← appositiveOf tree (level + 1) sorted.yes
  in { head: phrase.head, modifiers: phrase.modifiers, appositive }
  where
  sorted = Array.partition (hasRelation apposition) children

-- | The prepositional phrase at the level whose object the node heads.
phraseOf ∷ Tree → Int → Node → Mapped PrepPhrase
phraseOf tree level node = ado
  preposition ← prepositionOf tree node parts.cases
  phraseModifiers ← traverse (adverbOf tree (level + 1))
    (inSentenceOrder tree parts.adverbs)
  object ← nounPhraseOf tree (level + 1) node parts.rest
  in
    PrepPhrase
      { preposition: { word: preposition, modifiers: [] }
      , object: singleNominal object
      , phraseModifiers
      }
  where
  parts = phraseParts (childrenOf tree node)

-- | A noun's modifier at the level, read by its relation.
nounModifierOf ∷ Tree → Int → Node → Mapped NounModifier
nounModifierOf tree level child
  | isBeyond level = beyond NounModifierRole child
  | hasRelation determiner child = alone tree child (determinerOf child)
  | relationIn adjectives child =
      map Adjective (adjectiveOf tree level child)
  | relationIn possessives child =
      map Possessive (possessiveOf tree level child)
  | hasRelation attributive child = alone tree child (attributiveOf child)
  | hasRelation nominalModifier child && hasCase tree child =
      map Prepositional (phraseOf tree level child)
  | otherwise = unreadNode child

-- | The appositive the node heads, its modifiers at its level; an
-- | appositive of its own is refused, as P2-T05 draws none.
simpleAppositiveOf ∷ Tree → Int → Node → Mapped (Maybe Appositive)
simpleAppositiveOf tree level node
  | isBeyond level = beyond AppositiveRole node
  | otherwise = appositiveWithin tree level node

phraseParts ∷ Array Node → PhraseParts
phraseParts children =
  { cases: sorted.yes
  , adverbs: Array.filter beforeCase others.yes
  , rest: others.no <> Array.filter (not <<< beforeCase) others.yes
  }
  where
  sorted = Array.partition (hasRelation caseMarker) children
  others = Array.partition (hasRelation adverbModifier) sorted.no
  firstCase = minimum (map _.id sorted.yes)
  beforeCase adverb = maybe false (adverb.id < _) firstCase

-- | The phrase's one preposition; none, or a second, is refused.
prepositionOf ∷ Tree → Node → Array Node → Mapped String
prepositionOf tree node cases = case Array.uncons cases of
  Nothing → refused (noPreposition node)
  Just { head, tail } → othersRefused tail (labelAlone tree head)

noPreposition ∷ Node → Refusal
noPreposition node = refusalAt UnsupportedRelation node
  ( show node.label <> " has the relation " <> node.relation
      <> " with no preposition, which Phase 2 does not read"
  )

-- | The node's label; it takes no children.
labelAlone ∷ Tree → Node → Mapped String
labelAlone tree node = alone tree node (pure node.label)

-- | The appositive at the level: the first `appos` child, simple; any
-- | other refused.
appositiveOf ∷ Tree → Int → Array Node → Mapped (Maybe Appositive)
appositiveOf tree level appositives = case Array.uncons appositives of
  Nothing → pure Nothing
  Just { head, tail } →
    othersRefused tail (simpleAppositiveOf tree level head)

-- | The appositive the node heads, at a level within the deepest.
appositiveWithin ∷ Tree → Int → Node → Mapped (Maybe Appositive)
appositiveWithin tree level node = ado
  phrase ← appositivePhraseOf tree level node sorted.no
  _ ← unreadEach sorted.yes
  in Just (SimpleAppositive phrase)
  where
  sorted = Array.partition (hasRelation apposition) (childrenOf tree node)

-- | A head and its modifiers at the level, from the children given.
appositivePhraseOf
  ∷ Tree → Int → Node → Array Node → Mapped AppositivePhrase
appositivePhraseOf tree level node children = ado
  head ← headed.head
  modifiers ← traverse (nounModifierOf tree level)
    (inSentenceOrder tree headed.rest)
  in { head, modifiers }
  where
  headed = headedBy tree node children

-- | An article, or an adjective for any other determiner.
determinerOf ∷ Node → Mapped NounModifier
determinerOf child
  | isArticle child = pure (Article child.label)
  | otherwise = pure (adjectiveWord child)

adjectiveWord ∷ Node → NounModifier
adjectiveWord child = Adjective (plainAdjective child.label)

attributiveOf ∷ Node → Mapped NounModifier
attributiveOf child = pure (AttributiveNoun child.label)

hasCase ∷ Tree → Node → Boolean
hasCase tree node = Array.any (hasRelation caseMarker) (childrenOf tree node)
