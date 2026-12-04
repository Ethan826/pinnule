-- | Generated analyses with names, possessives and appositives (P2-T05):
-- | heads that are nouns or names of one to three words, possessives
-- | among a noun's modifiers with articles, adjectives with an adverb,
-- | attributive nouns and possessives of their own nested up to
-- | `deepestPossessive` levels, and appositives on subjects, objects and
-- | phrases' objects, words of 1 to 30 code points, written out as the
-- | sentence so that every analysis validates. `genBoundaryNames` has
-- | every construct in every value: a named subject with a possessive
-- | chain exactly `deepestPossessive` levels below its first possessive
-- | and an appositive holding a possessive, a phrase whose object has an
-- | appositive, and an object with one.
module Test.NameAnalysisGenerators
  ( deepestPossessive
  , genNames
  , genBoundaryNames
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Domain.Grammar (Analysis, NounPhrase, Sentence(..), predicateWords)
import Domain.Grammar.Head (Head)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , AdverbPhrase(..)
  , Appositive(..)
  , NounModifier
  , PrepPhrase(..)
  , singleNominal
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.NounWords (nominalWords)
import Domain.Grammar.Possessive (Possessive(..), PossessiveModifier(..))
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Compounds (simpleClause)
import Test.LayoutGenerators (genLongWord)
import Test.NameAnalyses (nameHead)
import Test.QuickCheck.Gen (Gen, chooseInt, oneOf, vectorOf)

-- | How many levels of possessives a possessive may hold below it.
deepestPossessive ∷ Int
deepestPossessive = 2

-- | A subject and, half the time, an object, each a noun phrase that may
-- | carry possessives and an appositive, and a one-word verb with up to
-- | two adverbs and phrases.
genNames ∷ Gen Analysis
genNames = analysisOf <$> genSentence
  where
  genSentence = sentenceOf <$> genNounPhrase <*> genLongWord <*> genObject
    <*> genVerbModifiers
  genObject = oneOf
    (NonEmptyArray.cons' (pure Nothing) [ Just <$> genNounPhrase ])
  genVerbModifiers = chooseInt 0 2 >>= flip vectorOf genVerbModifier

-- | Every construct at its limit: see the module header.
genBoundaryNames ∷ Gen Analysis
genBoundaryNames = analysisOf <$> genSentence
  where
  genSentence = sentenceOf <$> genSubject <*> genLongWord
    <*> (Just <$> genWithAppositive)
    <*> (pure <$> genPhraseWith genWithAppositive)
  genSubject = subjectOf <$> genName <*> genChain deepestPossessive
    <*> genAppositiveWith genPossessiveModifiers
  subjectOf head chain appositive =
    { head, modifiers: [ chain ], appositive: Just appositive }
  genPossessiveModifiers = pure <<< Modifier.Possessive <$> genPossessive 0

-- | A noun phrase whose appositive holds an article.
genWithAppositive ∷ Gen NounPhrase
genWithAppositive = phraseOf <$> genHead <*> genAppositiveWith genArticles
  where
  phraseOf head appositive =
    { head, modifiers: [], appositive: Just appositive }
  genArticles = pure <<< Modifier.Article <$> genLongWord

-- | A possessive with a chain of single possessives `levels` below it.
genChain ∷ Int → Gen NounModifier
genChain levels = Modifier.Possessive <$> genChainOf levels

genChainOf ∷ Int → Gen Possessive
genChainOf levels = possessiveOf <$> genPossessor <*> genBelow levels

-- | The chain one level shorter, as the one modifier of a possessive;
-- | none at no levels.
genBelow ∷ Int → Gen (Array PossessiveModifier)
genBelow levels
  | levels <= 0 = pure []
  | otherwise = genNested levels

genNested ∷ Int → Gen (Array PossessiveModifier)
genNested levels = pure <<< NestedPossessive <$> genChainOf (levels - 1)

-- | A noun or a name, up to two modifiers among articles, adjectives and
-- | possessives, and half the time an appositive.
genNounPhrase ∷ Gen NounPhrase
genNounPhrase = phraseOf <$> genHead <*> genModifiers <*> genAppositive
  where
  phraseOf head modifiers appositive = { head, modifiers, appositive }
  genAppositive = oneOf
    ( NonEmptyArray.cons' (pure Nothing)
        [ Just <$> genAppositiveWith genModifiers ]
    )

-- | An appositive whose modifiers the generator given makes.
genAppositiveWith ∷ Gen (Array NounModifier) → Gen Appositive
genAppositiveWith genGiven = appositiveOf <$> genHead <*> genGiven
  where
  appositiveOf head modifiers = SimpleAppositive { head, modifiers }

genModifiers ∷ Gen (Array NounModifier)
genModifiers = chooseInt 0 2 >>= flip vectorOf genNounModifier

genNounModifier ∷ Gen NounModifier
genNounModifier = oneOf
  ( NonEmptyArray.cons' (Modifier.Article <$> genLongWord)
      [ Modifier.Adjective <$> genAdjective
      , Modifier.Possessive <$> genPossessive deepestPossessive
      ]
  )

-- | A possessive with up to two modifiers, possessives among them while
-- | levels remain.
genPossessive ∷ Int → Gen Possessive
genPossessive levels = possessiveOf <$> genPossessor
  <*> (chooseInt 0 2 >>= flip vectorOf (genPossessiveModifier levels))

genPossessiveModifier ∷ Int → Gen PossessiveModifier
genPossessiveModifier levels
  | levels > 0 = genWithDeeper levels
  | otherwise = oneOf (NonEmptyArray.cons' genArticle wordsOnly)

-- | A word modifier, or a possessive one level further down.
genWithDeeper ∷ Int → Gen PossessiveModifier
genWithDeeper levels = oneOf (NonEmptyArray.cons' (genDeeper levels) wordsOnly)

genArticle ∷ Gen PossessiveModifier
genArticle = PossessiveArticle <$> genLongWord

-- | A possessive one level further down.
genDeeper ∷ Int → Gen PossessiveModifier
genDeeper levels = NestedPossessive <$> genPossessive (levels - 1)

-- | The modifiers of a possessive that hold no possessive.
wordsOnly ∷ Array (Gen PossessiveModifier)
wordsOnly =
  [ PossessiveArticle <$> genLongWord
  , PossessiveAdjective <$> genAdjective
  , PossessiveNoun <$> genLongWord
  ]

-- | A possessive noun or name: its last word ends in "'s".
genPossessor ∷ Gen Head
genPossessor = oneOf
  ( NonEmptyArray.cons' (Head.Noun <<< possessed <$> genLongWord)
      [ nameOf <$> genLongWord <*> (possessed <$> genLongWord) ]
  )
  where
  possessed word = word <> "'s"
  nameOf first last = nameHead first [ last ]

-- | A noun, or a name of one to three words.
genHead ∷ Gen Head
genHead = oneOf (NonEmptyArray.cons' (Head.Noun <$> genLongWord) [ genName ])

genName ∷ Gen Head
genName = nameHead <$> genLongWord <*>
  (chooseInt 0 2 >>= flip vectorOf genLongWord)

genAdjective ∷ Gen AdjectivePhrase
genAdjective = adjectiveOf <$> genLongWord
  <*> (chooseInt 0 1 >>= flip vectorOf genAdverb)
  where
  adjectiveOf word modifiers = AdjectivePhrase { word, modifiers }

genAdverb ∷ Gen AdverbPhrase
genAdverb = adverbOf <$> genLongWord
  where
  adverbOf word = AdverbPhrase { word, modifiers: [] }

genVerbModifier ∷ Gen VerbModifier
genVerbModifier = oneOf
  ( NonEmptyArray.cons' (VerbModifier.Adverb <$> genAdverb)
      [ genPhraseWith genNounPhrase ]
  )

-- | A phrase whose object the generator given makes.
genPhraseWith ∷ Gen NounPhrase → Gen VerbModifier
genPhraseWith genObject = phraseOf <$> genLongWord <*> genObject
  where
  phraseOf word object = VerbModifier.Prepositional
    ( PrepPhrase
        { preposition: { word, modifiers: [] }
        , object: singleNominal object
        , phraseModifiers: []
        }
    )

possessiveOf ∷ Head → Array PossessiveModifier → Possessive
possessiveOf head modifiers = Possessive { head, modifiers }

-- | The sentence with its tree's words written out in tree order.
analysisOf ∷ Sentence → Analysis
analysisOf sentence =
  { sentence: joinWith " " (wordsOf sentence) <> "."
  , alternatives: NonEmptyArray.singleton sentence
  }
  where
  wordsOf (SimpleSentence clause) = nominalWords clause.subject
    <> predicateWords clause.predicate

sentenceOf
  ∷ NounPhrase → String → Maybe NounPhrase → Array VerbModifier → Sentence
sentenceOf subject verb directObject modifiers = SimpleSentence
  ( simpleClause subject
      { words: NonEmptyArray.singleton verb, modifiers }
      directObject
  )
