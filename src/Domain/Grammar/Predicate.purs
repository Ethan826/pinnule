-- | A clause's predicate, re-exported by `Domain.Grammar`: one part or a
-- | coordination of parts (P2-T04), each a verb with its object and its
-- | complement (P3-T01), and what the parts share. Built by `mkPredicate`
-- | for parts with no complement, as Phase 2 and the bridge build them,
-- | or by `mkComplementedPredicate`; each refuses what a predicate may not
-- | hold (`Domain.Grammar.PredicateFailures`).
module Domain.Grammar.Predicate
  ( Predicate
  , PredicatePart
  , ComplementedPart
  , PredicateFields
  , Verb
  , mkPredicate
  , mkComplementedPredicate
  , simplePredicate
  , predicateParts
  , predicateComplementedParts
  , predicateSharedObject
  , predicateSharedComplement
  , predicateShared
  , predicateWords
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either)
import Data.Maybe (Maybe(..), maybe)
import Data.Variant (Variant)
import Domain.Grammar.Complement (Attribute, Complement, attributeWords)
import Domain.Grammar.Complement (complementWords) as Complement
import Domain.Grammar.Coordination
  ( Compound(..)
  , CompoundErrors
  , compoundWords
  , mapCompound
  , refusedCompound
  )
import Domain.Grammar.Modifier (Nominal)
import Domain.Grammar.NounWords (nominalWords)
import Domain.Grammar.PredicateFailure (PredicateErrors, refusedPredicate)
import Domain.Grammar.PredicateFailures (compoundFailures, predicateFailures)
import Domain.Grammar.VerbModifier (VerbModifier, verbModifierWords)

-- | What the clause says about its subject. Built by `mkPredicate`,
-- | `mkComplementedPredicate`, or `simplePredicate` for one part.
-- |
-- | - `parts`: one verb with its object and complement, or a coordination
-- |   of several: "study and recite" in "James and John study and recite
-- |   grammar and arithmetic." A coordination opens as a fork after the
-- |   divider (notation reference, section 2.13).
-- | - `sharedObject`: the object of every part, if the parts share one:
-- |   "grammar and arithmetic" in the same sentence. The fork closes again
-- |   before it, behind the direct-object divider (section 2.13).
-- | - `sharedComplement`: the subjective complement of every part, if the
-- |   parts share one: "delicious" in "The apple tastes and smells
-- |   delicious." The fork closes again before it, behind the complement
-- |   divider (P3-T01 ruling 4).
-- | - `shared`: the modifiers of every part: "On Sundays" in "On Sundays
-- |   the villagers rested and prayed." Each hangs from the merged
-- |   segment between the divider and the fork (section 2.13).
newtype Predicate = Predicate PredicateFields

-- | A predicate's fields, as `mkComplementedPredicate` takes them.
type PredicateFields =
  { parts ∷ Compound ComplementedPart
  , sharedObject ∷ Maybe Nominal
  , sharedComplement ∷ Maybe (Compound Attribute)
  , shared ∷ Array VerbModifier
  }

derive instance Eq Predicate

instance Show Predicate where
  show (Predicate predicate) = "(Predicate " <> show predicate <> ")"

-- | A verb and, if there is one, its direct object.
-- |
-- | - `verb`: the verb with its own modifiers: "fall quietly" in "The
-- |   leaves fall quietly." It is written on the baseline right of the
-- |   subject–predicate divider (notation reference, section 2.2), or on
-- |   its own line of a fork.
-- | - `directObject`: what receives the action, if there is one:
-- |   "writing" in "Clear thinking makes clear writing." It stands behind
-- |   the direct-object divider (notation reference, section 2.3).
type PredicatePart =
  { verb ∷ Verb
  , directObject ∷ Maybe Nominal
  }

-- | A predicate part and its complement, if it has one: "vulgar" in
-- | "Slang is vulgar.", subjective; "queen" in "They made Victoria
-- | queen.", objective (P3-T01 ruling 1).
type ComplementedPart =
  { verb ∷ Verb
  , directObject ∷ Maybe Nominal
  , complement ∷ Maybe Complement
  }

