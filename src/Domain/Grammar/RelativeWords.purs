-- | Where a clause holds relative words and relative clauses, outside the
-- | relative clauses nested in it, each by its path from the clause's own
-- | place in the format (P3-T02b rulings 1 and 3). A relative word is
-- | admitted at the head of a noun phrase that is a subject, an object, a
-- | complement or a phrase's object; inside an appositive or a possessive
-- | it is not drawn yet, nor inside an item of coordinated modifiers, a
-- | verb's or a noun's (owner ruling R9), where it is found joined, nor
-- | anywhere inside a conjunct of a compound nominal or of compound
-- | attributes, outside the relative clauses nested in it (owner ruling
-- | R11), where it is found in a compound part. A relative clause is
-- | drawn on a noun phrase's own modifiers, one per noun phrase; one that
-- | is an item of coordinated modifiers, a modifier of an appositive or
-- | a modifier a compound nominal shares is not drawn yet, nor a second
-- | on one noun phrase. An understood head is admitted only where
-- | `Domain.Grammar.RelativePlace` says. `Domain.Grammar.Relative` and
-- | `Features.Validate` refuse by what this finds; the decoder refuses the
-- | same as it reads (`Format.Analysis.Relative`).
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
import Domain.Grammar.RelativePlace
  ( Found(..)
  , HeadPlace
  , Place
  , headPlaces
  , here
  , indexPath
  , indexed
  , optional
  , under
  )
import Domain.Grammar.RelativePlace (Found(..), Place) as Exports
import Domain.Grammar.Possessive as Possession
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

-- | The head of an appositive or a possessive, where neither a relative
-- | word nor an understood noun is drawn yet.
apartHead ∷ HeadPlace
apartHead = { word: StrayWord, antecedent: false }

-- | Every relative word and every relative clause not drawn yet in the
-- | clause, outside the relative clauses nested in it, in tree order.
clausePlaces ∷ Clause → Array Place
clausePlaces clause = under "subject" (nominalPlaces clause.subject)
  <> under "predicate" (predicatePlaces clause.predicate)

nominalPlaces ∷ Nominal → Array Place
nominalPlaces (Nominal nominal) =
  compoundPlaces phrasePlaces nominal.conjuncts
    <> indexed "shared" (strayModifier StrayClause) nominal.shared

-- | A compound nominal's or compound attributes' places: a single item's
-- | as its own; each coordinated item's under `conjuncts` and its index,
-- | each relative word admitted anywhere in it found in a compound part
-- | (owner ruling R11).
compoundPlaces ∷ ∀ a. (a → Array Place) → Compound a → Array Place
compoundPlaces placesOf compound = case compound of
  Single item → placesOf item
  Coordinated _ → map compoundWord (coordinatedPlaces placesOf compound)

