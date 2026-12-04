-- | What modifies a noun phrase, the noun phrase itself and the nominal a
-- | phrase holds as its object; a verb's modifiers are in
-- | `Domain.Grammar.VerbModifier`. The constructors name the category of
-- | the modifier, each type holding only those its position allows. An
-- | adjective, an adverb or a preposition may carry adverbs to any depth
-- | (notation reference 2.7, `Domain.Grammar.Adverb`, re-exported here),
-- | a phrase's object its own modifiers and phrases (2.8), and it may be
-- | compound (2.13); modifiers may be coordinated (2.13, P2-T04b).
module Domain.Grammar.Modifier
  ( NounPhrase
  , Appositive
  , Nominal
  , NounModifier(..)
  , PrepPhrase(..)
  , mkNominal
  , singleNominal
  , nominalConjuncts
  , nominalShared
  , nounModifierWord
  , nominalWords
  , nounPhraseWords
  , nounModifierWords
  , prepPhraseWords
  , module Exports
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either)
import Data.Variant (Variant)
import Domain.Grammar.Adverb
  ( AdjectivePhrase(..)
  , AdverbPhrase
  , adjectivePhraseWords
  , adverbPhraseWords
  )
import Domain.Grammar.Adverb
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , adverbPhraseWords
  , plainAdjective
  , plainAdverb
  ) as Exports
import Domain.Grammar.Coordination
  ( Compound(..)
  , CompoundErrors
  , CompoundFailure(..)
  , Coordinated
  , compoundWords
  , coordinatedWords
  , refusedCompound
  )
import Data.Maybe (Maybe, maybe)
import Domain.Grammar.Head (Head, headWords)
import Domain.Grammar.Possessive
  ( Possessive
  , possessiveLabel
  , possessiveWords
  )

-- | A head and the modifiers hanging from it, in the author's order.
-- |
-- | - `head`: the word the phrase is about, a noun or a pronoun: "rain" in
-- |   "The cold November rain is falling." It is written on the baseline
-- |   (notation reference, section 2.1), or, as a phrase's object, on the
-- |   phrase's horizontal (section 2.8).
-- | - `modifiers`: the words and phrases that describe the head: "The",
-- |   "cold" and "November" in the same sentence. Each hangs on a slant
-- |   under the head (notation reference, sections 2.6 and 2.8).
-- | - `appositive`: a noun phrase naming the head again, if there is one:
-- |   "the beloved disciple" in "John, the beloved disciple, lay on his
-- |   Master's breast." It is written after the head on the same line,
-- |   in parentheses, its modifiers under it (section 2.17).
type NounPhrase =
  { head ∷ Head
  , modifiers ∷ Array NounModifier
  , appositive ∷ Maybe Appositive
  }

-- | An appositive: a head and its modifiers, with no appositive of its
-- | own (P2-T05 ruling 4).
type Appositive = { head ∷ Head, modifiers ∷ Array NounModifier }

-- | A subject, a direct object or a phrase's object. Built by `mkNominal`.
-- |
-- | - `conjuncts`: one noun phrase, or several: "James and John" in "James
-- |   and John study." A coordination is a fork (reference 2.13).
-- | - `shared`: what modifies the whole coordination: "Every" in "Every
-- |   stalk, bud, flower, and seed displays a figure." Each hangs from the
-- |   merged segment (2.13). Only a coordination has them.
newtype Nominal = Nominal
  { conjuncts ∷ Compound NounPhrase
  , shared ∷ Array NounModifier
  }

derive instance Eq Nominal

instance Show Nominal where
  show (Nominal nominal) = shownWith "Nominal" (show nominal)

-- | A modifier of a noun, with its word as written in the sentence.
data NounModifier
  -- | An article, "a", "an" or "the": "The" in "The cold November rain
  -- | is falling." It hangs on a slant under its noun (notation
  -- | reference, section 2.6).
  = Article String
  -- | An adjective, a word that describes a noun, with the adverbs that
  -- | modify it: "cold" in the same sentence, or "enjoyable" with
  -- | "highly" in "A highly enjoyable entertainment was provided." It
  -- | hangs on a slant under its noun (sections 2.6 and 2.7).
  | Adjective AdjectivePhrase
  -- | An attributive noun, a noun used to describe another noun:
  -- | "November" in "The cold November rain is falling." It hangs on a
  -- | slant under the noun it describes (section 2.6).
  | AttributiveNoun String
  -- | A prepositional phrase that describes a noun: "of the musical note"
  -- | in "The pitch of the musical note depends upon the rapidity of
  -- | vibration." It hangs on a slant carrying the preposition under its
  -- | noun, its object on a horizontal (section 2.8).
  | Prepositional PrepPhrase
  -- | Modifiers joined by conjunctions: "mental, moral, and muscular" in
  -- | "The mental, moral, and muscular powers are improved by use." Each
  -- | hangs on its own slant, side by side, a dotted line crossing them
  -- | with each gap's conjunction above it (section 2.13, P2-T04b). The
  -- | format admits adjectives, attributive nouns and phrases as its
  -- | items, and no correlative.
  | Coordinate (Coordinated NounModifier)
  -- | A possessive: "Elizabeth's" in "Elizabeth's favorite, Raleigh, was
  -- | beheaded." It hangs on a slant under its noun, as an adjective
  -- | does (P2-T05 ruling 3).
  | Possessive Possessive

