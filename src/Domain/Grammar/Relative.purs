-- | A relative clause and its one relative word (P3-T02b ruling 1; the
-- | Phase 3 design's "The grammar AST"): a relative clause holds exactly
-- | one relative word, written or understood, outside any relative
-- | clause nested in it, at the head of a noun phrase that is its
-- | subject, an object, a complement or a phrase's object. A relative
-- | word inside an appositive or a possessive is not drawn yet, nor one
-- | in a phrase that is an item of coordinated modifiers (owner ruling
-- | R9), nor one anywhere inside a conjunct of a compound part (owner
-- | ruling R11), nor an understood head other than a relative word or an
-- | antecedent noun (correction 3, F3). This is
-- | what makes a connector's port unique and scoped. `mkRelativeClause`
-- | checks it, so an analysis built in code is held to it as a decoded
-- | one is; each failure names its path from the clause's own place in
-- | the format.
module Domain.Grammar.Relative
  ( RelativeFailure(..)
  , RelativeErrors
  , mkRelativeClause
  , relativeClauseOf
  , relativeFailurePath
  , module Exports
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), maybe)
import Data.Variant (Variant, inj)
import Domain.Grammar.RelativeWords (Found(..), Place, clausePlaces)
import Domain.Grammar.Tree (Clause, RelativeClause(..))
import Type.Proxy (Proxy(..))
import Domain.Grammar.Tree (RelativeClause) as Exports

-- | What a relative clause may not hold.
data RelativeFailure
  -- | No relative word outside the clauses nested in it.
  = NoRelativeWord
  -- | A second relative word, at its path.
  | SecondRelativeWord String
  -- | A relative word inside an appositive or a possessive, at its path.
  | RelativeWordHere String
  -- | A relative word in a phrase that is an item of coordinated
  -- | modifiers, at its path (owner ruling R9).
  | RelativeWordJoined String
  -- | A relative word anywhere inside a conjunct of a compound nominal or
  -- | of compound attributes, at its path (owner ruling R11).
  | RelativeWordCompound String
  -- | A relative clause where none is drawn yet, at its path
  -- | (`Domain.Grammar.RelativeWords`).
  | RelativeClauseHere String
  -- | An understood head where none is drawn yet, at its path
  -- | (`Domain.Grammar.RelativePlace`).
  | UnderstoodHere String
  -- | A relative possessive anywhere but among the modifiers of the
  -- | clause's own subject, at its path (P3-T02c ruling 3).
  | WhoseHere String
  -- | A relative adverb on a compound predicate, at its path.
  | AdverbOnCompound String
  -- | "whose" written as a possessive's head, at its path.
  | WhoseAsPossessive String

derive instance Eq RelativeFailure

instance Show RelativeFailure where
  show failure = case failure of
    NoRelativeWord → "NoRelativeWord"
    _ → shownAt failure

-- | Every failure found in one relative clause.
type RelativeErrors r =
  (relativeFailure ∷ NonEmptyArray RelativeFailure | r)

-- | The relative clause, or every failure found in it: each relative word
-- | and relative clause where none is drawn yet, in tree order, then a
-- | missing relative word or the second of two or more.
mkRelativeClause
  ∷ ∀ r. Clause → Either (Variant (RelativeErrors r)) RelativeClause
mkRelativeClause clause =
  maybe (Right (CheckedRelativeClause clause)) refused
    (NonEmptyArray.fromArray (relativeFailures (clausePlaces clause)))
  where
  refused found = Left (inj (Proxy ∷ Proxy "relativeFailure") found)

-- | The clause a relative clause holds.
relativeClauseOf ∷ RelativeClause → Clause
relativeClauseOf (CheckedRelativeClause clause) = clause

-- | Where the failure is, from the clause's own path: the clause itself
-- | for a missing relative word.
relativeFailurePath ∷ RelativeFailure → String
relativeFailurePath failure = case failure of
  NoRelativeWord → ""
  SecondRelativeWord path → path
  RelativeWordHere path → path
  RelativeWordJoined path → path
  RelativeWordCompound path → path
  RelativeClauseHere path → path
  UnderstoodHere path → path
  WhoseHere path → path
  AdverbOnCompound path → path
  WhoseAsPossessive path → path

-- | The failures of the places found in one relative clause.
relativeFailures ∷ Array Place → Array RelativeFailure
relativeFailures places =
  Array.mapMaybe strayFailure places <> countFailures admitted
  where
  admitted = Array.filter ((_ == AdmittedWord) <<< _.found) places
  countFailures words = case Array.index words 1 of
    Just second → [ SecondRelativeWord second.path ]
    Nothing
      | Array.null words → [ NoRelativeWord ]
      | otherwise → []

-- | A relative word or clause where none is drawn yet.
strayFailure ∷ Place → Maybe RelativeFailure
strayFailure place = case place.found of
  AdmittedWord → Nothing
  JoinedWord → Just (RelativeWordJoined place.path)
  CompoundWord → Just (RelativeWordCompound place.path)
  StrayWord → Just (RelativeWordHere place.path)
  StrayClause → Just (RelativeClauseHere place.path)
  StrayUnderstood → Just (UnderstoodHere place.path)
  _ → modifierFailure place

-- | A relative possessive or adverb where none is drawn yet, or "whose"
-- | at a possessive's head (P3-T02c ruling 3).
modifierFailure ∷ Place → Maybe RelativeFailure
modifierFailure place = case place.found of
  StrayWhose → Just (WhoseHere place.path)
  CompoundAdverb → Just (AdverbOnCompound place.path)
  PossessiveWhose → Just (WhoseAsPossessive place.path)
  JoinedModifier → Just (RelativeWordJoined place.path)
  ApartModifier → Just (RelativeWordHere place.path)
  CompoundModifier → Just (RelativeWordCompound place.path)
  _ → Nothing

-- | The failure shown as its constructor applied to its path.
shownAt ∷ RelativeFailure → String
shownAt failure =
  shownWith (constructorName failure) (show (relativeFailurePath failure))

-- | The failure's constructor, by name.
constructorName ∷ RelativeFailure → String
constructorName failure = case failure of
  NoRelativeWord → "NoRelativeWord"
  SecondRelativeWord _ → "SecondRelativeWord"
  RelativeWordHere _ → "RelativeWordHere"
  RelativeWordJoined _ → "RelativeWordJoined"
  RelativeWordCompound _ → "RelativeWordCompound"
  RelativeClauseHere _ → "RelativeClauseHere"
  UnderstoodHere _ → "UnderstoodHere"
  WhoseHere _ → "WhoseHere"
  AdverbOnCompound _ → "AdverbOnCompound"
  WhoseAsPossessive _ → "WhoseAsPossessive"

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
