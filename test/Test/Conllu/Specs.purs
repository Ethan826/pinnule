-- | The parser bridge's specs in the fast tier (P2-T06, P2-T06b): the
-- | decoder, the fixtures, the mapping's cases, its generated properties
-- | and the round trip at their small sizes with the round trip's fixed
-- | cases, and the command line in memory and as real processes.
module Test.Conllu.Specs (conlluSpecs) where

import Prelude

import Test.CliConllu (cliConlluSpec)
import Test.Features.FromDependencies (fromDependenciesSpec)
import Test.Features.FromDependenciesCases (fromDependenciesCasesSpec)
import Test.Features.FromDependenciesCoordination
  ( fromDependenciesCoordinationSpec
  )
import Test.Features.FromDependenciesCoordinationFaults
  ( coordinationFaultsSpec
  )
import Test.Features.FromDependenciesCoordinationOrder
  ( coordinationOrderSpec
  )
import Test.Features.FromDependenciesDepth (fromDependenciesDepthSpec)
import Test.Features.FromDependenciesProperties
  ( fromDependenciesProperties
  )
import Test.Features.FromDependenciesReadingFaults (readingFaultsSpec)
import Test.Features.FromDependenciesRoundTrip (roundTripProperties)
import Test.Features.FromDependenciesRoundTripCases (roundTripCasesSpec)
import Test.Features.FromDependenciesWork (fromDependenciesWorkSpec)
import Test.Format.Conllu (conlluSpec)
import Test.Program.CommandConllu (commandConlluSpec)
import Test.Spec (Spec)
import Test.Tier.FastSampled (smallGroup)

conlluSpecs ∷ Spec Unit
conlluSpecs = do
  conlluSpec
  fromDependenciesSpec
  fromDependenciesCasesSpec
  fromDependenciesCoordinationSpec
  coordinationFaultsSpec
  coordinationOrderSpec
  readingFaultsSpec
  fromDependenciesWorkSpec
  fromDependenciesDepthSpec
  smallGroup fromDependenciesProperties
  smallGroup roundTripProperties
  roundTripCasesSpec
  commandConlluSpec
  cliConlluSpec
