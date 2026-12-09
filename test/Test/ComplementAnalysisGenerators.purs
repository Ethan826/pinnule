-- | Generated analyses with complements (P3-T01): one of each form in
-- | every sample, a subjective complement, an objective one after an
-- | object that may be compound, a compound complement of either kind, and
-- | a complement a compound predicate shares. An attribute is a noun
-- | phrase with adjectives and a phrase below it, or an adjective with
-- | adverbs nested up to two deep; verbs carry an adverb or a phrase some
-- | of the time; joiners are written or understood, with a correlative
-- | some of the time. Words are 1 to 30 code points, written out as the
-- | sentence so that every analysis validates.
module Test.ComplementAnalysisGenerators
  ( genComplementSet
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Data.Traversable (sequence)
import Domain.Grammar
  ( Analysis
  , Nominal
  , NounPhrase
  , Predicate
  , Sentence(..)
  , Verb
  , predicateWords
  )
import Domain.Grammar.Complement (Attribute(..), Complement(..))
import Domain.Grammar.Coordination (Compound(..), Joiner(..))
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
import Test.ComplementAnalyses (complementedOf, partWith)
import Test.Compounds (nominalOf)
import Test.LayoutGenerators (genLongWord)
import Test.QuickCheck.Gen (Gen, chooseInt, oneOf, vectorOf)

-- | One analysis of each form, in this order: subjective, objective,
-- | compound, shared.
genComplementSet ∷ Gen (Array Analysis)
genComplementSet = sequence
  [ withPredicate genSubjective
  , withPredicate genObjective
  , withPredicate genCompound
  , withPredicate genShared
  ]

-- | A clause of a generated subject and the predicate.
withPredicate ∷ Gen Predicate → Gen Analysis
withPredicate genPredicate = analysisOf <$> genNounPhrase <*> genPredicate

genSubjective ∷ Gen Predicate
genSubjective = onePart <$> genVerb <*> pure Nothing
  <*> map (Just <<< Subjective <<< Single) genAttribute

genObjective ∷ Gen Predicate
genObjective = onePart <$> genVerb <*> map Just genObject
  <*> map (Just <<< Objective <<< Single) genAttribute

-- | A compound complement of either kind.
genCompound ∷ Gen Predicate
genCompound = oneOf
  (NonEmptyArray.cons' (compoundOf true) [ compoundOf false ])
  where
  compoundOf objective = onePart <$> genVerb <*> objectOf objective
    <*> map (complementOf objective) genAttributes
  objectOf objective
    | objective = Just <$> genObject
    | otherwise = pure Nothing
  complementOf objective attributes
    | objective = Just (Objective attributes)
    | otherwise = Just (Subjective attributes)

-- | Two or three verbs sharing one complement, single or compound.
genShared ∷ Gen Predicate
genShared = do
  first ← bare <$> genVerb
  rest ← genGaps (bare <$> genVerb)
  shared ← oneOf
    (NonEmptyArray.cons' (Single <$> genAttribute) [ genAttributes ])
  pure
    ( complementedOf (Coordinated { first, rest, correlative: Nothing }) Nothing
        (Just shared)
        []
    )
  where
  bare verb = partWith verb Nothing Nothing

-- | A predicate of one part.
onePart ∷ Verb → Maybe Nominal → Maybe Complement → Predicate
onePart verb directObject complement = complementedOf
  (Single (partWith verb directObject complement))
  Nothing
  Nothing
  []

-- | Two or three attributes joined, with a correlative some of the time.
genAttributes ∷ Gen (Compound Attribute)
genAttributes = do
  first ← genAttribute
  rest ← genGaps genAttribute
  correlative ← oneOf
    (NonEmptyArray.cons' (pure Nothing) [ Just <$> genLongWord ])
  pure (Coordinated { first, rest, correlative })

-- | The gaps after the first of two or three items.
genGaps
  ∷ ∀ a
  . Gen a
  → Gen (NonEmptyArray.NonEmptyArray { joiner ∷ Joiner, item ∷ a })
genGaps genItem = do
  first ← gapOf <$> genJoiner <*> genItem
  more ← chooseInt 0 1 >>= flip vectorOf (gapOf <$> genJoiner <*> genItem)
  pure (NonEmptyArray.cons' first more)
  where
  gapOf joiner item = { joiner, item }

genAttribute ∷ Gen Attribute
genAttribute = oneOf
  ( NonEmptyArray.cons' (NounAttribute <$> genNounPhrase)
      [ AdjectiveAttribute <$> genAdjective ]
  )

-- | An adjective with up to two adverbs, each with up to one of its own.
genAdjective ∷ Gen AdjectivePhrase
genAdjective = adjectiveOf <$> genLongWord
  <*> (chooseInt 0 2 >>= flip vectorOf (genAdverb 1))
  where
  adjectiveOf word modifiers = AdjectivePhrase { word, modifiers }

genAdverb ∷ Int → Gen AdverbPhrase
genAdverb levels = adverbOf <$> genLongWord <*> genBelow
  where
  adverbOf word modifiers = AdverbPhrase { word, modifiers }
  genBelow
    | levels > 0 = upToOne (shallower levels)
    | otherwise = pure []
  shallower remaining = genAdverb (remaining - 1)

-- | None of the item, or one.
upToOne ∷ ∀ a. Gen a → Gen (Array a)
upToOne genItem = chooseInt 0 1 >>= flip vectorOf genItem

-- | A direct object: one noun phrase, or two coordinated.
genObject ∷ Gen Nominal
genObject = oneOf
  ( NonEmptyArray.cons' (singleNominal <$> genNounPhrase)
      [ compoundObject <$> genNounPhrase <*> genJoiner <*> genNounPhrase ]
  )
  where
  compoundObject first joiner second = nominalOf
    ( Coordinated
        { first
        , rest: NonEmptyArray.singleton { joiner, item: second }
        , correlative: Nothing
        }
    )
    []

-- | A noun with up to two adjectives, and a phrase some of the time.
genNounPhrase ∷ Gen NounPhrase
genNounPhrase = phraseOf <$> genLongWord <*> genModifiers
  where
  phraseOf head modifiers =
    { head: Head.Noun head, modifiers, appositive: Nothing }
  genModifiers = (<>) <$> (chooseInt 0 2 >>= flip vectorOf genAdjectiveModifier)
    <*> (chooseInt 0 1 >>= flip vectorOf genPhraseModifier)
  genAdjectiveModifier = Modifier.Adjective <<< plain <$> genLongWord
  plain word = AdjectivePhrase { word, modifiers: [] }
  genPhraseModifier = Modifier.Prepositional <$> genPhrase

genPhrase ∷ Gen PrepPhrase
genPhrase = phraseOf <$> genLongWord <*> genLongWord
  where
  phraseOf word head = PrepPhrase
    { preposition: { word, modifiers: [] }
    , object: singleNominal
        { head: Head.Noun head
        , modifiers: [] ∷ Array NounModifier
        , appositive: Nothing
        }
    , phraseModifiers: []
    }

-- | A verb of one word with an adverb or a phrase some of the time.
genVerb ∷ Gen Verb
genVerb = verbOf <$> genLongWord <*>
  (chooseInt 0 1 >>= flip vectorOf genVerbModifier)
  where
  verbOf word modifiers = { words: NonEmptyArray.singleton word, modifiers }

genVerbModifier ∷ Gen VerbModifier
genVerbModifier = oneOf
  ( NonEmptyArray.cons' (VerbModifier.Adverb <$> genAdverb 1)
      [ VerbModifier.Prepositional <$> genPhrase ]
  )

genJoiner ∷ Gen Joiner
genJoiner = oneOf
  ( NonEmptyArray.cons' (Conjunction <$> genLongWord)
      [ Understood <$> genLongWord ]
  )

-- | The clause, its sentence its tree's written words in tree order.
analysisOf ∷ NounPhrase → Predicate → Analysis
analysisOf subject predicate =
  { sentence: joinWith " " words <> "."
  , alternatives: NonEmptyArray.singleton
      (SimpleSentence { subject: subjectNominal, predicate })
  }
  where
  subjectNominal = singleNominal subject
  words = nominalWords subjectNominal <> predicateWords predicate
