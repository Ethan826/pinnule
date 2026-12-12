-- | Where a clause holds relative words and relative clauses, outside the
-- | clauses nested in it, each by its path from the clause's own place in
-- | the format (P3-T02b rulings 1 and 3, P3-T02c ruling 3): a relative
-- | pronoun admitted at a noun phrase's head, a relative possessive among
-- | the clause's own subject's modifiers, a relative adverb among its own
-- | single verb's; refused elsewhere, joined (R9), apart, in a compound
-- | part (R11) or as their own, in that precedence
-- | (`Domain.Grammar.RelativePrecedence`). A relative clause is drawn on a
-- | noun phrase's own modifiers, one per noun phrase. `Domain.Grammar
-- | .Relative` and `Features.Validate` refuse by what this finds.
module Domain.Grammar.RelativeWords
  ( module Exports
  , clausePlaces
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), isJust, maybe)
import Domain.Grammar.Coordination
  ( Compound(..)
  , Coordinated
  , compoundItems
  )
import Domain.Grammar.Possessive (Possessive, PossessiveModifier(..))
import Domain.Grammar.Possessive as Possession
import Domain.Grammar.RelativePlace
  ( Found(..)
  , Place
  , headPlaces
  , here
  , indexPath
  , indexed
  , optional
  , under
  )
import Domain.Grammar.RelativePlace (Found(..), Place) as Exports
import Domain.Grammar.RelativePrecedence
  ( apartWord
  , compoundWord
  , joinedWord
  , possessiveHeadPlaces
  )
import Domain.Grammar.Tree
  ( Appositive(..)
  , AppositivePhrase
  , Attribute(..)
  , Clause
  , Complement(..)
  , ComplementedPart
  , CompoundAppositive
  , Nominal(..)
  , NounModifier(..)
  , NounPhrase
  , Predicate(..)
  , PrepPhrase(..)
  , VerbModifier
  )
import Domain.Grammar.VerbModifierOf as VerbModifier

-- | Every relative word and every relative clause not drawn yet in the
-- | clause, outside the relative clauses nested in it, in tree order: its
-- | own subject's modifiers admit a relative possessive.
clausePlaces ∷ Clause → Array Place
clausePlaces clause = under "subject" (nominalWith AdmittedWord clause.subject)
  <> under "predicate" (predicatePlaces clause.predicate)

-- | A nominal anywhere but as its clause's own subject.
nominalPlaces ∷ Nominal → Array Place
nominalPlaces nominal = nominalWith StrayWhose nominal

-- | A nominal, a relative possessive among its one noun phrase's own
-- | modifiers found as given; any other found where none is drawn yet.
nominalWith ∷ Found → Nominal → Array Place
nominalWith whose (Nominal nominal) = conjunctPlaces whose nominal.conjuncts
  <> indexed "shared" (strayModifier StrayClause) nominal.shared

-- | One noun phrase's places, a relative possessive among its modifiers
-- | found as given; each coordinated one's in a compound part (R11).
conjunctPlaces ∷ Found → Compound NounPhrase → Array Place
conjunctPlaces whose conjuncts = case conjuncts of
  Single phrase → phrasePlaces whose phrase
  Coordinated _ → compoundPhrases conjuncts

compoundPhrases ∷ Compound NounPhrase → Array Place
compoundPhrases conjuncts =
  map compoundWord (coordinatedPlaces (phrasePlaces StrayWhose) conjuncts)

-- | A compound's places, each item's as its own: a single item's, or each
-- | coordinated item's under `conjuncts` and its index.
itemPlaces ∷ ∀ a. (a → Array Place) → Compound a → Array Place
itemPlaces placesOf compound = case compound of
  Single item → placesOf item
  Coordinated _ → coordinatedPlaces placesOf compound

coordinatedPlaces ∷ ∀ a. (a → Array Place) → Compound a → Array Place
coordinatedPlaces placesOf compound = indexed "conjuncts" placesOf
  (NonEmptyArray.toArray (compoundItems compound))

-- | The head's word, admitted, the modifiers', a relative possessive
-- | among them found as given, a second relative clause refused, and
-- | everything in the appositive refused. An understood noun heads it
-- | only as the antecedent of its relative clause.
phrasePlaces ∷ Found → NounPhrase → Array Place
phrasePlaces whose phrase = headPlaces headPlace phrase.head
  <> Array.concat (Array.mapWithIndex modifierAt phrase.modifiers)
  <> maybe [] (under "appositive" <<< appositivePlaces) phrase.appositive
  where
  headPlace = { word: AdmittedWord, antecedent: isJust firstClause }
  firstClause = Array.findIndex isClause phrase.modifiers
  modifierAt index modifier =
    under (indexPath "modifiers" index) (placesAt index modifier)
  placesAt index modifier
    | isClause modifier && firstClause /= Just index = [ here StrayClause ]
    | otherwise = modifierPlaces whose modifier

-- | A noun's modifier: a relative possessive, found as given; a phrase's
-- | object, coordinated items, each relative clause among them refused,
-- | and everything in a possessive refused.
modifierPlaces ∷ Found → NounModifier → Array Place
modifierPlaces whose modifier = case modifier of
  RelativePossessive _ → relativeAt whose
  Prepositional phrase → under "phrase" (prepPlaces phrase)
  Coordinate coordinated →
    under "coordinated" (coordinatedModifierPlaces coordinated)
  Possessive possessive → under "possessive" (possessivePlaces possessive)
  _ → []

coordinatedModifierPlaces ∷ Coordinated NounModifier → Array Place
coordinatedModifierPlaces coordinated = map joinedWord
  (indexed "conjuncts" (strayModifier StrayClause) (itemsOf coordinated))

-- | A modifier where a relative clause is refused as given, and a
-- | relative possessive is not drawn; anything else as anywhere.
strayModifier ∷ Found → NounModifier → Array Place
strayModifier found modifier
  | isClause modifier = [ here found ]
  | otherwise = modifierPlaces StrayWhose modifier

prepPlaces ∷ PrepPhrase → Array Place
prepPlaces (PrepPhrase phrase) = under "object" (nominalPlaces phrase.object)

-- | Every relative word in a possessive, refused.
possessivePlaces ∷ Possessive → Array Place
possessivePlaces (Possession.Possessive possessive) =
  possessiveHeadPlaces possessive.head
    <> indexed "modifiers" nested possessive.modifiers
  where
  nested modifier = case modifier of
    NestedPossessive inner → under "possessive" (possessivePlaces inner)
    _ → []

-- | Every relative word and relative clause in an appositive, refused,
-- | a compound one's shared modifiers' included, as the decoder refuses
-- | them; a pronoun in joined phrases inside it as in an appositive, a
-- | relative possessive there as joined (R9; `Format.Analysis.Scope`).
appositivePlaces ∷ Appositive → Array Place
appositivePlaces appositive = map apartWord case appositive of
  SimpleAppositive phrase → appositivePhrasePlaces phrase
  CompoundAppositive compound → compoundAppositivePlaces compound

compoundAppositivePlaces ∷ CompoundAppositive → Array Place
compoundAppositivePlaces compound =
  indexed "conjuncts" appositivePhrasePlaces (itemsOf compound)
    <> indexed "shared" (strayModifier StrayClause) compound.shared

-- | The head's relative word and every one in its modifiers, as every
-- | relative clause among them is refused.
appositivePhrasePlaces ∷ AppositivePhrase → Array Place
appositivePhrasePlaces phrase =
  headPlaces { word: StrayWord, antecedent: false } phrase.head
    <> indexed "modifiers" (strayModifier StrayClause) phrase.modifiers

-- | A predicate's places: one part's verb admits a relative adverb; the
-- | parts of a compound one, and the modifiers they share, find one on a
-- | compound predicate.
predicatePlaces ∷ Predicate → Array Place
predicatePlaces (Predicate predicate) = partsPlaces predicate.parts <> shares
  where
  shares = optional "sharedObject" nominalPlaces predicate.sharedObject
    <> optional "sharedComplement" attributesPlaces predicate.sharedComplement
    <> indexed "shared" (verbModifierPlaces CompoundAdverb) predicate.shared

partPlaces ∷ Found → ComplementedPart → Array Place
partPlaces adverb part =
  under "verb"
    (indexed "modifiers" (verbModifierPlaces adverb) part.verb.modifiers)
    <> optional "directObject" nominalPlaces part.directObject
    <> maybe [] complementPlaces part.complement

complementPlaces ∷ Complement → Array Place
complementPlaces complement = case complement of
  Subjective attributes →
    under "subjectiveComplement" (attributesPlaces attributes)
  Objective attributes →
    under "objectiveComplement" (attributesPlaces attributes)

-- | Compound attributes' places: a single one's as its own; each
-- | coordinated one's in a compound part (owner ruling R11).
attributesPlaces ∷ Compound Attribute → Array Place
attributesPlaces attributes = case attributes of
  Single _ → itemPlaces attributePlaces attributes
  Coordinated _ →
    map compoundWord (coordinatedPlaces attributePlaces attributes)

attributePlaces ∷ Attribute → Array Place
attributePlaces attribute = case attribute of
  NounAttribute phrase → phrasePlaces StrayWhose phrase
  AdjectiveAttribute _ → []

-- | One part's places, admitting a relative adverb on its verb; each
-- | coordinated part's, finding one on a compound predicate.
partsPlaces ∷ Compound ComplementedPart → Array Place
partsPlaces parts = case parts of
  Single part → partPlaces AdmittedWord part
  Coordinated _ → coordinatedPlaces (partPlaces CompoundAdverb) parts

-- | A relative word standing as a modifier, found as given.
relativeAt ∷ Found → Array Place
relativeAt found = [ { path: "relative", found } ]

-- | A verb's modifier, a relative adverb found as given.
verbModifierPlaces ∷ Found → VerbModifier → Array Place
verbModifierPlaces adverb modifier = case modifier of
  VerbModifier.RelativeAdverb _ → relativeAt adverb
  VerbModifier.Prepositional phrase → under "phrase" (prepPlaces phrase)
  VerbModifier.Coordinate coordinated →
    under "coordinated" (coordinatedVerbPlaces coordinated)
  VerbModifier.Adverb _ → []

coordinatedVerbPlaces ∷ Coordinated VerbModifier → Array Place
coordinatedVerbPlaces coordinated = map joinedWord
  ( indexed "conjuncts" (verbModifierPlaces AdmittedWord)
      (itemsOf coordinated)
  )

-- | A coordination's items in source order.
itemsOf
  ∷ ∀ a r s
  . { first ∷ a, rest ∷ NonEmptyArray { item ∷ a | r } | s }
  → Array a
itemsOf coordinated = Array.cons coordinated.first
  (map _.item (NonEmptyArray.toArray coordinated.rest))

isClause ∷ NounModifier → Boolean
isClause modifier = case modifier of
  RelativeClause _ → true
  _ → false
