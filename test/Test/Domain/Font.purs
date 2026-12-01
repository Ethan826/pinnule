-- | Measuring with a font table (T04 ruling 2): a string's advance is
-- | ceil(Σ advance(codePoint) × size / unitsPerEm), summed exactly before
-- | the one rounding; the ascent and descent are each rounded up; a code
-- | point the table lacks is `unmeasurable`.
module Test.Domain.Font (fontSpec, sampleTable) where

import Prelude

import Data.Array.NonEmpty (cons')
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Domain.Font (FontTable, codePointsOf, familyOf, fontMetrics, fontTable)
import Domain.FontInstance (defaultInstance)
import Domain.Geometry (Units, fromInt)
import Domain.TextMetrics
  ( Length
  , TextMetrics
  , Unmeasurable
  , lengthUnits
  , mkLength
  , mkPositive
  , positiveCount
  , scaledLength
  , sumLengths
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

fontSpec ∷ Spec Unit
fontSpec = describe "Domain.Font" do
  it "refuses a positive count below one" do
    map positiveCount (mkPositive 0) `shouldEqual` Nothing
    map positiveCount (mkPositive 1) `shouldEqual` Just 1
  it "sums lengths and scales them exactly, rounding up once" do
    map (lengthUnits <<< sumLengths) (lengths [ 584, 495 ])
      `shouldEqual` Just (fromInt 1079)
    map lengthUnits (scaledBy 1079 1600 1000)
      `shouldEqual` Just (fromInt 1727)
    map lengthUnits (scaledBy 495 1600 1000) `shouldEqual` Just (fromInt 792)
    map lengthUnits (scaledBy 0 1600 1000) `shouldEqual` Just (fromInt 0)
  it "reads code points, joining surrogate pairs" do
    codePointsOf "Lo" `shouldEqual` [ 76, 111 ]
    -- U+1D504 is the pair D835 DD04 in UTF-16.
    codePointsOf "\x1D504L" `shouldEqual` [ 120068, 76 ]
    codePointsOf "" `shouldEqual` []
  it "keeps the family" do
    map familyOf sampleTable `shouldEqual` Just "Sample"
  it "measures the sum once, rounded up" do
    -- (584 + 495) × 1600 / 1000 = 1726.4, so 1727.
    advanceAt "Lo" `shouldEqual` Just (Right (fromInt 1727))
    advanceAt "" `shouldEqual` Just (Right (fromInt 0))
    advanceAt "\x1D504" `shouldEqual` Just (Right (fromInt 1600))
  it "does not round up a sum that lands on a whole unit" do
    -- 495 × 1600 / 1000 = 792 exactly.
    advanceAt "o" `shouldEqual` Just (Right (fromInt 792))
  it "rounds the sum, not each code point" do
    -- 584 × 1.6 = 934.4; per code point 935 + 935 = 1870, but the sum
    -- 1168 × 1.6 = 1868.8 rounds to 1869.
    advanceAt "LL" `shouldEqual` Just (Right (fromInt 1869))
  it "rounds the ascent and the descent up" do
    -- 1007 × 1.6 = 1611.2 and 298 × 1.6 = 476.8.
    map (lengthUnits <<< _.ascent) metrics `shouldEqual` Just (fromInt 1612)
    map (lengthUnits <<< _.descent) metrics `shouldEqual` Just (fromInt 477)
  it "names a missing code point and the word that holds it" do
    advanceAt "Lx" `shouldEqual` Just (missing "x" 120 "Lx")
    advanceAt "Lo xL" `shouldEqual` Just (missing "x" 120 "xL")
    -- U+1D505 is not in the table; it is named whole, not by its halves.
    advanceAt "L\x1D505"
      `shouldEqual` Just (missing "\x1D505" 120069 "L\x1D505")
    -- The space itself is missing: the whole text is named.
    advanceAt "L o" `shouldEqual` Just (missing " " 32 "L o")
  where
  metrics = ado
    table ← sampleTable
    size ← mkLength (fromInt 1600)
    in fontMetrics table size
  advanceAt text = measuredBy text <$> metrics
  missing character codePoint word = Left { character, codePoint, word }
  scaledBy length size perEm = ado
    measured ← mkLength (fromInt length)
    times ← mkLength (fromInt size)
    per ← mkPositive perEm
    in scaledLength measured times per

measuredBy ∷ String → TextMetrics → Either Unmeasurable Units
measuredBy text metrics = lengthUnits <$> metrics.advance text

lengths ∷ Array Int → Maybe (Array Length)
lengths = traverse (mkLength <<< fromInt)

-- | EB Garamond's L and o, its ascender and descender, at 1000 units per
-- | em, and U+1D504 at one em; no space.
sampleTable ∷ Maybe FontTable
sampleTable = ado
  unitsPerEm ← mkPositive 1000
  ascender ← mkPositive 1007
  descender ← mkLength (fromInt 298)
  advances ← traverse advanceOf
    (cons' (Tuple 76 584) [ Tuple 111 495, Tuple 120068 1000 ])
  in
    fontTable
      { family: "Sample"
      , unitsPerEm
      , ascender
      , descender
      , advances
      , fontInstance: defaultInstance
      }
  where
  advanceOf (Tuple codePoint advance) =
    Tuple codePoint <$> mkLength (fromInt advance)