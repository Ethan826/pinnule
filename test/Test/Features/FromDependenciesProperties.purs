-- | The bridge is total (P2-T06, Tests): generated CoNLL-U texts, damaged
-- | or whole, and generated trees, well formed or with heads redrawn at
-- | random, give an analysis or a named failure, never an exception; and
-- | every analysis the mapping gives validates. The generator must reach
-- | both outcomes, so neither property holds vacuously.
module Test.Features.FromDependenciesProperties
  ( fromDependenciesProperties
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), isLeft, isRight)
import Data.Variant (Variant)
import Domain.Dependencies (Dependencies)
import Domain.Grammar (Analysis)
import Effect.Class (liftEffect)
import Features.FromDependencies (DependencyErrors, analysisOf)
import Features.Validate (ValidAnalysis, ValidationErrors, validate)
import Test.Conllu.Generators (genConllu, genDependencies, genMalformed)
import Test.Conllu.Verdict (bridged)
import Test.QuickCheck (Result(..), (<?>))
import Test.QuickCheck.Gen (randomSample')
import Test.Sampled (SampledGroup, Sizes, defaultSizes, property, sampled)
import Test.Spec.Assertions (shouldEqual)

-- | How many trees the reach of the generator is judged on, in both
-- | tiers.
reachSizes ∷ Sizes
reachSizes = { small: 200, full: 200 }

fromDependenciesProperties ∷ SampledGroup
fromDependenciesProperties =
  { path: [ "Features.FromDependencies, generated" ]
  , checks:
      [ sampled reachSizes "the trees reach both an analysis and a refusal"
          reachesBoth
      , property defaultSizes
          "maps every generated tree to a valid analysis or a refusal"
          (settled <<< mapped <$> genDependencies)
      , property defaultSizes
          "maps every tree with redrawn heads to a valid analysis or a refusal"
          (settled <<< mapped <$> genMalformed)
      , property defaultSizes
          "decodes and maps every damaged text to a value or a failure"
          (settled <<< bridged <$> genConllu)
      ]
  }
  where
  reachesBoth size = do
    sample ← liftEffect (randomSample' size genDependencies)
    let outcomes = map mapped sample
    [ Array.any isRight outcomes, Array.any isLeft outcomes ]
      `shouldEqual` [ true, true ]

mapped ∷ Dependencies → Either (Variant (DependencyErrors ())) Analysis
mapped sentence = analysisOf sentence

-- | A refusal, or an analysis that validates.
settled ∷ ∀ e. Either e Analysis → Result
settled outcome = case outcome of
  Left _ → Success
  Right analysis → validated analysis

-- | Success if the analysis validates; otherwise a failure showing it.
validated ∷ Analysis → Result
validated analysis =
  validates analysis <?> ("does not validate: " <> show analysis)

validates ∷ Analysis → Boolean
validates analysis = isRight checked
  where
  checked ∷ Either (Variant (ValidationErrors ())) ValidAnalysis
  checked = validate analysis
