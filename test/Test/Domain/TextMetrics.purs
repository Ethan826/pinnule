-- | The measuring boundary (T03 round 4, F5): a measure is a `Length`,
-- | built only by `mkLength`, which refuses a negative number of units.
-- | `negative/LengthConstructor.purs` shows the constructor is hidden.
module Test.Domain.TextMetrics (textMetricsSpec) where

import Prelude

import Data.Either (Either(..))
import Data.Maybe (Maybe(..), isNothing)
import Domain.Geometry (fromInt)
import Domain.TextMetrics (TextMetrics, lengthUnits, mkLength)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

textMetricsSpec ∷ Spec Unit
textMetricsSpec = describe "Domain.TextMetrics" do
  it "refuses a length of -1 and keeps 0 and 1" do
    unitsOf (-1) `shouldEqual` Nothing
    unitsOf 0 `shouldEqual` Just (fromInt 0)
    unitsOf 1 `shouldEqual` Just (fromInt 1)
  it "cannot build the review's metrics, an advance of -3000" do
    -- Round 4, F5: with an advance of -3000 the slant's span was
    -- 1760 - 3000 + 400 = -840 and it was drawn up and left by
    -- (-504, -672). No such capability can now be built.
    isNothing (withAdvance (-3000)) `shouldEqual` true
    map advanceOfWord (withAdvance 3000)
      `shouldEqual` Just (Right (fromInt 3000))
  where
  unitsOf count = lengthUnits <$> mkLength (fromInt count)
  advanceOfWord metrics = lengthUnits <$> metrics.advance "word"

-- | The reference metric with every string advancing `count` units, if
-- | that is a length.
withAdvance ∷ Int → Maybe TextMetrics
withAdvance count = withLength <$> mkLength (fromInt count)
  where
  withLength length = referenceMetrics { advance = const (Right length) }
