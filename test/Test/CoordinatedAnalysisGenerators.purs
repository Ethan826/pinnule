-- | Generated analyses with coordinated modifiers (P2-T04b): a subject
-- | with an article and an adjective beside a coordination of two to five
-- | adjectives, attributive nouns and phrases, mixed, and a verb with an
-- | adverb beside a coordination of two to five adverbs and phrases, each
-- | phrase's object carrying an article and, while levels remain, a phrase
-- | of its own, so phrases nest inside the conjuncts; joiners written or
-- | understood; words of 1 to 30 code points, among them "g" and "y",
-- | which descend (`Test.LayoutGenerators`, `genInkedWord`), written out
-- | as the sentence so that every analysis validates (an understood
-- | joiner is not written). `genManyCoordinated` gives both coordinations
-- | five conjuncts; `Test.CoordinatedForcedGenerators` builds on the
-- | generators exported here.
module Test.CoordinatedAnalysisGenerators
  ( fewestConjuncts
  , mostConjuncts
  , genCoordinated
  , genManyCoordinated
  , genAdjective
  , genNounConjunct
  , genVerbModifiers
  , sentenceOf
  , analysisFrom
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Data.Tuple (Tuple(..))
import Domain.Grammar (Analysis, Sentence(..), predicateWords)
import Domain.Grammar.Coordination (Joiner(..))
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , NounModifier
  , NounPhrase
  , PrepPhrase(..)
  , singleNominal
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.NounWords (nominalWords)
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Compounds (simpleClause)
import Test.LayoutGenerators (genInkedWord)
import Test.QuickCheck.Gen (Gen, chooseInt, frequency, oneOf, vectorOf)

-- | The fewest and the most conjuncts a generated coordination has.
fewestConjuncts ∷ Int
fewestConjuncts = 2

mostConjuncts ∷ Int
mostConjuncts = 5

-- | How many phrases deep a phrase in a conjunct may nest.
deepestPhrase ∷ Int
deepestPhrase = 2

-- | Coordinations of two to five conjuncts on the subject and the verb.
genCoordinated ∷ Gen Analysis
genCoordinated = do
  nouns ← chooseInt fewestConjuncts mostConjuncts
  verbs ← chooseInt fewestConjuncts mostConjuncts
  analysisWith nouns verbs

-- | Coordinations of five conjuncts on the subject and the verb.
genManyCoordinated ∷ Gen Analysis
genManyCoordinated = analysisWith mostConjuncts mostConjuncts

-- | The subject's coordination of `nouns` conjuncts and the verb's of
-- | `verbs`, each beside another modifier.
analysisWith ∷ Int → Int → Gen Analysis
analysisWith nouns verbs = analysisFrom <$> genSentence
  where
  genSentence = sentenceOf <$> genSubject nouns <*> genInkedWord
    <*> genVerbModifiers verbs

genSubject ∷ Int → Gen NounPhrase
genSubject count = subjectOf <$> genInkedWord <*> genInkedWord
  <*> genAdjective
  <*> genNounCoordination count
  where
  subjectOf head article adjective coordinated =
    { head: Head.Noun head
    , modifiers: [ Modifier.Article article, adjective, coordinated ]
    , appositive: Nothing
    }

genVerbModifiers ∷ Int → Gen (Array VerbModifier)
genVerbModifiers count = besides <$> genAdverb <*> genVerbCoordination count
  where
  besides adverb coordinated = [ VerbModifier.Adverb adverb, coordinated ]

genNounCoordination ∷ Int → Gen NounModifier
genNounCoordination count = nounsOf <$> genNounConjunct
  <*> genGaps (count - 1) genNounConjunct
  where
  nounsOf first rest = Modifier.Coordinate { first, rest, correlative: Nothing }

genVerbCoordination ∷ Int → Gen VerbModifier
genVerbCoordination count = verbsOf <$> genVerbConjunct
  <*> genGaps (count - 1) genVerbConjunct
  where
  verbsOf first rest =
    VerbModifier.Coordinate { first, rest, correlative: Nothing }

-- | `count` items, at least one, each after its joiner.
genGaps
  ∷ ∀ a. Int → Gen a → Gen (NonEmptyArray { joiner ∷ Joiner, item ∷ a })
genGaps count genItem = NonEmptyArray.cons' <$> genGap <*> vectorOf
  (count - 1)
  genGap
  where
  genGap = gapOf <$> genJoiner <*> genItem
  gapOf joiner item = { joiner, item }

-- | A written conjunction or an understood one.
genJoiner ∷ Gen Joiner
genJoiner = oneOf
  (NonEmptyArray.cons' (Conjunction <$> genInkedWord) [ understood ])
  where
  understood = Understood <$> genInkedWord

-- | An adjective with up to one adverb, an attributive noun or a phrase.
genNounConjunct ∷ Gen NounModifier
genNounConjunct = frequency (NonEmptyArray.cons' adjectives [ nouns, phrases ])
  where
  adjectives = Tuple 2.0 genAdjective
  nouns = Tuple 1.0 (Modifier.AttributiveNoun <$> genInkedWord)
  phrases = Tuple 2.0 (Modifier.Prepositional <$> genPhrase deepestPhrase)

-- | An adverb with up to one adverb, or a phrase.
genVerbConjunct ∷ Gen VerbModifier
genVerbConjunct = oneOf (NonEmptyArray.cons' adverbs [ phrases ])
  where
  adverbs = VerbModifier.Adverb <$> genAdverb
  phrases = VerbModifier.Prepositional <$> genPhrase deepestPhrase

-- | A phrase whose object has an article and, while levels remain, half
-- | the time a phrase of its own.
genPhrase ∷ Int → Gen PrepPhrase
genPhrase levels = phraseOf <$> genInkedWord <*> genInkedWord <*> genInkedWord
  <*> genNested levels
  where
  phraseOf preposition head article nested = PrepPhrase
    { preposition: { word: preposition, modifiers: [] }
    , object: singleNominal
        { head: Head.Noun head
        , modifiers: [ Modifier.Article article ] <> nested
        , appositive: Nothing
        }
    , phraseModifiers: []
    }

-- | No phrase, or, while levels remain, one a level shorter.
genNested ∷ Int → Gen (Array NounModifier)
genNested levels
  | levels <= 1 = pure []
  | otherwise = genMaybeNested levels

genMaybeNested ∷ Int → Gen (Array NounModifier)
genMaybeNested levels = chooseInt 0 1 >>= flip vectorOf genShorter
  where
  genShorter = Modifier.Prepositional <$> genPhrase (levels - 1)

genAdjective ∷ Gen NounModifier
genAdjective = adjectiveOf <$> genInkedWord <*> genAdverbs
  where
  adjectiveOf word modifiers =
    Modifier.Adjective (AdjectivePhrase { word, modifiers })

genAdverb ∷ Gen AdverbPhrase
genAdverb = adverbOf <$> genInkedWord <*> genAdverbs
  where
  adverbOf word modifiers = AdverbPhrase { word, modifiers }

-- | No adverb or one, which nothing modifies.
genAdverbs ∷ Gen (Array AdverbPhrase)
genAdverbs = chooseInt 0 1 >>= flip vectorOf genPlain
  where
  genPlain = Modifier.plainAdverb <$> genInkedWord

-- | The sentence with its tree's written words in tree order.
analysisFrom ∷ Sentence → Analysis
analysisFrom sentence =
  { sentence: joinWith " " (wordsOf sentence) <> "."
  , alternatives: NonEmptyArray.singleton sentence
  }

sentenceOf ∷ NounPhrase → String → Array VerbModifier → Sentence
sentenceOf subject verb modifiers = SimpleSentence
  ( simpleClause subject
      { words: NonEmptyArray.singleton verb, modifiers }
      Nothing
  )

wordsOf ∷ Sentence → Array String
wordsOf (SimpleSentence clause) = nominalWords clause.subject
  <> predicateWords clause.predicate
