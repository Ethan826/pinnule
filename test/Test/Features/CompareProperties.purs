-- | Generated properties of the comparison (P2-T08 ruling 2), over the
-- | existing grammar generators: an analysis has no differences from
-- | itself, and a verb's first word replaced gives exactly its path.
module Test.Features.CompareProperties (compareProperties) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Domain.Grammar
  ( Analysis
  , Clause
  , PredicatePart
  , Sentence(..)
  , predicateParts
  , simplePredicate
  )
import Domain.Grammar.Coordination (Compound(..))
import Features.Compare (differences)
import Features.Validate (writtenWords)
import Test.CompoundAnalysisGenerators (genCompounds)
import Test.CompoundCoordinatedGenerators (genNestedCompounds)
import Test.CoordinatedAnalysisGenerators (genCoordinated)
import Test.GrammarGenerators (genAnalysis)
import Test.NameAnalysisGenerators (genNames)
import Test.NestedAnalysisGenerators (genNestedAnalysis)
import Test.PhraseAnalysisGenerators (genPhrases)
import Test.QuickCheck (Result(..), (===))
import Test.QuickCheck.Gen (Gen, oneOf)
import Test.Sampled (SampledGroup, defaultSizes, property)

compareProperties ∷ SampledGroup
compareProperties =
  { path: [ "Features.Compare, generated" ]
  , checks:
      [ property defaultSizes "an analysis has no differences from itself"
          (unchanged <$> genAny)
      , property defaultSizes
          "a verb's first word replaced gives exactly its path"
          (verbReplaced <$> genAny)
      ]
  }

-- | An analysis from any of the grammar generators.
genAny ∷ Gen Analysis
genAny = oneOf
  ( NonEmptyArray.cons' genAnalysis
      [ genCompounds
      , genNestedCompounds
      , genCoordinated
      , genNames
      , genNestedAnalysis
      , genPhrases
      ]
  )

unchanged ∷ Analysis → Result
unchanged analysis =
  differences { reference: analysis, candidate: analysis } === []

-- | For one alternative with a single predicate: the first verb word
-- | replaced by a word not in the tree, the sentence unchanged.
verbReplaced ∷ Analysis → Result
verbReplaced analysis = case singleClause analysis of
  Just { clause, part } → onlyVerbWord analysis clause part
  Nothing → Success

-- | The analysis against itself with the clause's first verb word
-- | replaced: the word's path alone.
onlyVerbWord ∷ Analysis → Clause → PredicatePart → Result
onlyVerbWord analysis clause part =
  differences { reference: analysis, candidate: replaced }
    === [ "alternatives[0].predicate.verb.words[0]" ]
  where
  replaced = analysis
    { alternatives = NonEmptyArray.singleton
        ( SimpleSentence clause
            { predicate = simplePredicate part
                { verb = part.verb
                    { words = NonEmptyArray.cons' fresh
                        (NonEmptyArray.tail part.verb.words)
                    }
                }
            }
        )
    }
  fresh = "unseen-" <> joinWith "-" (writtenWords analysis.sentence)

-- | The one clause and its single part, if the analysis has one
-- | alternative whose predicate is not compound.
singleClause ∷ Analysis → Maybe { clause ∷ Clause, part ∷ PredicatePart }
singleClause analysis = case NonEmptyArray.toArray analysis.alternatives of
  [ SimpleSentence clause ] → partOf clause (predicateParts clause.predicate)
  _ → Nothing
  where
  partOf clause parts = case parts of
    Single part → Just (clauseWith clause part)
    Coordinated _ → Nothing
  clauseWith clause part = { clause, part }