-- | The verb's words in the order the author gives them, which is the
-- | order they are drawn in, and the words that modify the verb.
-- |
-- | - `words`: the verb, one word or several: "is falling" in "The cold
-- |   November rain is falling." The words are written together on the
-- |   baseline (notation reference, section 2.2).
-- | - `modifiers`: the modifiers of the verb, adverbs and prepositional
-- |   phrases: "quietly" in "The leaves fall quietly." Each hangs on a
-- |   slant under the verb (notation reference, sections 2.6 and 2.8).
type Verb =
  { words ∷ NonEmptyArray String
  , modifiers ∷ Array VerbModifier
  }

-- | A predicate of parts with no complement, or every failure (P2-T04
-- | ruling 2): a shared object or shared modifiers on a single part, and
-- | a shared object beside any part's own object, each at its path.
mkPredicate
  ∷ ∀ r
  . { parts ∷ Compound PredicatePart
    , sharedObject ∷ Maybe Nominal
    , shared ∷ Array VerbModifier
    }
  → Either (Variant (CompoundErrors r)) Predicate
mkPredicate predicate = refusedCompound (Predicate fields)
  (compoundFailures fields)
  where
  fields =
    { parts: mapCompound withoutComplement predicate.parts
    , sharedObject: predicate.sharedObject
    , sharedComplement: Nothing
    , shared: predicate.shared
    }

-- | The predicate, or every failure, a compound's and a complement's,
-- | each at its path (P3-T01 ruling 2).
mkComplementedPredicate
  ∷ ∀ r. PredicateFields → Either (Variant (PredicateErrors r)) Predicate
mkComplementedPredicate fields =
  refusedPredicate (Predicate fields) (predicateFailures fields)

-- | One part with no complement, with nothing shared.
simplePredicate ∷ PredicatePart → Predicate
simplePredicate part = Predicate
  { parts: Single (withoutComplement part)
  , sharedObject: Nothing
  , sharedComplement: Nothing
  , shared: []
  }

-- | Each part's verb and object, without its complement, as Phase 2 and
-- | the bridge read them.
predicateParts ∷ Predicate → Compound PredicatePart
predicateParts (Predicate predicate) = mapCompound partOnly predicate.parts
  where
  partOnly part = { verb: part.verb, directObject: part.directObject }

-- | Each part with its complement.
predicateComplementedParts ∷ Predicate → Compound ComplementedPart
predicateComplementedParts (Predicate predicate) = predicate.parts

predicateSharedObject ∷ Predicate → Maybe Nominal
predicateSharedObject (Predicate predicate) = predicate.sharedObject

predicateSharedComplement ∷ Predicate → Maybe (Compound Attribute)
predicateSharedComplement (Predicate predicate) = predicate.sharedComplement

predicateShared ∷ Predicate → Array VerbModifier
predicateShared (Predicate predicate) = predicate.shared

-- | The parts' written words with their joiners, then the shared object's,
-- | the shared complement's and the shared modifiers', in tree order.
predicateWords ∷ Predicate → Array String
predicateWords (Predicate predicate) =
  compoundWords partWords predicate.parts
    <> maybe [] nominalWords predicate.sharedObject
    <> maybe [] attributeWords predicate.sharedComplement
    <> (verbModifierWords =<< predicate.shared)

-- | The verb's words, its modifiers', its object's and its complement's.
partWords ∷ ComplementedPart → Array String
partWords part = NonEmptyArray.toArray part.verb.words
  <> (verbModifierWords =<< part.verb.modifiers)
  <> maybe [] nominalWords part.directObject
  <> maybe [] Complement.complementWords part.complement

-- | The part, with no complement.
withoutComplement ∷ PredicatePart → ComplementedPart
withoutComplement part =
  { verb: part.verb, directObject: part.directObject, complement: Nothing }
