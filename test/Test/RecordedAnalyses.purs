-- | The sentences of two joined groups whose recorded conjunctions the
-- | oracles are tried on (`Test.Features.LayoutCoordinatedRecords`): one
-- | joined by "yet", which descends, and one by "and", which does not.
module Test.RecordedAnalyses
  ( yetGroups
  , plainGroups
  ) where

import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis)
import Test.Analyses (adjective, adverb, analysisOf, clauseOf, phrase, verb)
import Test.Compounds (conjunction)
import Test.CoordinatedAnalyses (nounsCoordinated, verbsCoordinated)
import Test.PhraseAnalyses (the)

-- | The two groups, each joined by "yet".
yetGroups ∷ Analysis
yetGroups = analysisOf sentence []
  (clauseOf powers (verb "sin" []) Nothing [ adverbs ])
  where
  sentence = "The mental yet gray powers sin deliberately yet presumptuously."
  powers = phrase "powers" [ the "The", adjectives ]
  adjectives = nounsCoordinated (adjective "mental")
    (NonEmptyArray.singleton (conjunction "yet" (adjective "gray")))
  adverbs = verbsCoordinated (adverb "deliberately")
    (NonEmptyArray.singleton (conjunction "yet" (adverb "presumptuously")))

-- | "The mental and moral powers sin deliberately and presumptuously.",
-- | whose words do not descend.
plainGroups ∷ Analysis
plainGroups = analysisOf sentence []
  (clauseOf powers (verb "sin" []) Nothing [ adverbs ])
  where
  sentence =
    "The mental and moral powers sin deliberately and presumptuously."
  powers = phrase "powers" [ the "The", adjectives ]
  adjectives = nounsCoordinated (adjective "mental")
    (NonEmptyArray.singleton (conjunction "and" (adjective "moral")))
  adverbs = verbsCoordinated (adverb "deliberately")
    (NonEmptyArray.singleton (conjunction "and" (adverb "presumptuously")))
