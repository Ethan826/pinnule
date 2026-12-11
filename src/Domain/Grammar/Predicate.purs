-- | A clause's predicate, re-exported by `Domain.Grammar`: one part or a
-- | coordination of parts (P2-T04), each a verb with its object and its
-- | complement (P3-T01), and what the parts share. Built by `mkPredicate`
-- | for parts with no complement, as Phase 2 and the bridge build them,
-- | or by `mkComplementedPredicate`; each refuses what a predicate may not
-- | hold (`Domain.Grammar.PredicateFailures`). The types are declared with
-- | a noun's in `Domain.Grammar.Tree`, since a noun may carry a relative
-- | clause (P3-T02b ruling 1); this module re-exports them, the
-- | predicate's constructor hidden.
module Domain.Grammar.Predicate
  ( mkPredicate
  , mkComplementedPredicate
  , simplePredicate
  , predicateParts
  , predicateComplementedParts
  , predicateSharedObject
  , predicateSharedComplement
  , predicateShared
  , module Exports
  ) where

import Data.Either (Either)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Grammar.Coordination
  ( Compound(..)
  , CompoundErrors
  , mapCompound
  , refusedCompound
  )
import Domain.Grammar.PredicateFailure (PredicateErrors, refusedPredicate)
import Domain.Grammar.PredicateFailures (compoundFailures, predicateFailures)
import Domain.Grammar.Tree
  ( Attribute
  , ComplementedPart
  , Nominal
  , Predicate(..)
  , PredicateFields
  , PredicatePart
  , VerbModifier
  )
import Domain.Grammar.Tree
  ( ComplementedPart
  , Predicate
  , PredicateFields
  , PredicatePart
  , Verb
  ) as Exports
import Domain.Grammar.TreeWords (predicateWords) as Exports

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

-- | The part, with no complement.
withoutComplement ∷ PredicatePart → ComplementedPart
withoutComplement part =
  { verb: part.verb, directObject: part.directObject, complement: Nothing }
