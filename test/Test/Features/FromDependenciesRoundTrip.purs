-- | The round trip (P2-T06b ruling 4): an analysis the bridge can
-- | represent, printed as CoNLL-U by the test's own printer
-- | (`Test.Conllu.Printer`) with a complete enhanced graph, maps back to
-- | exactly the analysis it came from, and validates. The census requires
-- | the generator to emit every role, shared and own modifiers on both
-- | sides, correlatives and understood joiners, so the property cannot
-- | hold on easy cases alone.
module Test.Features.FromDependenciesRoundTrip
  ( roundTripProperties
  , roundTripMismatches
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.String (joinWith)
import Domain.Grammar (Clause, Sentence(..))
import Effect.Class (liftEffect)
import Test.Conllu.Expected (Expected(..))
import Test.Conllu.Printed (conllu, formsOf)
import Test.Conllu.Printer (printedClause)
import Test.Conllu.RoundTripCensus (featuresOf, requiredFeatures)
import Test.Conllu.RoundTripGenerators (genClause)
import Test.Conllu.Verdict (bridged, mismatches)
import Test.QuickCheck (Result, (<?>))
import Test.QuickCheck.Gen (randomSample')
import Test.Sampled (SampledGroup, Sizes, property, sampled)
import Test.Spec.Assertions (shouldEqual)

-- | The round trip's sizes: many clauses, as each is small.
roundTripSizes ∷ Sizes
roundTripSizes = { small: 30, full: 300 }

-- | How many clauses the census reads, in both tiers.
censusSizes ∷ Sizes
censusSizes = { small: 300, full: 300 }

roundTripProperties ∷ SampledGroup
roundTripProperties =
  { path: [ "Features.FromDependencies, the round trip" ]
  , checks:
      [ sampled censusSizes "the generator emits every feature required"
          census
      , property roundTripSizes
          "maps each printed analysis back to itself"
          (roundTrips <$> genClause)
      ]
  }
  where
  census size = do
    sample ← liftEffect (randomSample' size genClause)
    missing sample `shouldEqual` []

-- | The features no clause of the sample holds.
missing ∷ Array Clause → Array String
missing sample = Array.filter (not <<< flip Array.elem found)
  requiredFeatures
  where
  found = Array.nub (Array.concatMap featuresOf sample)

roundTrips ∷ Clause → Result
roundTrips clause = Array.null found
  <?> joinWith "\n" ([ conllu (printedClause clause) ] <> found)
  where
  found = roundTripMismatches clause

-- | How the clause, printed and mapped back, differs from itself.
roundTripMismatches ∷ Clause → Array String
roundTripMismatches clause =
  mismatches (AnalysisExpected analysis) (bridged (conllu printed))
  where
  printed = printedClause clause
  analysis =
    { sentence: joinWith " " (formsOf printed)
    , alternatives: NonEmptyArray.singleton (SimpleSentence clause)
    }
