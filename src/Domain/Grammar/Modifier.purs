-- | What modifies a noun phrase, the noun phrase itself and the nominal a
-- | phrase holds as its object; a verb's modifiers are in
-- | `Domain.Grammar.VerbModifier`. The constructors name the category of
-- | the modifier, each type holding only those its position allows. An
-- | adjective, an adverb or a preposition may carry adverbs to any depth
-- | (notation reference 2.7, `Domain.Grammar.Adverb`, re-exported here),
-- | a phrase's object its own modifiers and phrases (2.8), and it may be
-- | compound (2.13); modifiers may be coordinated (2.13, P2-T04b). A noun
-- | phrase may carry an appositive, simple or compound (2.17, P2-T05 and
-- | P2-T05b), and a relative clause (2.19, P3-T02b). The types are
-- | declared with the clause's in `Domain.Grammar.Tree`, since a relative
-- | clause holds a clause; this module re-exports them, the nominal's
-- | constructor hidden, and builds the nominal. The words of each are in
-- | `Domain.Grammar.NounWords`.
module Domain.Grammar.Modifier
  ( mkNominal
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
  , compoundItems
  , refusedCompound
  )
import Domain.Grammar.Tree
  ( Appositive(..)
  , AppositivePhrase
  , CompoundAppositive
  , Nominal(..)
  , NounModifier
  , NounPhrase
  )
import Domain.Grammar.Tree
  ( Appositive(..)
  , AppositivePhrase
  , CompoundAppositive
  , Nominal
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  ) as Exports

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
