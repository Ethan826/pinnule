-- | Builders of analyses with relative clauses for the tests (P3-T02b):
-- | each value goes through its smart constructor, and a test that builds
-- | an invalid one crashes, naming it.
module Test.RelativeBuilders
  ( relativeOf
  , clauseOf
  , nounPhrase
  , analysisOf
  , single
  , clauseOn
  , partOf
  , phraseOn
  , nounPhraseOn
  , adjectiveComplement
  , nameOf
  , compoundOf
  , refusedByMistake
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (either)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Data.Variant (Variant)
import Domain.Grammar
  ( Analysis
  , Clause
  , ComplementedPart
  , Nominal
  , NounPhrase
  , Predicate
  , Sentence(..)
  , Verb
  , mkComplementedPredicate
  )
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination (Compound(..), Joiner(Conjunction))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( NounModifier(..)
  , PrepPhrase(..)
  , mkNominal
  , plainAdjective
  , singleNominal
  )
import Domain.Grammar.PredicateFailure (PredicateErrors)
import Domain.Grammar.Relative
  ( RelativeClause
  , RelativeErrors
  , mkRelativeClause
  )
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Domain.Grammar.Word (mkNameWord)
import Partial.Unsafe (unsafeCrashWith)

-- | The relative clause, built by its smart constructor.
relativeOf ∷ Clause → RelativeClause
relativeOf clause = either refused identity (mkRelativeClause clause)
  where
  refused ∷ Variant (RelativeErrors ()) → RelativeClause
  refused = refusedByMistake "a relative clause"

-- | A clause of the subject and the one part given.
clauseOf ∷ Nominal → ComplementedPart → Clause
clauseOf subject part = { subject, predicate }
  where
  predicate = either refused identity
    ( mkComplementedPredicate
        { parts: Single part
        , sharedObject: Nothing
        , sharedComplement: Nothing
        , shared: []
        }
    )

  refused ∷ Variant (PredicateErrors ()) → Predicate
  refused = refusedByMistake "a predicate"

nounPhrase ∷ Head → Array NounModifier → NounPhrase
nounPhrase head modifiers = { head, modifiers, appositive: Nothing }

analysisOf ∷ String → Clause → Analysis
analysisOf sentence clause =
  { sentence, alternatives: NonEmptyArray.singleton (SimpleSentence clause) }

single ∷ Head → Array NounModifier → Nominal
single head modifiers = singleNominal (nounPhrase head modifiers)

clauseOn ∷ Clause → NounModifier
clauseOn clause = RelativeClause (relativeOf clause)

partOf
  ∷ Array String
  → Array VerbModifier
  → Maybe Nominal
  → Maybe Complement
  → ComplementedPart
partOf words modifiers directObject complement =
  { verb: verbOf words modifiers, directObject, complement }

verbOf ∷ Array String → Array VerbModifier → Verb
verbOf words modifiers = case NonEmptyArray.fromArray words of
  Just found → { words: found, modifiers }
  Nothing → unsafeCrashWith "a test built a verb of no words"

-- | A phrase on a verb.
phraseOn ∷ String → Nominal → VerbModifier
phraseOn preposition object =
  VerbModifier.Prepositional (phraseWith preposition object)

-- | A phrase on a noun.
nounPhraseOn ∷ String → Nominal → NounModifier
nounPhraseOn preposition object = Prepositional (phraseWith preposition object)

phraseWith ∷ String → Nominal → PrepPhrase
phraseWith preposition object = PrepPhrase
  { preposition: { word: preposition, modifiers: [] }
  , object
  , phraseModifiers: []
  }

adjectiveComplement ∷ String → Complement
adjectiveComplement word =
  Subjective (Single (AdjectiveAttribute (plainAdjective word)))

nameOf ∷ Array String → Head
nameOf words = case NonEmptyArray.fromArray words >>= traverse mkNameWord of
  Just found → Name found
  Nothing → unsafeCrashWith "a test built a name that is not one"

-- | Two noun phrases joined, the second a noun alone.
compoundOf ∷ NounPhrase → String → String → Nominal
compoundOf first joiner second = either (refusedByMistake "a nominal")
  identity
  ( mkNominal
      { conjuncts: Coordinated
          { first
          , rest: NonEmptyArray.singleton
              { joiner: Conjunction joiner
              , item: nounPhrase (Noun second) []
              }
          , correlative: Nothing
          }
      , shared: []
      }
  )

refusedByMistake ∷ ∀ a b. String → a → b
refusedByMistake what _ = unsafeCrashWith ("a test built an invalid " <> what)