derive instance Eq NounModifier

instance Show NounModifier where
  show modifier = case modifier of
    Article word → shownWith "Article" (show word)
    Adjective adjective → shownWith "Adjective" (show adjective)
    AttributiveNoun word → shownWith "AttributiveNoun" (show word)
    Prepositional phrase → shownWith "Prepositional" (show phrase)
    Coordinate coordinated → shownWith "Coordinate" (show coordinated)
    Possessive possessive → shownWith "Possessive" (show possessive)

-- | A preposition, its object, and the adverbs that modify the whole
-- | phrase (notation reference, sections 2.7 and 2.8).
newtype PrepPhrase = PrepPhrase
  { -- | The preposition as written, with the adverbs that modify it alone:
    -- | "below" with "just" in "The Suspension Bridge is stretched across
    -- | the Niagara river just below the Falls." The preposition is
    -- | written on the phrase's slant; each of its adverbs hangs on a
    -- | parallel slant joined to it by a short leg (sections 2.7, 2.8).
    preposition ∷ { word ∷ String, modifiers ∷ Array AdverbPhrase }
  , -- | The object of the preposition with its own modifiers and phrases:
    -- | "rapidity" with "the" and "of vibration" in "upon the rapidity of
    -- | vibration." It stands on the phrase's horizontal (section 2.8); a
    -- | compound object, "Egypt, India, and the United States", opens as
    -- | a fork from it (section 2.13).
    object ∷ Nominal
  , -- | The adverbs that modify the whole phrase: "only" in "Genius can
    -- | breathe freely only in the atmosphere of freedom." Each hangs
    -- | below the phrase's junction on a slant parallel to the
    -- | preposition's, the first from the junction itself or, set off as
    -- | far as its word needs, joined to it by a short stroke (section
    -- | 2.8).
    phraseModifiers ∷ Array AdverbPhrase
  }

derive instance Eq PrepPhrase

instance Show PrepPhrase where
  show (PrepPhrase phrase) = shownWith "PrepPhrase" (show phrase)

-- | The nominal; shared modifiers on one noun phrase refused (ruling 2).
mkNominal
  ∷ ∀ r
  . { conjuncts ∷ Compound NounPhrase, shared ∷ Array NounModifier }
  → Either (Variant (CompoundErrors r)) Nominal
mkNominal nominal =
  refusedCompound (Nominal nominal) (sharedFailures nominal)
  where
  sharedFailures { conjuncts, shared } = case conjuncts of
    Single _ | not (Array.null shared) → [ SharedOnSingle ]
    _ → []

-- | One noun phrase, which nothing is shared with.
singleNominal ∷ NounPhrase → Nominal
singleNominal phrase = Nominal { conjuncts: Single phrase, shared: [] }

nominalConjuncts ∷ Nominal → Compound NounPhrase
nominalConjuncts (Nominal nominal) = nominal.conjuncts

nominalShared ∷ Nominal → Array NounModifier
nominalShared (Nominal nominal) = nominal.shared

-- | The modifier's own word, without the words that modify it: for a
-- | phrase, its preposition; for a coordination, its first item's.
nounModifierWord ∷ NounModifier → String
nounModifierWord modifier = case modifier of
  Article word → word
  Adjective (AdjectivePhrase adjective) → adjective.word
  AttributiveNoun word → word
  Prepositional (PrepPhrase phrase) → phrase.preposition.word
  Coordinate coordinated → nounModifierWord coordinated.first
  Possessive possessive → possessiveLabel possessive

-- | The written words of the conjuncts and their joiners, then of the
-- | shared modifiers, in tree order.
nominalWords ∷ Nominal → Array String
nominalWords (Nominal nominal) =
  compoundWords nounPhraseWords nominal.conjuncts
    <> (nounModifierWords =<< nominal.shared)

-- | The head's words, each modifier's in turn, then the appositive's, in
-- | tree order.
nounPhraseWords ∷ NounPhrase → Array String
nounPhraseWords phrase =
  appositiveWords { head: phrase.head, modifiers: phrase.modifiers }
    <> maybe [] appositiveWords phrase.appositive

-- | The modifier's own word, then every word that modifies it, in tree
-- | order; a coordination's items with their written joiners, an
-- | understood joiner not counted.
nounModifierWords ∷ NounModifier → Array String
nounModifierWords modifier = case modifier of
  Article word → [ word ]
  Adjective adjective → adjectivePhraseWords adjective
  AttributiveNoun word → [ word ]
  Prepositional phrase → prepPhraseWords phrase
  Coordinate coordinated → coordinatedWords nounModifierWords coordinated
  Possessive possessive → possessiveWords possessive

-- | The preposition and its adverbs, the object's words, then the
-- | adverbs of the whole phrase, in tree order.
prepPhraseWords ∷ PrepPhrase → Array String
prepPhraseWords (PrepPhrase phrase) = [ phrase.preposition.word ]
  <> (adverbPhraseWords =<< phrase.preposition.modifiers)
  <> nominalWords phrase.object
  <> (adverbPhraseWords =<< phrase.phraseModifiers)

-- | The head's words, then each modifier's in turn.
appositiveWords ∷ Appositive → Array String
appositiveWords phrase = headWords phrase.head
  <> (nounModifierWords =<< phrase.modifiers)

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