-- | A relative word a conjunct holds, at any depth outside the relative
-- | clauses nested in it, found in a compound part (owner ruling R11);
-- | one found joined or apart stays so, as those refusals win (R9, the
-- | appositive's); anything else as found.
compoundWord ∷ Place → Place
compoundWord place
  | place.found == AdmittedWord = place { found = CompoundWord }
  | otherwise = place

-- | A compound's places, each item's as its own: a single item's, or each
-- | coordinated item's under `conjuncts` and its index.
itemPlaces ∷ ∀ a. (a → Array Place) → Compound a → Array Place
itemPlaces placesOf compound = case compound of
  Single item → placesOf item
  Coordinated _ → coordinatedPlaces placesOf compound

coordinatedPlaces ∷ ∀ a. (a → Array Place) → Compound a → Array Place
coordinatedPlaces placesOf compound = indexed "conjuncts" placesOf
  (NonEmptyArray.toArray (compoundItems compound))

-- | The head's word, admitted, the modifiers', a second relative clause
-- | refused, and everything in the appositive refused. An understood
-- | noun heads it only as the antecedent of its relative clause.
phrasePlaces ∷ NounPhrase → Array Place
phrasePlaces phrase = headPlaces headPlace phrase.head
  <> Array.concat (Array.mapWithIndex modifierAt phrase.modifiers)
  <> maybe [] (under "appositive" <<< appositivePlaces) phrase.appositive
  where
  headPlace = { word: AdmittedWord, antecedent: isJust firstClause }
  firstClause = Array.findIndex isClause phrase.modifiers
  modifierAt index modifier =
    under (indexPath "modifiers" index) (placesAt index modifier)
  placesAt index modifier
    | isClause modifier && firstClause /= Just index = [ here StrayClause ]
    | otherwise = modifierPlaces modifier

-- | A noun's modifier: a phrase's object, coordinated items, each relative
-- | clause among them refused, and everything in a possessive refused.
modifierPlaces ∷ NounModifier → Array Place
modifierPlaces modifier = case modifier of
  Prepositional phrase → under "phrase" (prepPlaces phrase)
  Coordinate coordinated →
    under "coordinated" (coordinatedModifierPlaces coordinated)
  Possessive possessive → under "possessive" (possessivePlaces possessive)
  _ → []

coordinatedModifierPlaces ∷ Coordinated NounModifier → Array Place
coordinatedModifierPlaces coordinated = map joinedWord
  (indexed "conjuncts" (strayModifier StrayClause) (itemsOf coordinated))

-- | A relative word an item of coordinated modifiers holds, at any depth
-- | outside the relative clauses nested in it, found joined (owner ruling
-- | R9), one heading a compound part there included; anything else as
-- | found.
joinedWord ∷ Place → Place
joinedWord place
  | place.found == AdmittedWord || place.found == CompoundWord =
      place { found = JoinedWord }
  | otherwise = place

-- | A modifier where a relative clause is refused as given; anything else
-- | as anywhere.
strayModifier ∷ Found → NounModifier → Array Place
strayModifier found modifier
  | isClause modifier = [ here found ]
  | otherwise = modifierPlaces modifier

prepPlaces ∷ PrepPhrase → Array Place
prepPlaces (PrepPhrase phrase) = under "object" (nominalPlaces phrase.object)

-- | Every relative word in a possessive, refused.
possessivePlaces ∷ Possessive → Array Place
possessivePlaces (Possession.Possessive possessive) =
  headPlaces apartHead possessive.head
    <> indexed "modifiers" nested possessive.modifiers
  where
  nested modifier = case modifier of
    NestedPossessive inner → under "possessive" (possessivePlaces inner)
    _ → []

-- | Every relative word and relative clause in an appositive, refused,
-- | a compound one's shared modifiers' included, as the decoder refuses
-- | them; a relative word in joined phrases inside it is refused as in
-- | an appositive, as the decoder's scope says (`Format.Analysis.Scope`).
appositivePlaces ∷ Appositive → Array Place
appositivePlaces appositive = map strayWord case appositive of
  SimpleAppositive phrase → appositivePhrasePlaces phrase
  CompoundAppositive compound → compoundAppositivePlaces compound
  where
  strayWord place
    | Array.elem place.found [ AdmittedWord, JoinedWord, CompoundWord ] =
        place { found = StrayWord }
    | otherwise = place

compoundAppositivePlaces ∷ CompoundAppositive → Array Place
compoundAppositivePlaces compound =
  indexed "conjuncts" appositivePhrasePlaces (itemsOf compound)
    <> indexed "shared" (strayModifier StrayClause) compound.shared

-- | The head's relative word and every one in its modifiers, as every
-- | relative clause among them is refused.
appositivePhrasePlaces ∷ AppositivePhrase → Array Place
appositivePhrasePlaces phrase = headPlaces apartHead phrase.head
  <> indexed "modifiers" (strayModifier StrayClause) phrase.modifiers

predicatePlaces ∷ Predicate → Array Place
predicatePlaces (Predicate predicate) =
  itemPlaces partPlaces predicate.parts <> shares
  where
  shares = optional "sharedObject" nominalPlaces predicate.sharedObject
    <> optional "sharedComplement" attributesPlaces predicate.sharedComplement
    <> indexed "shared" verbModifierPlaces predicate.shared

partPlaces ∷ ComplementedPart → Array Place
partPlaces part =
  under "verb" (indexed "modifiers" verbModifierPlaces part.verb.modifiers)
    <> optional "directObject" nominalPlaces part.directObject
    <> maybe [] complementPlaces part.complement

complementPlaces ∷ Complement → Array Place
complementPlaces complement = case complement of
  Subjective attributes →
    under "subjectiveComplement" (attributesPlaces attributes)
  Objective attributes →
    under "objectiveComplement" (attributesPlaces attributes)

attributesPlaces ∷ Compound Attribute → Array Place
attributesPlaces = compoundPlaces attributePlaces

attributePlaces ∷ Attribute → Array Place
attributePlaces attribute = case attribute of
  NounAttribute phrase → phrasePlaces phrase
  AdjectiveAttribute _ → []

verbModifierPlaces ∷ VerbModifier → Array Place
verbModifierPlaces modifier = case modifier of
  VerbModifier.Prepositional phrase → under "phrase" (prepPlaces phrase)
  VerbModifier.Coordinate coordinated →
    under "coordinated" (coordinatedVerbPlaces coordinated)
  VerbModifier.Adverb _ → []

coordinatedVerbPlaces ∷ Coordinated VerbModifier → Array Place
coordinatedVerbPlaces coordinated = map joinedWord
  (indexed "conjuncts" verbModifierPlaces (itemsOf coordinated))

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
