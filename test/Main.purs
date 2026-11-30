module Test.Main (main) where

import Prelude

import Effect (Effect)
import Test.Domain.Geometry (geometrySpec)
import Test.Domain.Primitive (primitiveSpec)
import Test.Format.Svg (svgSpec)
import Test.Spec.Reporter (consoleReporter)
import Test.Spec.Runner.Node (runSpecAndExitProcess)

-- | Runs every spec.
main ∷ Effect Unit
main = runSpecAndExitProcess [ consoleReporter ] do
  geometrySpec
  primitiveSpec
  svgSpec
