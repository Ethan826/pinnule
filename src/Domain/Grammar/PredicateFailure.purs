-- | What a predicate may not hold, named by its path from the predicate's
-- | own place in the format: a compound's failures (P2-T04 ruling 2) and
-- | a complement's (P3-T01 ruling 2), and an attribute's, at its path
-- | inside the complement (correction 2, F2). Each part is counted from 0;
-- | `Nothing` names a predicate of one part, whose fields are its own.
module Domain.Grammar.PredicateFailure
  ( PredicateFailure(..)
  , ComplementPlace(..)
  , PredicateErrors
  , predicateFailurePath
  , refusedPredicate
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe, maybe)
import Data.Variant (Variant, inj)
import Domain.Grammar.Coordination (CompoundFailure, compoundFailurePath)
import Type.Proxy (Proxy(..))

data PredicateFailure
  -- | What a compound may not hold (`Domain.Grammar.Coordination`).
  = CompoundRefused CompoundFailure
  -- | An objective complement on a part with no direct object.
  | ObjectiveWithoutObject (Maybe Int)
  -- | A subjective complement on a part with a direct object, its own or
  -- | a shared one.
  | SubjectiveBesideObject (Maybe Int)
  -- | A part's own subjective complement beside a shared complement.
  | SubjectiveBesideShared Int
  -- | A part's own objective complement beside a shared complement.
  | ObjectiveBesideShared Int
  -- | A part's own direct object beside a shared complement, which, being
  -- | subjective, takes no object.
  | ObjectBesideSharedComplement Int
  -- | An objective complement on a part of a predicate whose parts share
  -- | their object, which no tranche draws yet.
  | ObjectiveOnSharedObject Int
  -- | A shared complement on a predicate of one part.
  | SharedComplementOnSingle
  -- | A shared complement beside a shared object.
  | SharedComplementBesideSharedObject
  -- | What a compound attribute may not hold, as a compound nominal may
  -- | not: a compound appositive on a noun conjunct (P2-T05b ruling 5;
  -- | P3-T01 correction 2, F2).
  | AttributeRefused ComplementPlace CompoundFailure

derive instance Eq PredicateFailure

-- | Where an attribute stands: a part's subjective or objective
-- | complement, the part counted as for the other failures, or the
-- | complement the parts share.
data ComplementPlace
  = PartSubjective (Maybe Int)
  | PartObjective (Maybe Int)
  | SharedAttributes

derive instance Eq ComplementPlace

instance Show ComplementPlace where
  show place = case place of
    PartSubjective at → shownWith "PartSubjective" (show at)
    PartObjective at → shownWith "PartObjective" (show at)
    SharedAttributes → "SharedAttributes"

instance Show PredicateFailure where
  show failure = case failure of
    CompoundRefused refused → shownWith "CompoundRefused" (show refused)
    ObjectiveWithoutObject at → shownWith "ObjectiveWithoutObject" (show at)
    SubjectiveBesideObject at → shownWith "SubjectiveBesideObject" (show at)
    SubjectiveBesideShared at → shownWith "SubjectiveBesideShared" (show at)
    ObjectiveBesideShared at → shownWith "ObjectiveBesideShared" (show at)
    ObjectBesideSharedComplement at →
      shownWith "ObjectBesideSharedComplement" (show at)
    ObjectiveOnSharedObject at →
      shownWith "ObjectiveOnSharedObject" (show at)
    SharedComplementOnSingle → "SharedComplementOnSingle"
    SharedComplementBesideSharedObject → "SharedComplementBesideSharedObject"
    AttributeRefused place refused → shownAttributeRefused place refused

-- | Every failure found in one predicate.
type PredicateErrors r =
  (predicateFailure ∷ NonEmptyArray PredicateFailure | r)

subjectiveKey ∷ String
subjectiveKey = "subjectiveComplement"

objectiveKey ∷ String
objectiveKey = "objectiveComplement"

sharedComplementKey ∷ String
sharedComplementKey = "sharedComplement"

-- | Where the failure is, from the predicate's own path.
predicateFailurePath ∷ PredicateFailure → String
predicateFailurePath failure = case failure of
  CompoundRefused refused → compoundFailurePath refused
  ObjectiveWithoutObject at → partField at objectiveKey
  SubjectiveBesideObject at → partField at subjectiveKey
  SubjectiveBesideShared at → conjunctField at subjectiveKey
  ObjectiveBesideShared at → conjunctField at objectiveKey
  ObjectBesideSharedComplement at → conjunctField at "directObject"
  ObjectiveOnSharedObject at → conjunctField at objectiveKey
  SharedComplementOnSingle → sharedComplementKey
  SharedComplementBesideSharedObject → sharedComplementKey
  AttributeRefused place refused → attributePath place refused

-- | The value, unless any failure was found.
refusedPredicate
  ∷ ∀ r a. a → Array PredicateFailure → Either (Variant (PredicateErrors r)) a
refusedPredicate value failures =
  maybe (Right value) refuse (NonEmptyArray.fromArray failures)
  where
  refuse found = Left (inj (Proxy ∷ Proxy "predicateFailure") found)

-- | Where a compound attribute's failure is: its path inside the place
-- | the attribute stands in.
attributePath ∷ ComplementPlace → CompoundFailure → String
attributePath place refused =
  placePath place <> "." <> compoundFailurePath refused

-- | The path of the place an attribute stands in.
placePath ∷ ComplementPlace → String
placePath place = case place of
  PartSubjective at → partField at subjectiveKey
  PartObjective at → partField at objectiveKey
  SharedAttributes → sharedComplementKey

-- | A field of the one part, or of a conjunct.
partField ∷ Maybe Int → String → String
partField at name = maybe name (flip conjunctField name) at

-- | A field of the conjunct counted from 0.
conjunctField ∷ Int → String → String
conjunctField index name = "conjuncts[" <> show index <> "]." <> name

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"

-- | How `show` writes `AttributeRefused` with its two arguments.
shownAttributeRefused ∷ ComplementPlace → CompoundFailure → String
shownAttributeRefused place refused =
  shownWith "AttributeRefused" (show place <> " " <> show refused)
