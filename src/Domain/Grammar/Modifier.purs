-- | What modifies a noun phrase, the noun phrase itself and the nominal a
-- | phrase holds as its object; a verb's modifiers are in
-- | `Domain.Grammar.VerbModifier`. The constructors name the category of
-- | the modifier, each type holding only those its position allows. An
-- | adjective, an adverb or a preposition may carry adverbs to any depth
-- | (notation reference 2.7, `Domain.Grammar.Adverb`, re-exported here),
-- | a phrase's object its own modifiers and phrases (2.8), and it may be
-- | compound (2.13); modifiers may be coordinated (2.13, P2-T04b). A noun
-- | phrase may carry an appositive, simple or compound (2.17, P2-T05 and
-- | P2-T05b). The words of each are in `Domain.Grammar.NounWords`.
module Domain.Grammar.Modifier
  ( NounPhrase
  , AppositivePhrase
  , Appositive(..)
  , CompoundAppositive
  , Nominal
  , NounModifier(..)
  , PrepPhrase(..)
  , mkNominal
  , singleNominal
  , nominalConjuncts
  , nominalShared
  , appositiveConjuncts
  , appositiveFailureAt
  , module Exports
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.FoldableWithIndex (foldMapWithIndex)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Grammar.Adverb (AdjectivePhrase, AdverbPhrase)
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
  , Joiner
  , compoundItems
  , refusedCompound
  )
import Domain.Grammar.Head (Head)
import Domain.Grammar.Possessive (Possessive)

-- | A head and the modifiers hanging from it, in the author's order.
-- |
-- | - `head`: the word the phrase is about, a noun or a pronoun: "rain" in
-- |   "The cold November rain is falling." It is written on the baseline
-- |   (notation reference, section 2.1), or, as a phrase's object, on the
-- |   phrase's horizontal (section 2.8).
-- | - `modifiers`: the words and phrases that describe the head: "The",
-- |   "cold" and "November" in the same sentence. Each hangs on a slant
-- |   under the head (notation reference, sections 2.6 and 2.8).
-- | - `appositive`: what names the head again, if anything: "the beloved
-- |   disciple" in "John, the beloved disciple, lay on his Master's
-- |   breast.", or "brain, blood, and breath" after "wicks". It stands
-- |   after the head on the same line, in parentheses (section 2.17).
type NounPhrase =
  { head ∷ Head
  , modifiers ∷ Array NounModifier
  , appositive ∷ Maybe Appositive
  }

-- | A noun phrase that names another again: a head and its modifiers,
-- | with no appositive of its own (P2-T05 ruling 4).
type AppositivePhrase = { head ∷ Head, modifiers ∷ Array NounModifier }

-- | What names a noun phrase's head again.
data Appositive
  -- | One noun phrase, written after the head in parentheses, its
  -- | modifiers under it: "the beloved disciple" (2.17, P2-T05).
  = SimpleAppositive AppositivePhrase
  -- | Noun phrases joined by conjunctions, drawn as a fork in large
  -- | parentheses: "brain, blood, and breath" after "wicks" (2.17,
  -- | P2-T05b).
  | CompoundAppositive CompoundAppositive

derive instance Eq Appositive

instance Show Appositive where
  show appositive = case appositive of
    SimpleAppositive phrase → shownWith "SimpleAppositive" (show phrase)
    CompoundAppositive compound →
      shownWith "CompoundAppositive" (show compound)

-- | Two or more noun phrases, each with no appositive of its own, each
-- | later one with the joiner in the gap before it, and the modifiers
-- | they share: "the" and "ancient" in "the ancient port and fortress".
-- | It has no correlative, which no source draws (P2-T05b ruling 5).
type CompoundAppositive =
  { first ∷ AppositivePhrase
  , rest ∷ NonEmptyArray { joiner ∷ Joiner, item ∷ AppositivePhrase }
  , shared ∷ Array NounModifier
  }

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

-- | The nominal, or every failure (ruling 2): shared modifiers on one
-- | noun phrase, and a compound appositive on a conjunct of a
-- | coordination, at its path (P2-T05b ruling 5).
mkNominal
  ∷ ∀ r
  . { conjuncts ∷ Compound NounPhrase, shared ∷ Array NounModifier }
  → Either (Variant (CompoundErrors r)) Nominal
mkNominal nominal =
  refusedCompound (Nominal nominal) (nominalFailures nominal)

-- | One noun phrase, which nothing is shared with.
singleNominal ∷ NounPhrase → Nominal
singleNominal phrase = Nominal { conjuncts: Single phrase, shared: [] }

nominalConjuncts ∷ Nominal → Compound NounPhrase
nominalConjuncts (Nominal nominal) = nominal.conjuncts

nominalShared ∷ Nominal → Array NounModifier
nominalShared (Nominal nominal) = nominal.shared

-- | A compound appositive's noun phrases in source order.
appositiveConjuncts ∷ CompoundAppositive → NonEmptyArray AppositivePhrase
appositiveConjuncts compound =
  NonEmptyArray.cons compound.first (map _.item compound.rest)

-- | The noun phrase, a conjunct at the index given, refused if its
-- | appositive is compound; a compound attribute's noun conjuncts are
-- | checked by it too (`Domain.Grammar.PredicateFailures`).
appositiveFailureAt ∷ Int → NounPhrase → Array CompoundFailure
appositiveFailureAt index phrase = case phrase.appositive of
  Just (CompoundAppositive _) → [ CompoundAppositiveOnConjunct index ]
  _ → []

-- | Shared modifiers on one noun phrase; a compound appositive on any
-- | conjunct of a coordination.
nominalFailures
  ∷ { conjuncts ∷ Compound NounPhrase, shared ∷ Array NounModifier }
  → Array CompoundFailure
nominalFailures { conjuncts, shared } = case conjuncts of
  Single _
    | not (Array.null shared) → [ SharedOnSingle ]
    | otherwise → []
  Coordinated _ → conjunctFailures conjuncts

-- | Each conjunct refused whose appositive is compound.
conjunctFailures ∷ Compound NounPhrase → Array CompoundFailure
conjunctFailures conjuncts = foldMapWithIndex appositiveFailureAt
  (NonEmptyArray.toArray (compoundItems conjuncts))

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
