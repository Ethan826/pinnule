-- | What stands at a place in a clause, as `Domain.Grammar.RelativeWords`
-- | finds it (P3-T02b rulings 1 and 3), and the paths it is found at:
-- | a relative word, where one is drawn or where none is drawn yet; a
-- | relative clause where none is drawn yet; or an understood head where
-- | none is drawn yet. An understood head is admitted only as a relative
-- | word, or as a noun heading a noun phrase that holds a relative clause,
-- | the antecedent "(thing)"; any other, an understood head inside one
-- | included, waits for P3-T07 (correction 3, F3), as the decoder refuses
-- | it (`Format.Analysis.Head`).
module Domain.Grammar.RelativePlace
  ( Found(..)
  , Place
  , HeadPlace
  , headPlaces
  , here
  , indexed
  , indexPath
  , optional
  , under
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe, maybe)
import Domain.Grammar.Head (Head(..))

-- | What stands at a place: a relative word where one is drawn, one in
-- | joined phrases (owner ruling R9), one inside a conjunct of a compound
-- | nominal or of compound attributes (owner ruling R11), one where none
-- | is drawn yet, a relative clause where none is drawn yet, an
-- | understood head where none is drawn yet, or a relative possessive or
-- | adverb where none is drawn yet (P3-T02c).
data Found
  = AdmittedWord
  | JoinedWord
  | CompoundWord
  | StrayWord
  | StrayClause
  | StrayUnderstood
  -- | A relative possessive anywhere but among the modifiers of its
  -- | clause's own subject (P3-T02c ruling 3).
  | StrayWhose
  -- | A relative adverb on a compound predicate, a part's or shared.
  | CompoundAdverb
  -- | "whose" written as a possessive's head.
  | PossessiveWhose
  -- | A relative possessive or adverb in joined phrases, inside an
  -- | appositive, or inside a conjunct of a compound part: refused as a
  -- | relative word is there, and kept apart from one, since outside any
  -- | relative clause it belongs in one first, and R9's refusal wins over
  -- | an appositive's for it (P3-T02c ruling 3, correction 4, F2).
  | JoinedModifier
  | ApartModifier
  | CompoundModifier

derive instance Eq Found

instance Show Found where
  show found = case found of
    AdmittedWord → "AdmittedWord"
    JoinedWord → "JoinedWord"
    CompoundWord → "CompoundWord"
    StrayWord → "StrayWord"
    StrayClause → "StrayClause"
    StrayUnderstood → "StrayUnderstood"
    StrayWhose → "StrayWhose"
    CompoundAdverb → "CompoundAdverb"
    PossessiveWhose → "PossessiveWhose"
    JoinedModifier → "JoinedModifier"
    ApartModifier → "ApartModifier"
    CompoundModifier → "CompoundModifier"

-- | What stands where, its path from the clause's own.
type Place = { path ∷ String, found ∷ Found }

-- | What a head's place admits: how a relative word there is found, and
-- | whether its noun phrase holds a relative clause, so that an
-- | understood noun there stands for its antecedent.
type HeadPlace = { word ∷ Found, antecedent ∷ Boolean }

-- | A relative word heading a noun phrase, found as the place says, and
-- | an understood head the place does not admit, each at its path.
headPlaces ∷ HeadPlace → Head → Array Place
headPlaces place head = case head of
  Relative _ → wordAt "head.relative" place.word
  Understood inner → understoodPlaces place inner
  _ → []

-- | The place itself, the path its caller gives it.
here ∷ Found → Place
here found = { path: "", found }

-- | Each item's places, under the array's field and its index.
indexed ∷ ∀ a. String → (a → Array Place) → Array a → Array Place
indexed name placesOf items = Array.concat
  (Array.mapWithIndex placesAt items)
  where
  placesAt index item = under (indexPath name index) (placesOf item)

-- | A field's places, if it holds anything.
optional ∷ ∀ a. String → (a → Array Place) → Maybe a → Array Place
optional name placesOf = maybe [] (under name <<< placesOf)

-- | The places, each under the step given.
under ∷ String → Array Place → Array Place
under step places = map prefixed places
  where
  prefixed place = place { path = joined place.path }
  joined path
    | path == "" = step
    | otherwise = step <> "." <> path

indexPath ∷ String → Int → String
indexPath name index = name <> "[" <> show index <> "]"

-- | The head an understood one stands for: a relative word, found as the
-- | place says; a noun standing for an antecedent, admitted; any other
-- | refused at its key.
understoodPlaces ∷ HeadPlace → Head → Array Place
understoodPlaces place inner = case inner of
  Relative _ → wordAt "head.understood.relative" place.word
  Noun _
    | place.antecedent → []
  _ → strayUnderstood inner

-- | An understood head where none is drawn yet, at the key of the head it
-- | stands for.
strayUnderstood ∷ Head → Array Place
strayUnderstood inner =
  wordAt ("head.understood." <> headKey inner) StrayUnderstood

-- | The key the format writes a head under.
headKey ∷ Head → String
headKey head = case head of
  Noun _ → "noun"
  Pronoun _ → "pronoun"
  Name _ → "name"
  Relative _ → "relative"
  Understood _ → "understood"

-- | What is found at the path.
wordAt ∷ String → Found → Array Place
wordAt path found = [ { path, found } ]
