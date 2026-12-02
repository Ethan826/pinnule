-- | A clause of the Phase 1 shape, with no coordination anywhere, as
-- | the older generators build and edit it: one noun phrase for the
-- | subject, one verb and an optional one-phrase object.
module Test.PlainClause
  ( PlainClause
  , plainSentence
  , plainOf
  ) where

import Prelude

import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Domain.Grammar
  ( Sentence(..)
  , Verb
  , predicateParts
  , predicateShared
  , predicateSharedObject
  )
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Modifier
  ( Nominal
  , NounPhrase
  , nominalConjuncts
  , nominalShared
  )
import Test.Compounds (simpleClause)
import Data.Array as Array

type PlainClause =
  { subject ∷ NounPhrase
  , predicate ∷ { verb ∷ Verb, directObject ∷ Maybe NounPhrase }
  }

plainSentence ∷ PlainClause → Sentence
plainSentence clause = SimpleSentence
  ( simpleClause clause.subject clause.predicate.verb
      clause.predicate.directObject
  )

-- | The sentence as a plain clause, if nothing in it is coordinated.
plainOf ∷ Sentence → Maybe PlainClause
plainOf (SimpleSentence clause) = do
  subject ← singleOf clause.subject
  part ← case predicateParts clause.predicate of
    Single part | plainPredicate → Just part
    _ → Nothing
  directObject ← traverse singleOf part.directObject
  pure { subject, predicate: { verb: part.verb, directObject } }
  where
  plainPredicate = Array.null (predicateShared clause.predicate)
    && predicateSharedObject clause.predicate == Nothing

singleOf ∷ Nominal → Maybe NounPhrase
singleOf nominal = case nominalConjuncts nominal of
  Single phrase | Array.null (nominalShared nominal) → Just phrase
  _ → Nothing
