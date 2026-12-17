-- | Measuring with a font table (T04 ruling 2): a string's advance is
-- | ceil(Σ advance(codePoint) × size / unitsPerEm), summed exactly before
-- | the one rounding; the ascent and descent are each rounded up; a code
-- | point the table lacks is `unmeasurable`.
module Test.Domain.Font (fontSpec, sampleTable) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray, cons')
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Domain.Font
  ( FontTable
  , codePointsOf
  , familyOf
  , fontMetrics
  , fontTable
  , mkDepth
  )
import Domain.FontInstance (defaultInstance)
import Domain.Geometry (Units, fromInt)
import Domain.TextMetrics
  ( DescenderBox
  , Length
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
  it "gives each descending glyph its box from the string's start" do
    -- p at the start: floor(19 × 1.6) = 30, ceil(333 × 1.6) = 533, down
    -- ceil(285 × 1.6) = 456. L has no record and no box.
    boxesAt "p" `shouldEqual` Just (Right [ box "p" 30 533 456 ])
    boxesAt "L" `shouldEqual` Just (Right [])
    -- In "Lop" the prefixes are 0, 584 and 1079 units: o from
    -- floor(741 × 1.6) = 1185 to ceil(906 × 1.6) = 1450, down
    -- ceil(14 × 1.6) = 23; p from floor(1098 × 1.6) = 1756 to
    -- ceil(1412 × 1.6) = 2260.
    boxesAt "Lop" `shouldEqual` Just
      (Right [ box "o" 1185 1450 23, box "p" 1756 2260 456 ])
  it "keeps ink left of the origin: j's box starts before its advance" do
    -- j at the start: floor(-20 × 1.6) = -32, ceil(157 × 1.6) = 252.
    boxesAt "j" `shouldEqual` Just (Right [ box "j" (-32) 252 460 ])
  it "sums the prefix exactly at a non-divisible em, then rounds once" do
    -- 161 units per em: (21 - 20) × 1600 / 161 = 9.94, so 9; the
    -- rounded advance of L, ceil(21 × 1600 / 161) = 209, would give
    -- floor(209 - 198.76) = 10. Right: ceil(178 × 1600 / 161) =
    -- ceil(1768.94) = 1769; depth ceil(287 × 1600 / 161) = 2853.
    oddBoxesAt "Lj" `shouldEqual` Just (Right [ box "j" 9 1769 2853 ])
  it "names a missing code point when asked for boxes" do
    boxesAt "Lx" `shouldEqual` Just
      (Left { character: "x", codePoint: 120, word: "Lx" })
  where
  box character left right depth =
    { left: fromInt left
    , right: fromInt right
    , depth: fromInt depth
    , character
    }
  boxesAt text = boxesBy text <$> metrics
  oddBoxesAt text = boxesBy text <$> oddMetrics
  oddMetrics = ado
    table ← oddTable
    size ← mkLength (fromInt 1600)
    in fontMetrics table size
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

boxesBy
  ∷ String → TextMetrics → Either Unmeasurable (Array DescenderBox)
boxesBy text metrics = metrics.descenders text

lengths ∷ Array Int → Maybe (Array Length)
lengths = traverse (mkLength <<< fromInt)

-- | EB Garamond's L, o, p and j, its ascender and descender, at 1000
-- | units per em, and U+1D504 at one em; no space. o, p and j have their
-- | descender records from `descenders.json`.
sampleTable ∷ Maybe FontTable
sampleTable = tableWith 1000
  (cons' (Tuple 76 584) [ Tuple 111 495, Tuple 112 519, Tuple 106 226 ])
  [ Tuple 106 { left: -20, right: 157, depth: 287 }
  , Tuple 111 { left: 157, right: 322, depth: 14 }
  , Tuple 112 { left: 19, right: 333, depth: 285 }
  ]

-- | P2-T04d's non-divisible em, 161 units: L advances 21, and j's ink runs
-- | from 20 before its origin.
oddTable ∷ Maybe FontTable
oddTable = tableWith 161 (cons' (Tuple 76 21) [ Tuple 106 226 ])
  [ Tuple 106 { left: -20, right: 157, depth: 287 } ]

tableWith
  ∷ Int
  → NonEmptyArray (Tuple Int Int)
  → Array (Tuple Int { left ∷ Int, right ∷ Int, depth ∷ Int })
  → Maybe FontTable
tableWith perEm advanceTable descenderTable = ado
  unitsPerEm ← mkPositive perEm
  ascender ← mkPositive 1007
  tallLetter ← mkPositive 704
  descender ← mkLength (fromInt 298)
  advances ← traverse advanceOf
    (NonEmptyArray.snoc advanceTable (Tuple 120068 1000))
  descenders ← traverse descenderOf descenderTable
  in
    fontTable
      { family: "Sample"
      , unitsPerEm
      , ascender
      , tallLetter
      , descender
      , advances
      , descenders
      , fontInstance: defaultInstance
      }
  where
  advanceOf (Tuple codePoint advance) =
    Tuple codePoint <$> mkLength (fromInt advance)
  descenderOf (Tuple codePoint record) = Tuple codePoint <$> ado
    depth ← mkDepth (fromInt record.depth)
    in { left: fromInt record.left, right: fromInt record.right, depth }
