-- | Generated analyses with joined modifiers, each feature G4b must be
-- | checked on forced into every one (`Test.Features.LayoutCoordinatedForced`):
-- | coordinations of two to four conjuncts on the subject and the verb, the
-- | subject's first conjunct a phrase whose object holds a coordination of
-- | its own, its first joiner "yet", which descends, and its last conjunct
-- | a word ending in "g", which descends. The rest is generated as
-- | `Test.CoordinatedAnalysisGenerators` generates it.
module Test.CoordinatedForcedGenerators
  ( genForcedCoordinated
  , forcedMost
  , descendingJoiner
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis)
import Domain.Grammar.Coordination (Joiner(..))
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( AdjectivePhrase(..)
  , NounModifier
  , NounPhrase
  , PrepPhrase(..)
  , singleNominal
  )
import Domain.Grammar.Modifier as Modifier
import Test.CoordinatedAnalysisGenerators
  ( analysisFrom
  , fewestConjuncts
  , genAdjective
  , genNounConjunct
  , genVerbModifiers
  , sentenceOf
  )
import Test.LayoutGenerators (genInkedWord)
import Test.QuickCheck.Gen (Gen, chooseInt, vectorOf)

-- | The most conjuncts a forced group has.
forcedMost ∷ Int
forcedMost = 4

-- | The joiner every forced group writes first, which descends.
descendingJoiner ∷ String
descendingJoiner = "yet"

genForcedCoordinated ∷ Gen Analysis
genForcedCoordinated = do
  nouns ← chooseInt fewestConjuncts forcedMost
  verbs ← chooseInt fewestConjuncts forcedMost
  analysisFrom <$>
    ( sentenceOf <$> genForcedSubject nouns <*> genInkedWord
        <*> genVerbModifiers verbs
    )

genForcedSubject ∷ Int → Gen NounPhrase
genForcedSubject count = subjectOf <$> genInkedWord <*> genInkedWord
  <*> genAdjective
  <*> genForcedGroup count
  where
  subjectOf head article adjective coordinated =
    { head: Head.Noun head
    , modifiers: [ Modifier.Article article, adjective, coordinated ]
    , appositive: Nothing
    }

-- | A group of `count` conjuncts, at least two: a phrase holding a group,
-- | "yet", any conjuncts, and last a word ending in "g".
genForcedGroup ∷ Int → Gen NounModifier
genForcedGroup count = groupOf <$> genHolding <*> genMiddle <*> genLast
  where
  groupOf first middle last = Modifier.Coordinate
    { first, rest: forcedGaps middle last, correlative: Nothing }
  genMiddle = vectorOf (count - 2) genNounConjunct
  genLast = descendingAdjective <$> genInkedWord

-- | The gaps after the first conjunct: "yet" first, then "and" before
-- | each conjunct after it.
forcedGaps
  ∷ Array NounModifier
  → NounModifier
  → NonEmptyArray { joiner ∷ Joiner, item ∷ NounModifier }
forcedGaps middle last =
  NonEmptyArray.mapWithIndex gapAt (NonEmptyArray.snoc' middle last)
  where
  gapAt index item
    | index == 0 = yetBefore item
    | otherwise = andBefore item
  yetBefore item = { joiner: Conjunction descendingJoiner, item }
  andBefore item = { joiner: Conjunction "and", item }

-- | An adjective whose word ends in "g".
descendingAdjective ∷ String → NounModifier
descendingAdjective word = Modifier.Adjective
  (AdjectivePhrase { word: word <> "g", modifiers: [] })

-- | A phrase whose object holds a group of two adjectives.
genHolding ∷ Gen NounModifier
genHolding = holdingOf <$> genInkedWord <*> genInkedWord <*> genInkedWord
  <*> genAdjective
  <*> genAdjective
  where
  holdingOf preposition head article first second =
    Modifier.Prepositional
      ( PrepPhrase
          { preposition: { word: preposition, modifiers: [] }
          , object: singleNominal
              { head: Head.Noun head
              , modifiers:
                  [ Modifier.Article article, innerGroup first second ]
              , appositive: Nothing
              }
          , phraseModifiers: []
          }
      )
  innerGroup first second = Modifier.Coordinate
    { first
    , rest: NonEmptyArray.singleton
        { joiner: Conjunction "and", item: second }
    , correlative: Nothing
    }
