-- | Generated analyses with compounds (P2-T04; plan, Review Focus 2):
-- | subjects, predicates, direct objects and objects of prepositions
-- | coordinated, two to six conjuncts, joiners written or understood, a
-- | correlative and shared modifiers some of the time, a shared object or
-- | each part's own, forks nested through objects and phrase objects, and
-- | conjuncts with modifiers and phrases hanging below, words of 1 to 30
-- | code points, written out as the sentence so that every analysis
-- | validates. `genManyConjuncts` always has a subject of five or more.
module Test.CompoundAnalysisGenerators
  ( genCompounds
  , genManyConjuncts
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Data.String (joinWith)
import Domain.Grammar
  ( Analysis
  , Predicate
  , PredicatePart
  , Sentence(..)
  , predicateWords
  )
import Domain.Grammar.Coordination (Compound(..), Joiner(..))
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( Nominal
  , NounModifier
  , NounPhrase
  , PrepPhrase(..)
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.NounWords (nominalWords)
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Compounds (nominalOf, predicateOf)
import Test.LayoutGenerators (genLongWord)
import Test.QuickCheck.Gen (Gen, chooseInt, elements, oneOf, vectorOf)

type Gap a = { joiner ∷ Joiner, item ∷ a }

-- | A compound clause of any shape.
genCompounds ∷ Gen Analysis
genCompounds = analysisOf <$> genSentenceWith (genNominal 2 1)

-- | A compound clause whose subject has five or six conjuncts.
genManyConjuncts ∷ Gen Analysis
genManyConjuncts = analysisOf <$> genSentenceWith (genCoordinated 5 1)

genSentenceWith ∷ Gen Nominal → Gen Sentence
genSentenceWith genSubject = sentenceOf <$> genSubject <*> genPredicate
  where
  sentenceOf subject predicate = SimpleSentence { subject, predicate }

-- | One to four parts; when several, sharing an object half the time,
-- | otherwise each with an object or none, and a shared phrase.
genPredicate ∷ Gen Predicate
genPredicate = do
  count ← chooseInt 1 4
  sharing ← elements (NonEmptyArray.cons' true [ false ])
  let shares = sharing && count > 1
  first ← genPart shares
  gaps ← genGaps count (genPart shares)
  sharedObject ← genSharedObject shares
  shared ← vectorOf (if count > 1 then 1 else 0) genVerbModifier
  pure (predicateOf (compoundOf first gaps Nothing) sharedObject shared)

-- | A shared object when the parts share one.
genSharedObject ∷ Boolean → Gen (Maybe Nominal)
genSharedObject shares
  | shares = map Just (genNominal 2 0)
  | otherwise = pure Nothing

genPart ∷ Boolean → Gen PredicatePart
genPart shares = partOf <$> genLongWord <*> genVerbModifiers <*> genObject
  where
  partOf word modifiers directObject =
    { verb: { words: NonEmptyArray.singleton word, modifiers }, directObject }
  genObject = if shares then pure Nothing else genMaybeObject
  genMaybeObject = oneOf
    (NonEmptyArray.cons' (pure Nothing) [ Just <$> genNominal 2 1 ])

genVerbModifiers ∷ Gen (Array VerbModifier)
genVerbModifiers = chooseInt 0 1 >>= flip vectorOf genVerbModifier

genVerbModifier ∷ Gen VerbModifier
genVerbModifier = VerbModifier.Prepositional <$> genPhrase 0

-- | A nominal: one noun phrase, or `least` or more of them coordinated,
-- | phrases in it nesting `levels` deep.
genNominal ∷ Int → Int → Gen Nominal
genNominal least levels = oneOf
  ( NonEmptyArray.cons' (singleOf <$> genNounPhrase levels)
      [ genCoordinated least levels ]
  )
  where
  singleOf phrase = nominalOf (Single phrase) []

genCoordinated ∷ Int → Int → Gen Nominal
genCoordinated least levels = do
  count ← chooseInt least (least + 1)
  first ← genNounPhrase levels
  gaps ← genGaps count (genNounPhrase levels)
  correlative ← oneOf
    (NonEmptyArray.cons' (pure Nothing) [ Just <$> genLongWord ])
  shared ← chooseInt 0 1 >>= flip vectorOf (adjectiveOf <$> genLongWord)
  pure (nominalOf (compoundOf first gaps correlative) shared)

-- | The gaps after the first of `count` items, each item with its joiner.
genGaps ∷ ∀ a. Int → Gen a → Gen (Array (Gap a))
genGaps count genItem = vectorOf (count - 1) (gapOf <$> genJoiner <*> genItem)
  where
  gapOf joiner item = { joiner, item }

genNounPhrase ∷ Int → Gen NounPhrase
genNounPhrase levels = phraseOf <$> genLongWord <*> genModifiers
  where
  phraseOf head modifiers =
    { head: Head.Noun head, modifiers, appositive: Nothing }
  genModifiers = chooseInt 0 2 >>= flip vectorOf (genNounModifier levels)

genNounModifier ∷ Int → Gen NounModifier
genNounModifier levels
  | levels > 0 = genModifierOrPhrase levels
  | otherwise = adjectiveOf <$> genLongWord

-- | An adjective, or a phrase one level shallower.
genModifierOrPhrase ∷ Int → Gen NounModifier
genModifierOrPhrase levels = oneOf
  ( NonEmptyArray.cons' (adjectiveOf <$> genLongWord)
      [ Modifier.Prepositional <$> genPhrase (levels - 1) ]
  )

-- | A phrase whose object may be compound, nesting `levels` deeper.
genPhrase ∷ Int → Gen PrepPhrase
genPhrase levels = phraseOf <$> genLongWord <*> genNominal 2 levels
  where
  phraseOf word object = PrepPhrase
    { preposition: { word, modifiers: [] }, object, phraseModifiers: [] }

genJoiner ∷ Gen Joiner
genJoiner = oneOf
  ( NonEmptyArray.cons' (Conjunction <$> genLongWord)
      [ Understood <$> genLongWord ]
  )

adjectiveOf ∷ String → NounModifier
adjectiveOf word = Modifier.Adjective (Modifier.plainAdjective word)

-- | The first item and the gaps after it, or the first alone.
compoundOf ∷ ∀ a. a → Array (Gap a) → Maybe String → Compound a
compoundOf first gaps correlative =
  maybe (Single first) coordinated (NonEmptyArray.fromArray gaps)
  where
  coordinated rest = Coordinated { first, rest, correlative }

-- | The sentence with its tree's written words in tree order.
analysisOf ∷ Sentence → Analysis
analysisOf sentence@(SimpleSentence clause) =
  { sentence: joinWith " " words <> "."
  , alternatives: NonEmptyArray.singleton sentence
  }
  where
  words = nominalWords clause.subject <> predicateWords clause.predicate
