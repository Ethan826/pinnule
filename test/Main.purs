module Test.Main (main) where

import Prelude

import Effect (Effect)
import Test.Spec.Runner.Node (runSpecAndExitProcess)
import Test.Spec.Reporter (consoleReporter)

-- | Runs every spec. Empty until the first slice adds one.
main ∷ Effect Unit
main = runSpecAndExitProcess [ consoleReporter ] (pure unit)
