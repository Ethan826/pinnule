-- | The words the understood heads of a clause stand for, in tree order,
-- | the relative clauses nested in it included (P3-T02b ruling 1,
-- | correction 5, F3): "that" for "(that)", "thing" for "(thing)".
-- | `Features.Validate` holds each to the rules a written word meets and
-- | compares none with the sentence, as an understood word is not written
-- | (`Domain.Grammar.TreeWords` leaves them out). An understood head
-- | anywhere, an appositive's or a possessive's included, is found here,
-- | whether or not it is drawn there (`Domain.Grammar.RelativePlace` says
-- | where it is).
module Domain.Grammar.UnderstoodWords (understoodWords) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (maybe)
import Domain.Grammar.Coordination (Compound, compoundItems)
import Domain.Grammar.Head (Head(..), headWords)
import Domain.Grammar.Possessive (Possessive, PossessiveModifier(..))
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
  , RelativeClause(..)
  , VerbModifier
  )
import Domain.Grammar.VerbModifierOf as VerbModifier

-- | The words of the clause's understood heads, in tree order.
understoodWords ∷ Clause → Array String
understoodWords clause = nominalWords clause.subject
  <> predicateWords clause.predicate

-- | The words an understood head stands for, one inside another
-- | included; nothing for a written head.
headOf ∷ Head → Array String
headOf head = case head of
  Understood inner → standsFor inner
  _ → []
  where
  standsFor inner = case inner of
    Understood deeper → standsFor deeper
    _ → headWords inner

nominalWords ∷ Nominal → Array String
nominalWords (Nominal nominal) =
  (phraseWords =<< itemsOf nominal.conjuncts)
    <> (modifierWords =<< nominal.shared)

phraseWords ∷ NounPhrase → Array String
phraseWords phrase = headOf phrase.head
  <> (modifierWords =<< phrase.modifiers)
  <> maybe [] appositiveWords phrase.appositive

modifierWords ∷ NounModifier → Array String
modifierWords modifier = case modifier of
  Prepositional phrase → prepWords phrase
  Coordinate items → itemWords modifierWords items
  Possessive possessive → possessiveWords possessive
  RelativeClause (CheckedRelativeClause clause) → understoodWords clause
  _ → []

prepWords ∷ PrepPhrase → Array String
prepWords (PrepPhrase phrase) = nominalWords phrase.object

possessiveWords ∷ Possessive → Array String
possessiveWords (Possession.Possessive possessive) = headOf possessive.head
  <> (nested =<< possessive.modifiers)
  where
  nested modifier = case modifier of
    NestedPossessive inner → possessiveWords inner
    _ → []

appositiveWords ∷ Appositive → Array String
appositiveWords appositive = case appositive of
  SimpleAppositive phrase → appositivePhraseWords phrase
  CompoundAppositive compound → compoundAppositiveWords compound

compoundAppositiveWords ∷ CompoundAppositive → Array String
compoundAppositiveWords compound =
  itemWords appositivePhraseWords compound
    <> (modifierWords =<< compound.shared)

appositivePhraseWords ∷ AppositivePhrase → Array String
appositivePhraseWords phrase = headOf phrase.head
  <> (modifierWords =<< phrase.modifiers)

predicateWords ∷ Predicate → Array String
predicateWords (Predicate predicate) =
  (partWords =<< itemsOf predicate.parts)
    <> maybe [] nominalWords predicate.sharedObject
    <> maybe [] attributesWords predicate.sharedComplement
    <> (verbModifierWords =<< predicate.shared)

partWords ∷ ComplementedPart → Array String
partWords part = (verbModifierWords =<< part.verb.modifiers)
  <> maybe [] nominalWords part.directObject
  <> maybe [] complementWords part.complement

complementWords ∷ Complement → Array String
complementWords complement = case complement of
  Subjective attributes → attributesWords attributes
  Objective attributes → attributesWords attributes

attributesWords ∷ Compound Attribute → Array String
attributesWords attributes = attributeWords =<< itemsOf attributes
  where
  attributeWords attribute = case attribute of
    NounAttribute phrase → phraseWords phrase
    AdjectiveAttribute _ → []

verbModifierWords ∷ VerbModifier → Array String
verbModifierWords modifier = case modifier of
  VerbModifier.Prepositional phrase → prepWords phrase
  VerbModifier.Coordinate items → itemWords verbModifierWords items
  VerbModifier.Adverb _ → []
  VerbModifier.RelativeAdverb _ → []

-- | A compound's items in source order.
itemsOf ∷ ∀ a. Compound a → Array a
itemsOf compound = NonEmptyArray.toArray (compoundItems compound)

-- | The words of a coordination's items, in source order.
itemWords
  ∷ ∀ a r s
  . (a → Array String)
  → { first ∷ a, rest ∷ NonEmptyArray { item ∷ a | r } | s }
  → Array String
itemWords wordsOf coordinated = wordsOf =<< Array.cons coordinated.first
  (map _.item (NonEmptyArray.toArray coordinated.rest))
