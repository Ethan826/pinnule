-- | The written words of a nominal, a noun phrase and a noun's modifiers,
-- | in tree order, which validation compares with the sentence's
-- | (`Features.Validate`): an understood joiner is not written, so it is
-- | not counted; a correlative is.
module Domain.Grammar.NounWords
  ( nounModifierWord
  , nominalWords
  , nounPhraseWords
  , nounModifierWords
  , prepPhraseWords
  ) where

import Prelude

import Data.Maybe (Maybe(..), maybe)
import Domain.Grammar.Adverb
  ( AdjectivePhrase(..)
  , adjectivePhraseWords
  , adverbPhraseWords
  )
import Domain.Grammar.Coordination (compoundWords, coordinatedWords)
import Domain.Grammar.Head (headWords)
import Domain.Grammar.Modifier
  ( Appositive(..)
  , AppositivePhrase
  , CompoundAppositive
  , Nominal
  , NounModifier(..)
  , NounPhrase
  , PrepPhrase(..)
  , nominalConjuncts
  , nominalShared
  )
import Domain.Grammar.Possessive (possessiveLabel, possessiveWords)

-- | The modifier's own word, without the words that modify it: for a
-- | phrase, its preposition; for a coordination, its first item's.
nounModifierWord ∷ NounModifier → String
nounModifierWord modifier = case modifier of
  Article word → word
  Adjective (AdjectivePhrase adjective) → adjective.word
  AttributiveNoun word → word
  Prepositional (PrepPhrase phrase) → phrase.preposition.word
  Coordinate coordinated → nounModifierWord coordinated.first
  Possessive possessive → possessiveLabel possessive

-- | The written words of the conjuncts and their joiners, then of the
-- | shared modifiers, in tree order.
nominalWords ∷ Nominal → Array String
nominalWords nominal =
  compoundWords nounPhraseWords (nominalConjuncts nominal)
    <> (nounModifierWords =<< nominalShared nominal)

-- | The head's words, each modifier's in turn, then the appositive's, in
-- | tree order.
nounPhraseWords ∷ NounPhrase → Array String
nounPhraseWords phrase =
  phraseWords { head: phrase.head, modifiers: phrase.modifiers }
    <> maybe [] appositiveWords phrase.appositive

-- | The modifier's own word, then every word that modifies it, in tree
-- | order; a coordination's items with their written joiners, an
-- | understood joiner not counted.
nounModifierWords ∷ NounModifier → Array String
nounModifierWords modifier = case modifier of
  Article word → [ word ]
  Adjective adjective → adjectivePhraseWords adjective
  AttributiveNoun word → [ word ]
  Prepositional phrase → prepPhraseWords phrase
  Coordinate coordinated → coordinatedWords nounModifierWords coordinated
  Possessive possessive → possessiveWords possessive

-- | The preposition and its adverbs, the object's words, then the
-- | adverbs of the whole phrase, in tree order.
prepPhraseWords ∷ PrepPhrase → Array String
prepPhraseWords (PrepPhrase phrase) = [ phrase.preposition.word ]
  <> (adverbPhraseWords =<< phrase.preposition.modifiers)
  <> nominalWords phrase.object
  <> (adverbPhraseWords =<< phrase.phraseModifiers)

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
