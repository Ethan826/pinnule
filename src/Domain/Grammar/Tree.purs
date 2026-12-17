-- | The grammar's types that refer to one another (P3-T02b ruling 1): a
-- | noun's modifiers may hold a relative clause, a clause holds a
-- | nominal and a predicate, and a predicate holds nominals again.
-- | PureScript refuses a cycle of modules, so these types share this one
-- | module, with their instances; what each does lives in the module that
-- | re-exports it (`Domain.Grammar.Modifier`, `Domain.Grammar.Predicate`,
-- | `Domain.Grammar.Complement`, `Domain.Grammar.VerbModifier`,
-- | `Domain.Grammar.Relative`, `Domain.Grammar`).
-- |
-- | This module exports the constructors of `Nominal`, `Predicate` and
-- | `RelativeClause` so that their smart constructors, in those modules,
-- | can build them; those modules re-export the types alone, and
-- | `negative/` builds against them. PureScript has no private modules,
-- | so nothing but review keeps another module from importing the
-- | constructors from here: only the grammar's own modules do.
module Domain.Grammar.Tree
  ( Clause
  , NounPhrase
  , AppositivePhrase
  , Appositive(..)
  , CompoundAppositive
  , Nominal(..)
  , NounModifier(..)
  , PrepPhrase(..)
  , VerbModifier
  , Attribute(..)
  , Complement(..)
  , Predicate(..)
  , PredicateFields
  , PredicatePart
  , ComplementedPart
  , Verb
  , RelativeClause(..)
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Maybe (Maybe)
import Domain.Grammar.Adverb (AdjectivePhrase, AdverbPhrase)
import Domain.Grammar.Coordination (Compound, Coordinated, Joiner)
import Domain.Grammar.Head (Head)
import Domain.Grammar.Possessive (Possessive)
import Domain.Grammar.VerbModifierOf (VerbModifierOf)

-- | A clause: a subject and what is said about it, "Love" and "conquers"
-- | in "Love conquers." The subject stands left of the subject–predicate
-- | divider, the predicate right of it (notation reference, section 2.2).
type Clause = { subject ∷ Nominal, predicate ∷ Predicate }

-- | A head and the modifiers hanging from it, in the author's order, and
-- | what names the head again, if anything: "rain" with "The", "cold" and
-- | "November" in "The cold November rain is falling." The head is
-- | written on its line, each modifier on a slant under it (sections 2.1,
-- | 2.6 and 2.8), an appositive after it in parentheses (2.17).
type NounPhrase =
  { head ∷ Head
  , modifiers ∷ Array NounModifier
  , appositive ∷ Maybe Appositive
  }

-- | A noun phrase that names another again: a head and its modifiers,
-- | with no appositive of its own (P2-T05 ruling 4).
type AppositivePhrase = { head ∷ Head, modifiers ∷ Array NounModifier }

-- | What names a noun phrase's head again: one noun phrase, "the beloved
-- | disciple" (2.17, P2-T05), or several joined by conjunctions, drawn
-- | as a fork in large parentheses, "brain, blood, and breath" (P2-T05b).
data Appositive
  = SimpleAppositive AppositivePhrase
  | CompoundAppositive CompoundAppositive

-- | Two or more noun phrases, each with no appositive of its own, each
-- | later one with the joiner in the gap before it, and the modifiers
-- | they share: "the" and "ancient" in "the ancient port and fortress".
-- | It has no correlative, which no source draws (P2-T05b ruling 5).
type CompoundAppositive =
  { first ∷ AppositivePhrase
  , rest ∷ NonEmptyArray { joiner ∷ Joiner, item ∷ AppositivePhrase }
  , shared ∷ Array NounModifier
  }

-- | A subject, a direct object or a phrase's object, built by
-- | `Domain.Grammar.Modifier.mkNominal`: one noun phrase or several,
-- | "James and John", drawn as a fork (2.13), and what modifies the whole
-- | coordination, "Every" in "Every stalk, bud, flower, and seed", which
-- | only a coordination has.
newtype Nominal = Nominal
  { conjuncts ∷ Compound NounPhrase
  , shared ∷ Array NounModifier
  }

-- | A modifier of a noun, with its word as written in the sentence: an
-- | article, an adjective with its adverbs, an attributive noun, a
-- | prepositional phrase, each on a slant under its noun (2.6 to 2.8);
-- | modifiers joined by conjunctions (2.13, P2-T04b); a possessive
-- | (P2-T05 ruling 3); or a relative clause, drawn on its own line below
-- | and joined to its noun by a dashed connector (2.19, P3-T02b), "that
-- | touch pitch" in "They that touch pitch will be defiled."
data NounModifier
  = Article String
  | Adjective AdjectivePhrase
  | AttributiveNoun String
  | Prepositional PrepPhrase
  | Coordinate (Coordinated NounModifier)
  | Possessive Possessive
  | RelativeClause RelativeClause
  -- | The relative possessive, any word the analyst writes: "whose" in
  -- | "the man whose mother does not make all mothers interesting". It
  -- | hangs on a slant under its noun, and its clause's connector ends at
  -- | the slant's foot by a short level leg (2.19, P3-T02c ruling 4).
  | RelativePossessive String

-- | A preposition, with the adverbs that modify it alone, on the phrase's
-- | slant; its object, on the phrase's horizontal; and the adverbs that
-- | modify the whole phrase, below its junction (sections 2.7 and 2.8).
newtype PrepPhrase = PrepPhrase
  { preposition ∷ { word ∷ String, modifiers ∷ Array AdverbPhrase }
  , object ∷ Nominal
  , phraseModifiers ∷ Array AdverbPhrase
  }

-- | A modifier of a verb: an adverb with its adverbs, a prepositional
-- | phrase (sections 2.6 to 2.8), or several joined by conjunctions
-- | (2.13, P2-T04b), as `Domain.Grammar.VerbModifierOf` says.
type VerbModifier = VerbModifierOf PrepPhrase

-- | One attribute of a complement: a noun phrase, "life" in "The verb is
-- | the life of the sentence.", or an adjective with its adverbs, "vulgar"
-- | in "Slang is vulgar." (notation reference 2.4, P3-T01 ruling 5).
data Attribute
  = NounAttribute NounPhrase
  | AdjectiveAttribute AdjectivePhrase

-- | A verb's complement: an attribute of the subject, behind a divider
-- | slanting back toward it (2.4), or of the direct object, after the
-- | object behind the same divider (2.5, decision 0002).
data Complement
  = Subjective (Compound Attribute)
  | Objective (Compound Attribute)

-- | What a clause says about its subject, built by the smart constructors
-- | of `Domain.Grammar.Predicate`.
newtype Predicate = Predicate PredicateFields

-- | A predicate's fields: one part or a coordination of parts, opening as
-- | a fork (2.13); the object, the subjective complement and the
-- | modifiers the parts share, if they share any (P2-T04, P3-T01).
type PredicateFields =
  { parts ∷ Compound ComplementedPart
  , sharedObject ∷ Maybe Nominal
  , sharedComplement ∷ Maybe (Compound Attribute)
  , shared ∷ Array VerbModifier
  }

-- | A verb and, if there is one, its direct object, which stands behind
-- | the direct-object divider (2.3).
type PredicatePart = { verb ∷ Verb, directObject ∷ Maybe Nominal }

-- | A predicate part and its complement, if it has one (P3-T01 ruling 1).
type ComplementedPart =
  { verb ∷ Verb
  , directObject ∷ Maybe Nominal
  , complement ∷ Maybe Complement
  }

-- | The verb's words in the author's order, written together on the line
-- | (2.2), and its modifiers, each on a slant under it (2.6, 2.8).
type Verb = { words ∷ NonEmptyArray String, modifiers ∷ Array VerbModifier }

-- | A clause that modifies a noun, holding exactly one relative word
-- | outside the relative clauses nested in it, built by
-- | `Domain.Grammar.Relative.mkRelativeClause` (P3-T02b ruling 1).
newtype RelativeClause = CheckedRelativeClause Clause

derive instance Eq Appositive
derive instance Eq Nominal
derive instance Eq NounModifier
derive instance Eq PrepPhrase
derive instance Eq Attribute
derive instance Eq Complement
derive instance Eq Predicate
derive instance Eq RelativeClause

instance Show Appositive where
  show appositive = case appositive of
    SimpleAppositive phrase → shownWith "SimpleAppositive" (show phrase)
    CompoundAppositive compound →
      shownWith "CompoundAppositive" (show compound)

instance Show Nominal where
  show (Nominal nominal) = shownWith "Nominal" (show nominal)

instance Show NounModifier where
  show modifier = case modifier of
    Article word → shownWith "Article" (show word)
    Adjective adjective → shownWith "Adjective" (show adjective)
    AttributiveNoun word → shownWith "AttributiveNoun" (show word)
    Prepositional phrase → shownWith "Prepositional" (show phrase)
    Coordinate coordinated → shownWith "Coordinate" (show coordinated)
    Possessive possessive → shownWith "Possessive" (show possessive)
    RelativeClause clause → shownWith "RelativeClause" (show clause)
    RelativePossessive word → shownWith "RelativePossessive" (show word)

instance Show PrepPhrase where
  show (PrepPhrase phrase) = shownWith "PrepPhrase" (show phrase)

instance Show Attribute where
  show attribute = case attribute of
    NounAttribute phrase → shownWith "NounAttribute" (show phrase)
    AdjectiveAttribute adjective →
      shownWith "AdjectiveAttribute" (show adjective)

instance Show Complement where
  show complement = case complement of
    Subjective attributes → shownWith "Subjective" (show attributes)
    Objective attributes → shownWith "Objective" (show attributes)

instance Show Predicate where
  show (Predicate predicate) = "(Predicate " <> show predicate <> ")"

instance Show RelativeClause where
  show (CheckedRelativeClause clause) = show clause

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
