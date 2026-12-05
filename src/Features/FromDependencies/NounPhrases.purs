-- | Nominals, noun phrases and prepositional phrases (P2-T06 ruling 3,
-- | P2-T06b ruling 1). A noun's modifiers, in the sentence order of each
-- | one's first word: `det` an article ("a", "an", "the") or else an
-- | adjective; `amod`, `nummod` and `det:predet` adjectives with their
-- | adverbs, and `compound` outside a name an attributive noun, each
-- | perhaps coordinated (`Features.FromDependencies.ModifierCoordinations`);
-- | `nmod:poss` and `det:poss` possessives; `nmod` with a `case` child a
-- | prepositional phrase. `appos` is the appositive
-- | (`Features.FromDependencies.Appositives`). A phrase's preposition is
-- | its one `case` child, its object the nominal it heads, and an
-- | `advmod` of that noun before the preposition modifies the whole
-- | phrase ("only in the atmosphere"). Anything else is refused where it
-- | stands.
-- |
-- | A subject, an object or a phrase's object with `conj` children is a
-- | compound: its conjuncts, joined, and what they share. A phrase with
-- | them is a coordination of whole phrases when its later conjuncts have
-- | prepositions of their own (C14); when none has, its preposition is
-- | lifted over a compound object, the adverbs before it staying on the
-- | phrase (N05, S02). A noun phrase's modifiers stand at its level, its
-- | appositive one level below; a phrase's object's modifiers and its
-- | adverbs one level below the phrase; a modifier below the deepest
-- | level is refused unread (`Features.FromDependencies.Levels`).
module Features.FromDependencies.NounPhrases
  ( Phrases(..)
  , nominalOf
  , phrasesOf
  , nounModifierOf
  , appositiveAt
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Foldable (any)
import Data.Maybe (Maybe, maybe')
import Data.Traversable (traverse)
import Domain.Grammar.Adverb (plainAdjective)
import Domain.Grammar.Coordination (Compound(..), Coordinated)
import Domain.Grammar.Modifier
  ( Appositive
  , Nominal
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  , mkNominal
  , singleNominal
  )
import Features.FromDependencies.Adverbs (adverbOf)
import Features.FromDependencies.Appositives
  ( appositiveHeadedBy
  , appositiveOf
  , appositivePhraseOf
  )
import Features.FromDependencies.Coordinations
  ( Conjunct
  , Coordination
  , coordinatedWith
  , coordinationOf
  , laterConjuncts
  , nominalKind
  , phraseKind
  , uncorrelated
  )
import Features.FromDependencies.Drawable (drawable)
import Features.FromDependencies.Levels (beyond, isBeyond)
import Features.FromDependencies.Mapped (Mapped, settledBy)
import Features.FromDependencies.ModifierCoordinations
  ( adjectiveModifierOf
  , attributiveModifierOf
  , itemsAs
  )
import Features.FromDependencies.Nodes (Node)
import Features.FromDependencies.Possessives (isArticle, possessiveOf)
import Features.FromDependencies.Prepositions (phraseParts, prepositionOf)
import Features.FromDependencies.Relations
  ( adjectives
  , apposition
  , attributive
  , determiner
  , nominalModifier
  , possessives
  )
import Features.FromDependencies.Role (Host(..), Role(..))
import Features.FromDependencies.Rules
  ( alone
  , hasCase
  , hasRelation
  , inSentenceOrder
  , relationIn
  , unreadNode
  )
import Features.FromDependencies.Tree (Tree, childrenOf)

-- | One prepositional phrase, or a coordination of whole phrases.
data Phrases = OnePhrase PrepPhrase | Phrases (Coordinated PrepPhrase)

-- | The nominal the node heads, its modifiers at the level, reading the
-- | children given: one noun phrase, or a compound. Only the branch the
-- | children select is read (`maybe'`): reading both would read a nested
-- | coordination's subtree twice at each level (P2-T06b review 3 F2).
nominalOf ∷ Tree → Int → Node → Array Node → Mapped Nominal
nominalOf tree level node children = maybe' single coordinated split.later
  where
  split = laterConjuncts children
  single _ = map singleNominal
    (nounPhraseOf tree level SingleHost node split.rest)
  coordinated later = compoundOf tree level
    (coordinationOf tree (nominalKind tree) node split.rest later)

-- | The phrase or phrases at the level whose object the node heads, only
-- | the branch selected read.
phrasesOf ∷ Tree → Int → Node → Mapped Phrases
phrasesOf tree level node = maybe' single coordinated split.later
  where
  split = laterConjuncts (childrenOf tree node)
  single _ = map OnePhrase (phraseWith tree level node split.rest)
  coordinated later
    | any (hasCase tree) later = wholePhrases tree level node split.rest later
    | otherwise = map OnePhrase (liftedPhrase tree level node split.rest later)

-- | A noun's modifier at the level, read by its relation.
nounModifierOf ∷ Tree → Int → Node → Mapped NounModifier
nounModifierOf tree level child
  | isBeyond level = beyond NounModifierRole child
  | hasRelation determiner child = alone tree child (determinerOf child)
  | relationIn adjectives child = adjectiveModifierOf tree level child
  | relationIn possessives child =
      map Possessive (possessiveOf tree level child)
  | hasRelation attributive child = attributiveModifierOf tree child
  | hasRelation nominalModifier child && hasCase tree child =
      map phrasesModifier (phrasesOf tree level child)
  | otherwise = unreadNode child

-- | The appositive the node heads, at the level, on a host of the kind
-- | given.
appositiveAt ∷ Tree → Int → Host → Node → Mapped (Maybe Appositive)
appositiveAt tree level host node =
  appositiveHeadedBy nounModifierOf tree level host node

-- | The noun phrase the node heads, its modifiers at the level, reading
-- | the children given.
nounPhraseOf ∷ Tree → Int → Host → Node → Array Node → Mapped NounPhrase
nounPhraseOf tree level host node children = ado
  phrase ← appositivePhraseOf nounModifierOf tree level node sorted.no
  appositive ← appositiveOf nounModifierOf tree (level + 1) host sorted.yes
  in { head: phrase.head, modifiers: phrase.modifiers, appositive }
  where
  sorted = Array.partition (hasRelation apposition) children

-- | A compound nominal: its conjuncts, joined, and what they share.
compoundOf ∷ Tree → Int → Coordination → Mapped Nominal
compoundOf tree level coordination = settledBy (drawable mkNominal) ado
  coordinated ← coordinatedWith (conjunctPhraseOf tree level) coordination
  shared ← traverse (nounModifierOf tree level)
    (inSentenceOrder tree coordination.shared)
  in { conjuncts: Coordinated coordinated, shared }

conjunctPhraseOf ∷ Tree → Int → Conjunct → Mapped NounPhrase
conjunctPhraseOf tree level conjunct =
  nounPhraseOf tree level ConjunctHost conjunct.node conjunct.children

conjunctPhrase ∷ Tree → Int → Conjunct → Mapped PrepPhrase
conjunctPhrase tree level conjunct =
  phraseWith tree level conjunct.node conjunct.children

-- | The phrase whose object the node heads, from the children given.
phraseWith ∷ Tree → Int → Node → Array Node → Mapped PrepPhrase
phraseWith tree level node children =
  phraseAround tree level node children objectOf
  where
  objectOf rest =
    map singleNominal (nounPhraseOf tree (level + 1) SingleHost node rest)

-- | A coordination of whole phrases, the first's object the node.
wholePhrases
  ∷ Tree → Int → Node → Array Node → NonEmptyArray Node → Mapped Phrases
wholePhrases tree level node children later = map Phrases
  ( uncorrelated (conjunctPhrase tree level)
      (coordinationOf tree (phraseKind tree) node children later)
  )

-- | The first conjunct's preposition, lifted over the compound object
-- | of it and the later conjuncts.
liftedPhrase
  ∷ Tree → Int → Node → Array Node → NonEmptyArray Node → Mapped PrepPhrase
liftedPhrase tree level node children later =
  phraseAround tree level node children objectOf
  where
  objectOf rest = compoundOf tree (level + 1)
    (coordinationOf tree (nominalKind tree) node rest later)

-- | A phrase: the node's preposition and the adverbs before it, and the
-- | object read from the other children by the function.
phraseAround
  ∷ Tree
  → Int
  → Node
  → Array Node
  → (Array Node → Mapped Nominal)
  → Mapped PrepPhrase
phraseAround tree level node children objectOf = ado
  preposition ← prepositionOf tree node parts.cases
  phraseModifiers ← traverse (adverbOf tree (level + 1))
    (inSentenceOrder tree parts.adverbs)
  object ← objectOf parts.rest
  in
    PrepPhrase
      { preposition: { word: preposition, modifiers: [] }
      , object
      , phraseModifiers
      }
  where
  parts = phraseParts children

-- | The phrases as one noun modifier.
phrasesModifier ∷ Phrases → NounModifier
phrasesModifier phrases = case phrases of
  OnePhrase phrase → Prepositional phrase
  Phrases coordinated → Coordinate (itemsAs Prepositional coordinated)

-- | An article, or an adjective for any other determiner.
determinerOf ∷ Node → Mapped NounModifier
determinerOf child
  | isArticle child = pure (Article child.label)
  | otherwise = pure (adjectiveWord child)

adjectiveWord ∷ Node → NounModifier
adjectiveWord child = Adjective (plainAdjective child.label)
