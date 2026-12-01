module Test.MetricsSpec (metricsSpec) where

import Prelude

import Data.Either (Either(..))
import Data.Monoid (power)
import Domain.Geometry (fromInt)
import Domain.TextMetrics (lengthUnits)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | At 1600 units a code point advances 960. In 32-bit Int the product
-- | codePoints × 6 × 1600 first exceeds 2147483647 at 223697 code points
-- | (223696 × 9600 = 2147481600; 223697 × 9600 = 2147491200).
metricsSpec ∷ Spec Unit
metricsSpec = describe "Test.Metrics, the fixed metric" do
  it "measures ruling 3's values at the reference font size" do
    advanceOf "Love" `shouldEqual` Right (fromInt 3840)
    advanceOf "" `shouldEqual` Right (fromInt 0)
    lengthUnits referenceMetrics.ascent `shouldEqual` fromInt 1280
    lengthUnits referenceMetrics.descent `shouldEqual` fromInt 320
  it "measures exactly at and beyond the old Int overflow" do
    -- 223696 × 960 = 214748160, the last length whose product fit.
    advanceOfCount 223696 `shouldEqual` Right (fromInt 214748160)
    -- 223697 × 960 = 214749120, the first whose product overflowed.
    advanceOfCount 223697 `shouldEqual` Right (fromInt 214749120)
    -- 224000 × 960 = 215040000 (it measured −214456729 in Int).
    advanceOfCount 224000 `shouldEqual` Right (fromInt 215040000)
  where
  advanceOf text = lengthUnits <$> referenceMetrics.advance text
  advanceOfCount count = advanceOf (power "a" count)
