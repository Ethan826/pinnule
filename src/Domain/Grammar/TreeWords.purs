-- | The written words of every part of a clause, in tree order, which
-- | validation compares with the sentence's (`Features.Validate`): an
-- | understood joiner or head is not written, so it is not counted; a
-- | correlative is. A relative clause's words are its noun's, and its
-- | predicate holds nominals again (P3-T02b ruling 1), so the words of
-- | the types of `Domain.Grammar.Tree` share one module, as the types do;
-- | `Domain.Grammar.NounWords`, `Domain.Grammar.VerbModifier`,
-- | `Domain.Grammar.Complement` and `Domain.Grammar.Predicate` re-export
-- | them.
module Domain.Grammar.TreeWords
  ( nounModifierWord
  , nominalWords
  , nounPhraseWords
  , nounModifierWords
  , prepPhraseWords
  , verbModifierWord
  , verbModifierWords
  , attributeWords
  , complementWords
  , predicateWords
  , clauseWords
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Domain.Grammar.Adverb
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , adjectivePhraseWords
  , adverbPhraseWords
  )
import Domain.Grammar.Coordination
  ( Compound
  , compoundItems
  , compoundWords
  , coordinatedWords
  )
import Domain.Grammar.Head (headLabel, headWords)
import Domain.Grammar.Possessive (possessiveLabel, possessiveWords)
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

-- | The modifier's own word, without the words that modify it: for a
-- | phrase, its preposition; for a coordination, its first item's; for a
-- | relative clause, its subject's first head as drawn.
nounModifierWord ∷ NounModifier → String
nounModifierWord modifier = case modifier of
  Article word → word
  Adjective (AdjectivePhrase adjective) → adjective.word
  AttributiveNoun word → word
  Prepositional (PrepPhrase phrase) → phrase.preposition.word
  Coordinate coordinated → nounModifierWord coordinated.first
  Possessive possessive → possessiveLabel possessive
  RelativeClause (CheckedRelativeClause clause) → subjectLabel clause
  RelativePossessive word → word

-- | The written words of the conjuncts and their joiners, then of the
-- | shared modifiers, in tree order.
nominalWords ∷ Nominal → Array String
nominalWords (Nominal nominal) =
  compoundWords nounPhraseWords nominal.conjuncts
    <> (nounModifierWords =<< nominal.shared)

-- | The head's words, each modifier's in turn, then the appositive's, in
-- | tree order.
nounPhraseWords ∷ NounPhrase → Array String
nounPhraseWords phrase =
  phraseWords { head: phrase.head, modifiers: phrase.modifiers }
    <> maybe [] appositiveWords phrase.appositive

-- | The modifier's own word, then every word that modifies it, in tree
-- | order; a coordination's items with their written joiners, an
-- | understood joiner not counted; a relative clause's words.
nounModifierWords ∷ NounModifier → Array String
nounModifierWords modifier = case modifier of
  Article word → [ word ]
  Adjective adjective → adjectivePhraseWords adjective
  AttributiveNoun word → [ word ]
  Prepositional phrase → prepPhraseWords phrase
  Coordinate coordinated → coordinatedWords nounModifierWords coordinated
  Possessive possessive → possessiveWords possessive
  RelativeClause (CheckedRelativeClause clause) → clauseWords clause
  RelativePossessive word → [ word ]

-- | The preposition and its adverbs, the object's words, then the
-- | adverbs of the whole phrase, in tree order.
prepPhraseWords ∷ PrepPhrase → Array String
prepPhraseWords (PrepPhrase phrase) = [ phrase.preposition.word ]
  <> (adverbPhraseWords =<< phrase.preposition.modifiers)
  <> nominalWords phrase.object
  <> (adverbPhraseWords =<< phrase.phraseModifiers)

-- | The modifier's own word, without the words that modify it: for a
-- | phrase, its preposition; for a coordination, its first item's.
verbModifierWord ∷ VerbModifier → String
verbModifierWord modifier = case modifier of
  VerbModifier.Adverb (AdverbPhrase adverb) → adverb.word
  VerbModifier.Prepositional (PrepPhrase phrase) → phrase.preposition.word
  VerbModifier.Coordinate coordinated → verbModifierWord coordinated.first
  VerbModifier.RelativeAdverb word → word

-- | The modifier's own word, then every word that modifies it, in tree
-- | order; a coordination's items with their written joiners, an
-- | understood joiner not counted.
verbModifierWords ∷ VerbModifier → Array String
verbModifierWords modifier = case modifier of
  VerbModifier.Adverb adverb → adverbPhraseWords adverb
  VerbModifier.Prepositional phrase → prepPhraseWords phrase
  VerbModifier.Coordinate coordinated →
    coordinatedWords verbModifierWords coordinated
  VerbModifier.RelativeAdverb word → [ word ]

-- | The written words of an attribute or a coordination of them, in tree
-- | order; an understood joiner is not counted.
attributeWords ∷ Compound Attribute → Array String
attributeWords attributes = compoundWords oneAttributeWords attributes

-- | The written words of the complement, in tree order.
complementWords ∷ Complement → Array String
complementWords complement = case complement of
  Subjective attributes → attributeWords attributes
  Objective attributes → attributeWords attributes

-- | The parts' written words with their joiners, then the shared object's,
-- | the shared complement's and the shared modifiers', in tree order.
predicateWords ∷ Predicate → Array String
predicateWords (Predicate predicate) =
  compoundWords partWords predicate.parts
    <> maybe [] nominalWords predicate.sharedObject
    <> maybe [] attributeWords predicate.sharedComplement
    <> (verbModifierWords =<< predicate.shared)

-- | The subject's written words, then the predicate's.
clauseWords ∷ Clause → Array String
clauseWords clause = nominalWords clause.subject
  <> predicateWords clause.predicate

-- | The verb's words, its modifiers', its object's and its complement's.
partWords ∷ ComplementedPart → Array String
partWords part = NonEmptyArray.toArray part.verb.words
  <> (verbModifierWords =<< part.verb.modifiers)
  <> maybe [] nominalWords part.directObject
  <> maybe [] complementWords part.complement

-- | The noun phrase's words, or the adjective's and its adverbs'.
oneAttributeWords ∷ Attribute → Array String
oneAttributeWords attribute = case attribute of
  NounAttribute phrase → nounPhraseWords phrase
  AdjectiveAttribute adjective → adjectivePhraseWords adjective

-- | A simple appositive's words, or a compound one's: its noun phrases
-- | with their written joiners, then its shared modifiers.
appositiveWords ∷ Appositive → Array String
appositiveWords appositive = case appositive of
  SimpleAppositive phrase → phraseWords phrase
  CompoundAppositive compound → compoundAppositiveWords compound

compoundAppositiveWords ∷ CompoundAppositive → Array String
compoundAppositiveWords compound =
  coordinatedWords phraseWords
    { first: compound.first, rest: compound.rest, correlative: Nothing }
    <> (nounModifierWords =<< compound.shared)

-- | The head's words, then each modifier's in turn.
phraseWords ∷ AppositivePhrase → Array String
phraseWords phrase = headWords phrase.head
  <> (nounModifierWords =<< phrase.modifiers)

-- | The label of the clause's subject's first noun phrase's head.
subjectLabel ∷ Clause → String
subjectLabel clause = headLabel (firstPhrase clause.subject).head

-- | The nominal's first noun phrase.
firstPhrase ∷ Nominal → NounPhrase
firstPhrase (Nominal nominal) = NonEmptyArray.head
  (compoundItems nominal.conjuncts)
