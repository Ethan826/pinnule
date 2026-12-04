-- | Generated analyses whose adjectives and adverbs carry adverbs of their
-- | own (P2-T02): chains up to `deepest` levels below a noun's or a
-- | verb's modifier, and up to `mostDependents` adverbs on one principal,
-- | with words of 1 to 30 code points, written out as the sentence so
-- | that every analysis validates. `genBoundaryAnalysis` has both limits
-- | in every value it makes: a chain exactly `deepest` levels deep under
-- | the verb and an adjective with exactly `mostDependents` adverbs.
module Test.NestedAnalysisGenerators
  ( genNestedAnalysis
  , genBoundaryAnalysis
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Data.String (joinWith)
import Data.Tuple (Tuple(..))
import Domain.Grammar (Analysis, NounPhrase, Sentence(..))
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , NounModifier
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.NounWords (nounModifierWords)
import Domain.Grammar.VerbModifier (VerbModifier, verbModifierWords)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Compounds (simpleClause)
import Test.LayoutGenerators (deepest, genLongWord, mostDependents)
import Test.PlainClause (plainOf)
import Test.QuickCheck.Gen
  ( Gen
  , chooseInt
  , frequency
  , oneOf
  , vectorOf
  )

-- | A subject, a one-word verb and, half the time, an object, each
-- | phrase with up to three modifiers and the verb with up to three
-- | adverbs, every adjective and adverb with nested adverbs.
genNestedAnalysis ∷ Gen Analysis
genNestedAnalysis = analysisOf <$> genSentence
  where
  genSentence = sentenceOf <$> genPhrase <*> genLongWord <*> genObject
    <*> genVerbModifiers
  genObject = oneOf
    (NonEmptyArray.cons' (pure Nothing) [ Just <$> genPhrase ])
  genVerbModifiers = chooseInt 0 mostDependents
    >>= flip vectorOf (VerbModifier.Adverb <$> genAdverb deepest)

-- | A noun subject whose adjective has `mostDependents` plain adverbs,
-- | and a verb whose adverb has a chain `deepest` levels deep below it.
genBoundaryAnalysis ∷ Gen Analysis
genBoundaryAnalysis = analysisOf <$> genSentence
  where
  genSentence = sentenceOf <$> genSubject <*> genLongWord <*> pure Nothing
    <*> (pure <$> genChain)
  genSubject = phraseOf <$> genLongWord <*> genWide
  phraseOf head modifier =
    { head: Head.Noun head, modifiers: [ modifier ], appositive: Nothing }
  genWide = adjectiveOf <$> genLongWord
    <*> vectorOf mostDependents (Modifier.plainAdverb <$> genLongWord)
  adjectiveOf word modifiers =
    Modifier.Adjective (AdjectivePhrase { word, modifiers })
  genChain = VerbModifier.Adverb <$> genChainOf deepest

-- | An adverb with a chain of adverbs exactly `levels` levels deep below
-- | it, one at each level.
genChainOf ∷ Int → Gen AdverbPhrase
genChainOf levels
  | levels <= 0 = Modifier.plainAdverb <$> genLongWord
  | otherwise = genChainedAdverb levels

-- | An adverb with the chain one level shorter below it.
genChainedAdverb ∷ Int → Gen AdverbPhrase
genChainedAdverb levels =
  chainedAdverb <$> genLongWord <*> genChainOf (levels - 1)

chainedAdverb ∷ String → AdverbPhrase → AdverbPhrase
chainedAdverb word below = AdverbPhrase { word, modifiers: [ below ] }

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

genPhrase ∷ Gen NounPhrase
genPhrase = phraseOf <$> genLongWord <*> genModifiers
  where
  phraseOf head modifiers =
    { head: Head.Noun head, modifiers, appositive: Nothing }
  genModifiers = chooseInt 0 mostDependents >>= flip vectorOf genModifier

genModifier ∷ Gen NounModifier
genModifier = oneOf
  ( NonEmptyArray.cons' (Modifier.Article <$> genLongWord)
      [ adjectiveOf <$> genLongWord <*> genAdverbs deepest
      , Modifier.AttributiveNoun <$> genLongWord
      ]
  )
  where
  adjectiveOf word modifiers =
    Modifier.Adjective (AdjectivePhrase { word, modifiers })

-- | An adverb with up to `levels` levels of adverbs below it.
genAdverb ∷ Int → Gen AdverbPhrase
genAdverb levels = adverbOf <$> genLongWord <*> genAdverbs levels
  where
  adverbOf word modifiers = AdverbPhrase { word, modifiers }

-- | No adverbs three times in five, else one to `mostDependents`, each
-- | with one level fewer below it; none at all at no levels.
genAdverbs ∷ Int → Gen (Array AdverbPhrase)
genAdverbs levels
  | levels <= 0 = pure []
  | otherwise = noneOrSome levels

noneOrSome ∷ Int → Gen (Array AdverbPhrase)
noneOrSome levels = frequency
  ( NonEmptyArray.cons' (Tuple 3.0 (pure []))
      [ Tuple 2.0 (someAdverbs (levels - 1)) ]
  )

someAdverbs ∷ Int → Gen (Array AdverbPhrase)
someAdverbs levels = chooseInt 1 mostDependents
  >>= flip vectorOf (genAdverb levels)

-- | A tree's words in tree order, each modifier's words after its own.
wordsOf ∷ Sentence → Array String
wordsOf sentence = maybe [] plainWords (plainOf sentence)
  where
  plainWords clause = phraseWords clause.subject
    <> [ NonEmptyArray.head clause.predicate.verb.words ]
    <> (verbModifierWords =<< clause.predicate.verb.modifiers)
    <> maybe [] phraseWords clause.predicate.directObject
  phraseWords phrase = [ Head.headLabel phrase.head ]
    <> (nounModifierWords =<< phrase.modifiers)
