-- | The checks `Domain.Grammar.Predicate`'s smart constructors make: a
-- | compound's (P2-T04 ruling 2), a complement's (P3-T01 ruling 2), and
-- | a compound attribute's, as a compound nominal's (correction 2, F2).
module Domain.Grammar.PredicateFailures
  ( compoundFailures
  , predicateFailures
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.FoldableWithIndex (foldMapWithIndex)
import Data.Maybe (Maybe(..), isJust, maybe)
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination
  ( Compound(..)
  , CompoundFailure(..)
  , compoundItems
  )
import Domain.Grammar.Modifier (Nominal, appositiveFailureAt)
import Domain.Grammar.PredicateFailure
  ( ComplementPlace(..)
  , PredicateFailure(..)
  )
import Domain.Grammar.VerbModifier (VerbModifier)

-- | What the checks read of a part.
type CheckedPart r =
  { directObject ∷ Maybe Nominal, complement ∷ Maybe Complement | r }

-- | The fields the checks read, of a predicate whose parts may hold more.
type Checked r =
  { parts ∷ Compound (CheckedPart r)
  , sharedObject ∷ Maybe Nominal
  , sharedComplement ∷ Maybe (Compound Attribute)
  , shared ∷ Array VerbModifier
  }

-- | Whether the parts share an object, and a complement.
type Shares = { object ∷ Boolean, complement ∷ Boolean }

-- | Every failure of the predicate, a compound's first, then each part's
-- | complement's in order, then the shared complement's, then what each
-- | attribute holds, the parts' in order and then the shared one's.
predicateFailures ∷ ∀ r. Checked r → Array PredicateFailure
predicateFailures predicate =
  map CompoundRefused (compoundFailures predicate)
    <> partsFailures predicate
    <> sharedComplementFailures predicate
    <> attributesFailures predicate

-- | What a compound predicate may not hold: a shared object or shared
-- | modifiers on a single part, and a shared object beside any part's own.
compoundFailures ∷ ∀ r. Checked r → Array CompoundFailure
compoundFailures predicate = case predicate.parts of
  Single _ → singleFailures predicate.sharedObject predicate.shared
  Coordinated _ → besideOwn
  where
  parts = NonEmptyArray.toArray (compoundItems predicate.parts)
  besideOwn
    | isJust predicate.sharedObject = foldMapWithIndex ownObjectAt parts
    | otherwise = []

-- | Each part's complement refused where it cannot stand: on a single
-- | part counted as `Nothing`, on a conjunct by its index.
partsFailures ∷ ∀ r. Checked r → Array PredicateFailure
partsFailures predicate = case predicate.parts of
  Single part → complementFailures shares Nothing part
  Coordinated _ → foldMapWithIndex conjunctFailures parts
  where
  parts = NonEmptyArray.toArray (compoundItems predicate.parts)
  shares =
    { object: isJust predicate.sharedObject
    , complement: isJust predicate.sharedComplement
    }
  conjunctFailures index part = complementFailures shares (Just index) part

-- | A shared complement on a single part, or beside a shared object.
sharedComplementFailures ∷ ∀ r. Checked r → Array PredicateFailure
sharedComplementFailures predicate =
  case predicate.sharedComplement, predicate.parts of
    Nothing, _ → []
    Just _, Single _ → [ SharedComplementOnSingle ]
    Just _, Coordinated _ → besideObject
  where
  besideObject
    | isJust predicate.sharedObject = [ SharedComplementBesideSharedObject ]
    | otherwise = []

-- | The part's complement refused: beside a shared complement, the part's
-- | own complement and object; otherwise, a subjective complement beside
-- | any object, and an objective one with none of its own or beside a
-- | shared one.
complementFailures
  ∷ ∀ r. Shares → Maybe Int → CheckedPart r → Array PredicateFailure
complementFailures shares at part
  | shares.complement = maybe [] (besideSharedComplement part) at
  | otherwise = maybe [] (ownFailures shares at ownObject) part.complement
      where
      ownObject = isJust part.directObject

-- | The part's own complement and object, each refused beside a shared
-- | complement.
besideSharedComplement
  ∷ ∀ r. CheckedPart r → Int → Array PredicateFailure
besideSharedComplement part index =
  maybe [] ownComplement part.complement <> ownObject
  where
  ownComplement complement = case complement of
    Subjective _ → [ SubjectiveBesideShared index ]
    Objective _ → [ ObjectiveBesideShared index ]
  ownObject
    | isJust part.directObject = [ ObjectBesideSharedComplement index ]
    | otherwise = []

-- | A complement refused by its kind and the objects beside it.
ownFailures
  ∷ Shares → Maybe Int → Boolean → Complement → Array PredicateFailure
ownFailures shares at ownObject complement = case complement of
  Subjective _ → subjectiveFailures besideObject at
  Objective _ → objectiveFailures shares.object ownObject at
  where
  besideObject = ownObject || shares.object

-- | A subjective complement beside an object.
subjectiveFailures ∷ Boolean → Maybe Int → Array PredicateFailure
subjectiveFailures besideObject at
  | besideObject = [ SubjectiveBesideObject at ]
  | otherwise = []

-- | An objective complement on a conjunct beside a shared object, or on
-- | a part with no object of its own.
objectiveFailures ∷ Boolean → Boolean → Maybe Int → Array PredicateFailure
objectiveFailures sharedObject ownObject at = case at of
  Just index | sharedObject → [ ObjectiveOnSharedObject index ]
  _
    | ownObject → []
    | otherwise → [ ObjectiveWithoutObject at ]

-- | A single part's shared object and shared modifiers, each refused.
singleFailures
  ∷ Maybe Nominal → Array VerbModifier → Array CompoundFailure
singleFailures sharedObject shared =
  (if isJust sharedObject then [ SharedObjectOnSingle ] else [])
    <> (if Array.null shared then [] else [ SharedOnSingle ])

-- | The part refused if it has an object of its own beside a shared one.
ownObjectAt ∷ ∀ r. Int → CheckedPart r → Array CompoundFailure
ownObjectAt index part
  | isJust part.directObject = [ SharedObjectBesideOwn index ]
  | otherwise = []

-- | Each attribute's failures, at the place it stands: each part's, then
-- | the shared one's.
attributesFailures ∷ ∀ r. Checked r → Array PredicateFailure
attributesFailures predicate = case predicate.parts of
  Single part → partAttributes Nothing part
  Coordinated _ → coordinatedAttributes predicate

-- | The attributes of each conjunct, then of the shared complement.
coordinatedAttributes ∷ ∀ r. Checked r → Array PredicateFailure
coordinatedAttributes predicate =
  foldMapWithIndex (partAttributes <<< Just) parts
    <> maybe [] (placed SharedAttributes) predicate.sharedComplement
  where
  parts = NonEmptyArray.toArray (compoundItems predicate.parts)

-- | The part's complement's attributes, at the part's place.
partAttributes ∷ ∀ r. Maybe Int → CheckedPart r → Array PredicateFailure
partAttributes at part = maybe [] complementAttributes part.complement
  where
  complementAttributes complement = case complement of
    Subjective attributes → placed (PartSubjective at) attributes
    Objective attributes → placed (PartObjective at) attributes

-- | The attributes' failures, each at the place given.
placed ∷ ComplementPlace → Compound Attribute → Array PredicateFailure
placed place attributes =
  map (AttributeRefused place) (attributeFailures attributes)

-- | A compound attribute's noun conjuncts refused as a compound nominal's
-- | are (`Domain.Grammar.Modifier.mkNominal`): one with a compound
-- | appositive (P2-T05b ruling 5). One attribute standing alone may carry
-- | one, as one noun phrase may.
attributeFailures ∷ Compound Attribute → Array CompoundFailure
attributeFailures attributes = case attributes of
  Single _ → []
  Coordinated _ → conjunctAttributeFailures attributes

-- | Each noun conjunct refused whose appositive is compound.
conjunctAttributeFailures ∷ Compound Attribute → Array CompoundFailure
conjunctAttributeFailures attributes = foldMapWithIndex nounAt
  (NonEmptyArray.toArray (compoundItems attributes))
  where
  nounAt index attribute = case attribute of
    NounAttribute phrase → appositiveFailureAt index phrase
    AdjectiveAttribute _ → []
