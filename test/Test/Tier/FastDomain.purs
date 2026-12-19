-- | The fast geometry and metrics specs, independent of layout.
module Test.Tier.FastDomain (fastDomainSpec) where

import Prelude

import Test.Domain.Arithmetic (arithmeticSpec)
import Test.Domain.Coordination (coordinationSpec)
import Test.Domain.Curve (curveSpec)
import Test.Domain.Extent (extentSpec)
import Test.Domain.ExtentStackingSpec (extentStackingSpec)
import Test.Domain.Geometry (geometrySpec)
import Test.Domain.LineWidths (lineWidthsSpec)
import Test.Domain.LineBrute (lineBrute)
import Test.Domain.Primitive (primitiveSpec)
import Test.Domain.Slope (slopeSpec)
import Test.Domain.Simplex (simplexSpec)
import Test.Domain.SimplexVertices (simplexVertices)
import Test.Domain.SlopeShearProperties (slopeShearProperties)
import Test.Domain.TextMetrics (textMetricsSpec)
import Test.Spec (Spec)
import Test.Tier.FastSampled (smallGroup)

fastDomainSpec ∷ Spec Unit
fastDomainSpec = do
  geometrySpec
  arithmeticSpec
  simplexSpec
  smallGroup simplexVertices
  lineWidthsSpec
  smallGroup lineBrute
  primitiveSpec
  slopeSpec
  smallGroup slopeShearProperties
  curveSpec
  extentSpec
  coordinationSpec
  extentStackingSpec
  textMetricsSpec
