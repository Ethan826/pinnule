-- | Builders for compound analyses written by hand in tests: a nominal
-- | and a predicate from their parts, which the tests know to be valid,
-- | and a clause of the Phase 1 shape.
module Test.Compounds
  ( coordinatedOf
  , conjunction
  , understood
  , nominalOf
  , single
  , predicateOf
  , partOf
  , simpleClause
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Either (Either, fromRight')
import Data.Maybe (Maybe)
import Data.Variant (Variant)
import Domain.Grammar
  ( Clause
  , Predicate
  , PredicatePart
  , Verb
  , mkPredicate
  , simplePredicate
  )
import Domain.Grammar.Coordination (Compound(..), CompoundErrors, Joiner(..))
import Domain.Grammar.Modifier
  ( Nominal
  , NounModifier
  , NounPhrase
  , mkNominal
  , singleNominal
  )
import Domain.Grammar.VerbModifier (VerbModifier)
import Partial.Unsafe (unsafeCrashWith)

-- | A coordination of the first item and each later one after its
-- | joiner, with the correlative given.
coordinatedOf
  ∷ ∀ a
  . Maybe String
  → a
  → NonEmptyArray { joiner ∷ Joiner, item ∷ a }
  → Compound a
coordinatedOf correlative first rest =
  Coordinated { first, rest, correlative }

-- | A written conjunction before the item.
conjunction ∷ ∀ a. String → a → { joiner ∷ Joiner, item ∷ a }
conjunction word item = { joiner: Conjunction word, item }

-- | An understood conjunction before the item.
understood ∷ ∀ a. String → a → { joiner ∷ Joiner, item ∷ a }
understood word item = { joiner: Understood word, item }

-- | The nominal, which the test knows to be valid.
nominalOf ∷ Compound NounPhrase → Array NounModifier → Nominal
nominalOf conjuncts shared = built (mkNominal { conjuncts, shared })

single ∷ NounPhrase → Nominal
single = singleNominal

-- | The predicate, which the test knows to be valid.
predicateOf
  ∷ Compound PredicatePart → Maybe Nominal → Array VerbModifier → Predicate
predicateOf parts sharedObject shared =
  built (mkPredicate { parts, sharedObject, shared })

partOf ∷ Verb → Maybe Nominal → PredicatePart
partOf verb directObject = { verb, directObject }

-- | A clause of one noun phrase, one verb and an object, if any.
simpleClause ∷ NounPhrase → Verb → Maybe NounPhrase → Clause
simpleClause subject verb directObject =
  { subject: singleNominal subject
  , predicate: simplePredicate
      { verb, directObject: map singleNominal directObject }
  }

-- | The value built; a refusal is a mistake in the test.
built ∷ ∀ a. Either (Variant (CompoundErrors ())) a → a
built = fromRight' refusedByMistake
  where
  refusedByMistake _ = unsafeCrashWith "a test built an invalid compound"
