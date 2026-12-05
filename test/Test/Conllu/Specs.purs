-- | The parser bridge's specs in the fast tier (P2-T06): the decoder, the
-- | fixtures, the mapping's cases and its generated properties at their
-- | small sizes, and the command line in memory and as real processes.
module Test.Conllu.Specs (conlluSpecs) where

import Prelude

import Test.CliConllu (cliConlluSpec)
import Test.Features.FromDependencies (fromDependenciesSpec)
import Test.Features.FromDependenciesCases (fromDependenciesCasesSpec)
import Test.Features.FromDependenciesDepth (fromDependenciesDepthSpec)
import Test.Features.FromDependenciesProperties
  ( fromDependenciesProperties
  )
import Test.Format.Conllu (conlluSpec)
import Test.Program.CommandConllu (commandConlluSpec)
import Test.Spec (Spec)
import Test.Tier.FastSampled (smallGroup)

conlluSpecs ∷ Spec Unit
conlluSpecs = do
  conlluSpec
  fromDependenciesSpec
  fromDependenciesCasesSpec
  fromDependenciesDepthSpec
  smallGroup fromDependenciesProperties
  commandConlluSpec
  cliConlluSpec
