-- | Generated analyses whose prepositional phrases have compound objects
-- | that hold coordinated phrases (owner ruling R3 of the P2-T04b
-- | continuation): "I sat" and a phrase whose object is a compound of two
-- | or three nouns, the first bearing a coordination of two or three
-- | phrases and each other one half the time; while levels remain, a
-- | phrase in such a coordination has, half the time, a compound object
-- | of the same kind, so coordinations nest inside forks inside
-- | coordinations. Words are of 1 to 30 code points, written out as the
-- | sentence so that every analysis validates.
module Test.CompoundCoordinatedGenerators
  ( genNestedCompounds
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..), maybe)
import Data.String (joinWith)
import Domain.Grammar (Analysis, Sentence(..), predicateWords)
import Domain.Grammar.Coordination (Joiner)
import Domain.Grammar.Modifier
  ( NounModifier
  , NounPhrase
  , PrepPhrase(..)
  )
import Domain.Grammar.NounWords (nominalWords)
import Test.Analyses (phrase)
import Test.Compounds (coordinatedOf, conjunction, nominalOf, simpleClause)
import Test.CoordinatedAnalyses (nounsCoordinated)
import Test.LayoutGenerators (genLongWord)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase)
import Test.QuickCheck.Gen (Gen, chooseInt, vectorOf)

-- | How many compounds deep a generated phrase nests.
nestingLevels ∷ Int
nestingLevels = 2

-- | The most nouns in a compound and phrases in a coordination.
mostItems ∷ Int
mostItems = 3

-- | "I sat" and a phrase with a compound object holding a coordination.
genNestedCompounds ∷ Gen Analysis
genNestedCompounds = analysisOf <$> genCompoundPhrase nestingLevels

-- | A phrase whose object is a compound of two or three nouns, the first
-- | holding a coordination of phrases, each other one half the time.
genCompoundPhrase ∷ Int → Gen PrepPhrase
genCompoundPhrase levels = do
  preposition ← genLongWord
  first ← genNoun levels true
  count ← chooseInt 1 (mostItems - 1)
  rest ← vectorOf count (genLater levels)
  pure (compoundPhrase preposition first rest)

-- | A later noun of a compound, after its conjunction.
genLater ∷ Int → Gen { joiner ∷ Joiner, item ∷ NounPhrase }
genLater levels = conjunction <$> genLongWord <*> genMaybeHolding
  where
  genMaybeHolding = chooseInt 0 1 >>= holdingIf
  holdingIf choice = genNoun levels (choice == 1)

-- | A noun holding a coordination of phrases, if asked.
genNoun ∷ Int → Boolean → Gen NounPhrase
genNoun levels holding = phrase <$> genLongWord <*> genModifiers levels holding

-- | A coordination of phrases if asked, or no modifier.
genModifiers ∷ Int → Boolean → Gen (Array NounModifier)
genModifiers levels holding =
  if holding then genCoordination levels else pure []

-- | A coordination of two or three phrases, each with a plain object or,
-- | while levels remain, half the time a compound one.
genCoordination ∷ Int → Gen (Array NounModifier)
genCoordination levels = do
  first ← genConjunct levels
  count ← chooseInt 1 (mostItems - 1)
  rest ← vectorOf count (conjunction <$> genLongWord <*> genConjunct levels)
  pure [ coordinationOf first rest ]

coordinationOf
  ∷ NounModifier
  → Array { joiner ∷ Joiner, item ∷ NounModifier }
  → NounModifier
coordinationOf first rest =
  maybe first (nounsCoordinated first) (NonEmptyArray.fromArray rest)

-- | A phrase on a noun: a plain one, or, while levels remain, half the
-- | time one with a compound object.
genConjunct ∷ Int → Gen NounModifier
genConjunct levels = onNoun <$> genConjunctPhrase levels

genConjunctPhrase ∷ Int → Gen PrepPhrase
genConjunctPhrase levels
  | levels <= 1 = genPlainPhrase
  | otherwise = genEitherPhrase levels

genEitherPhrase ∷ Int → Gen PrepPhrase
genEitherPhrase levels = chooseInt 0 1 >>= phraseOf levels

phraseOf ∷ Int → Int → Gen PrepPhrase
phraseOf levels choice
  | choice == 1 = genInnerCompound levels
  | otherwise = genPlainPhrase

-- | A phrase with a compound object, one level further in.
genInnerCompound ∷ Int → Gen PrepPhrase
genInnerCompound levels = genCompoundPhrase (levels - 1)

genPlainPhrase ∷ Gen PrepPhrase
genPlainPhrase = plainOf <$> genLongWord <*> genLongWord
  where
  plainOf preposition noun = prepPhrase preposition (phrase noun [])

compoundPhrase
  ∷ String
  → NounPhrase
  → Array { joiner ∷ Joiner, item ∷ NounPhrase }
  → PrepPhrase
compoundPhrase preposition first rest = case NonEmptyArray.fromArray rest of
  Just later → compoundOf preposition first later
  Nothing → prepPhrase preposition first

compoundOf
  ∷ String
  → NounPhrase
  → NonEmptyArray.NonEmptyArray { joiner ∷ Joiner, item ∷ NounPhrase }
  → PrepPhrase
compoundOf preposition first later = PrepPhrase
  { preposition: { word: preposition, modifiers: [] }
  , object: nominalOf (coordinatedOf Nothing first later) []
  , phraseModifiers: []
  }

-- | "I sat" and the phrase, its words written out in tree order.
analysisOf ∷ PrepPhrase → Analysis
analysisOf toward =
  { sentence: joinWith " " (wordsOf sentence) <> "."
  , alternatives: NonEmptyArray.singleton sentence
  }
  where
  sentence = SimpleSentence
    ( simpleClause (phrase "I" [])
        { words: NonEmptyArray.singleton "sat", modifiers: [ onVerb toward ] }
        Nothing
    )

wordsOf ∷ Sentence → Array String
wordsOf (SimpleSentence clause) = nominalWords clause.subject
  <> predicateWords clause.predicate
