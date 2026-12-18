-- | Generated analyses with prepositional phrases (P2-T03): phrases on
-- | nouns and on the verb, among articles, adjectives with adverbs and
-- | attributive nouns, nested in their objects up to `deepestPhrase`
-- | levels, each with up to two adverbs of its preposition and one of the
-- | whole phrase, words of 1 to 30 code points, written out as the
-- | sentence so that every analysis validates. `genBoundaryPhrases` has
-- | the limits in every value it makes: a chain of phrases exactly
-- | `deepestPhrase` deep under the subject, every phrase in it with an
-- | adverb of its preposition and one of the whole phrase, and its objects
-- | carrying other modifiers beside the next phrase.
module Test.PhraseAnalysisGenerators
  ( deepestPhrase
  , genPhrases
  , genBoundaryPhrases
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Data.Traversable (sequence)
import Data.Tuple (Tuple(..))
import Domain.Grammar
  ( Analysis
  , NounPhrase
  , Sentence(..)
  , predicateWords
  )
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , NounModifier
  , PrepPhrase(..)
  , singleNominal
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.NounWords (nominalWords)
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Compounds (simpleClause)
import Test.LayoutGenerators (genLongWord)
import Test.QuickCheck.Gen (Gen, chooseInt, frequency, oneOf, vectorOf)

-- | How many phrases deep the generated chains go.
deepestPhrase ∷ Int
deepestPhrase = 4

-- | A subject and, half the time, an object, each with up to three
-- | modifiers, and a one-word verb with up to three adverbs and phrases.
genPhrases ∷ Gen Analysis
genPhrases = analysisOf <$> genSentence
  where
  genSentence = sentenceOf <$> genNounPhrase deepestPhrase <*> genLongWord
    <*> genObject
    <*> genVerbModifiers
  genObject = oneOf (NonEmptyArray.cons' (pure Nothing) [ genSomeObject ])
  genSomeObject = Just <$> genNounPhrase deepestPhrase
  genVerbModifiers = chooseInt 0 3 >>= flip vectorOf genVerbModifier

-- | A subject whose phrase chain is `deepestPhrase` deep, every phrase
-- | with both kinds of adverb, and a verb with an adverb and such a
-- | phrase.
genBoundaryPhrases ∷ Gen Analysis
genBoundaryPhrases = analysisOf <$> genSentence
  where
  genSentence = sentenceOf <$> genSubject <*> genLongWord <*> pure Nothing
    <*> genVerbModifiers
  genSubject = phraseOf <$> genLongWord <*> (pure <$> genChain deepestPhrase)
  phraseOf head modifiers =
    { head: Head.Noun head, modifiers, appositive: Nothing }
  genVerbModifiers = sequence
    [ VerbModifier.Adverb <$> genAdverb 1
    , VerbModifier.Prepositional <$> genFullPhrase (pure [])
    ]

-- | A phrase on a noun with a chain of phrases `levels` deep in it,
-- | counting itself, each object also carrying an article and an
-- | adjective with an adverb.
genChain ∷ Int → Gen NounModifier
genChain levels = Modifier.Prepositional <$> genFullPhrase (genBeside levels)

-- | An article, an adjective with an adverb and the chain one level
-- | shorter, while levels remain.
genBeside ∷ Int → Gen (Array NounModifier)
genBeside levels
  | levels <= 1 = pure []
  | otherwise = genBesides levels

-- | An article, an adjective with an adverb and the chain one level
-- | shorter.
genBesides ∷ Int → Gen (Array NounModifier)
genBesides levels = besides <$> genLongWord <*> genAdjective <*> genShorter
  where
  genShorter = genChain (levels - 1)
  besides word adjective next = [ Modifier.Article word, adjective, next ]

-- | A phrase with one adverb of its preposition and one of itself, its
-- | object's modifiers from the generator given.
genFullPhrase ∷ Gen (Array NounModifier) → Gen PrepPhrase
genFullPhrase genModifiers = phraseOf <$> genLongWord <*> genAdverb 1
  <*> genLongWord
  <*> genModifiers
  <*> genAdverb 1
  where
  phraseOf word ofPreposition head modifiers ofPhrase = PrepPhrase
    { preposition: { word, modifiers: [ ofPreposition ] }
    , object: singleNominal
        { head: Head.Noun head, modifiers, appositive: Nothing }
    , phraseModifiers: [ ofPhrase ]
    }

genVerbModifier ∷ Gen VerbModifier
genVerbModifier = frequency (NonEmptyArray.cons' adverbs [ phrases ])
  where
  adverbs = Tuple 2.0 (VerbModifier.Adverb <$> genAdverb 1)
  phrases = Tuple 1.0 (VerbModifier.Prepositional <$> genPhrase deepestPhrase)

genNounPhrase ∷ Int → Gen NounPhrase
genNounPhrase levels = phraseOf <$> genLongWord <*> genModifiers
  where
  phraseOf head modifiers =
    { head: Head.Noun head, modifiers, appositive: Nothing }
  genModifiers = chooseInt 0 3 >>= flip vectorOf (genNounModifier levels)

-- | An article, an adjective with up to one adverb, an attributive noun,
-- | or, while levels remain, a phrase.
genNounModifier ∷ Int → Gen NounModifier
genNounModifier levels
  | levels > 0 = genModifierOrPhrase levels
  | otherwise = oneOf (NonEmptyArray.cons' genAdjective wordModifiers)

-- | A word modifier, or a phrase `levels` deep at most; built only while
-- | levels remain, since a generator is a value made when it is named.
genModifierOrPhrase ∷ Int → Gen NounModifier
genModifierOrPhrase levels = oneOf (NonEmptyArray.cons' phrases wordModifiers)
  where
  phrases = Modifier.Prepositional <$> genPhrase levels

wordModifiers ∷ Array (Gen NounModifier)
wordModifiers =
  [ Modifier.Article <$> genLongWord
  , genAdjective
  , Modifier.AttributiveNoun <$> genLongWord
  ]

-- | A phrase with up to two preposition adverbs and one of the phrase,
-- | its object `levels - 1`
-- | phrases deep at most.
genPhrase ∷ Int → Gen PrepPhrase
genPhrase levels = phraseOf <$> genLongWord <*> genAdverbs
  <*> genNounPhrase (levels - 1)
  <*> genWholeAdverb
  where
  genAdverbs = chooseInt 0 2 >>= flip vectorOf (genAdverb 1)
  genWholeAdverb = chooseInt 0 1 >>= flip vectorOf (genAdverb 1)
  phraseOf word ofPreposition object phraseModifiers = PrepPhrase
    { preposition: { word, modifiers: ofPreposition }
    , object: singleNominal object
    , phraseModifiers
    }

genAdjective ∷ Gen NounModifier
genAdjective = adjectiveOf <$> genLongWord <*> genAdverbs
  where
  genAdverbs = chooseInt 0 1 >>= flip vectorOf (genAdverb 0)
  adjectiveOf word modifiers =
    Modifier.Adjective (AdjectivePhrase { word, modifiers })

-- | An adverb with up to `levels` levels of single adverbs below it.
genAdverb ∷ Int → Gen AdverbPhrase
genAdverb levels = adverbOf <$> genLongWord <*> genAdverbsBelow levels
  where
  adverbOf word modifiers = AdverbPhrase { word, modifiers }

-- | No adverb or one, with a level fewer below it; none at no levels.
genAdverbsBelow ∷ Int → Gen (Array AdverbPhrase)
genAdverbsBelow levels
  | levels <= 0 = pure []
  | otherwise = genOneAdverbOrNone levels

genOneAdverbOrNone ∷ Int → Gen (Array AdverbPhrase)
genOneAdverbOrNone levels = chooseInt 0 1 >>= flip vectorOf genShorter
  where
  genShorter = genAdverb (levels - 1)

-- | The sentence with its tree's words written out in tree order.
analysisOf ∷ Sentence → Analysis
analysisOf sentence =
  { sentence: joinWith " " (wordsOf sentence) <> "."
  , alternatives: NonEmptyArray.singleton sentence
  }

sentenceOf
  ∷ NounPhrase → String → Maybe NounPhrase → Array VerbModifier → Sentence
sentenceOf subject verb directObject modifiers = SimpleSentence
  ( simpleClause subject
      { words: NonEmptyArray.singleton verb, modifiers }
      directObject
  )

wordsOf ∷ Sentence → Array String
wordsOf (SimpleSentence clause) = nominalWords clause.subject
  <> predicateWords clause.predicate
