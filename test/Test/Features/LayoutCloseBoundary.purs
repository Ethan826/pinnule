-- | The lowered start at its boundary (G4c procedure step 3, R15),
-- | checked by the polygon oracle written apart from layout
-- | (`Test.Overlap`, `Test.OverlapMargin`) with geometry of the test's
-- | own: the word as `slantAt` draws it, slid along its
-- | slant to start exactly at the lowered start, so that no lattice step
-- | hides a start that is short. Its slack is the most it may start
-- | nearer the line and still keep an em / 16 from the divider, found by
-- | the oracle: in the fixed metric at 1.2 tall letters, 86 on a heavy
-- | line and 105 on a light one, about 0.2 tall letters (224) less the
-- | em / 16 and the stroke's half width along the slant, 75 × 33 / 65 or
-- | 38 × 33 / 65, with what rounding the start up adds. Polygons are
-- | compared at 3640 times the oracle's scale (65 × 56), at which the
-- | slide has whole coordinates.
module Test.Features.LayoutCloseBoundary
  ( layoutCloseBoundarySpec
  , dividerOf
  , dividerStroke
  , hairOf
  , scaled
  , big
  , fixedStyle
  ) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Diagram (Divider(..), Role(..))
import Domain.Fragment (Fragment, shift)
import Domain.Geometry (Point(..), Units, fromInt, toBigInt)
import Domain.Primitive (Primitive(..), Segment)
import Features.Layout.DividerStart (closeDistances, loweredStart)
import Features.Layout.Dividers (dividerFragment)
import Features.Layout.Slant (slantAt)
import Features.Layout.SlantSpacing (Support(..))
import Features.Layout.Style
  ( Style
  , StyleErrors
  , fontOf
  , halfStroke
  , mkStyle
  , settingsAt
  , settingsOf
  , sixteenthOfEm
  , sizeOf
  )
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Deferred (deferred)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.Metrics (referenceMetrics)
import Test.Overlap (Polygon, partsPerUnit, strokeRectangle, textQuadrilateral)
import Test.OverlapMargin (apartBy)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCloseBoundarySpec ∷ Spec Unit
layoutCloseBoundarySpec =
  describe "Features.Layout, the lowered start at its boundary" do
    it "keeps a hair with each word exactly at its lowered start"
      $ deferred \_ →
          map tooNearAtStart (fixedStyle unit) `shouldEqual` Right []
    it "keeps a hair at the lowered start, in EB Garamond" $ deferred \_ →
      withGaramond (garamondSettings unit) \_ style →
        tooNearAtStart style `shouldEqual` []
    it "comes within a hair one unit past the slack it measures"
      $ deferred \_ →
          map slackTight (fixedStyle unit) `shouldEqual` Right []

-- | Each word, line weight and whole distance of the window at which the
-- | word, starting exactly at the lowered start, comes nearer the
-- | divider's stroke than a hair, or cannot be read.
tooNearAtStart ∷ Style → Array String
tooNearAtStart style = map caseName (Array.filter (not <<< clear) cases)
  where
  cases = do
    role ← [ Primary, Secondary ]
    word ← words
    distance ← distancesOf style
    pure { role, word, distance }
  clear { role, word, distance } =
    apartShort style role word distance zero == Just true
  caseName { role, word, distance } =
    show role <> " " <> word <> " " <> show distance

-- | Each word and line weight at whose slack, at the window's farthest
-- | distance, the word does not keep a hair, or does one unit past it.
slackTight ∷ Style → Array String
slackTight style = map caseName (Array.filter (not <<< tight) cases)
  where
  distance = (closeDistances style).most
  cases = do
    role ← [ Primary, Secondary ]
    word ← words
    pure { role, word }
  at { role, word } short = apartShort style role word distance (big short)
  tight key = at key (slackOf (at key)) == Just true
    && at key (slackOf (at key) + 1) == Just false
  caseName key@{ role, word } =
    show role <> " " <> word <> " slack " <> show (slackOf (at key))

-- | The most whole units, from 0 to 4000, by which the start may move
-- | nearer the line and keep a hair; -1 if none.
slackOf ∷ (Int → Maybe Boolean) → Int
slackOf apartAt
  | apartAt 0 /= Just true = -1
  | otherwise = halving apartAt 0 4000

-- | The last position clear, between one known clear and one known near,
-- | by halving the span between them.
halving ∷ (Int → Maybe Boolean) → Int → Int → Int
halving apartAt clear near
  | near - clear <= 1 = clear
  | otherwise = narrowed apartAt clear near

-- | The half of the span, on either side of its middle, that holds the
-- | last position clear, searched again.
narrowed ∷ (Int → Maybe Boolean) → Int → Int → Int
narrowed apartAt clear near = halving apartAt half.clear half.near
  where
  middle = (clear + near) / 2
  half =
    if apartAt middle == Just true then { clear: middle, near }
    else { clear, near: middle }

-- | Words of one letter, of an x-height's letters, of a tall first
-- | letter, and long.
words ∷ Array String
words = [ "o", "m", "the", "Suspension", "dangerous" ]

distancesOf ∷ Style → Array Units
distancesOf style = Array.filter (_ <= window.most)
  (map ((window.least <> _) <<< fromInt) (Array.range 0 600))
  where
  window = closeDistances style

-- | Whether the last word of a slant hanging from a line of the role
-- | given, starting `short` units nearer the line than the lowered start,
-- | keeps a hair from the stroke of the subject divider standing the
-- | distance away. The word's start along the slant from the line's
-- | lower edge, e below its top, is a / 65 - 65 e / 56 for a drawn start
-- | of a / 65 from the top; it slides back n / 3640 along (33, 56) / 65,
-- | where n = 56 a - 4225 e - 3640 (lowered start - short).
apartShort ∷ Style → Role → String → Units → BigInt → Maybe Boolean
apartShort style role word distance short = do
  size ← either (const Nothing) Just (sizeOf style word)
  label ← Array.head (Array.mapMaybe labelOf (slant size).primitives)
  box ← textQuadrilateral
    { start: label.start
    , direction: label.direction
    , advance: toBigInt size.advance
    , above: toBigInt (fontOf style).ascent
    , below: toBigInt (fontOf style).descent
    }
  stroke ← dividerStroke style role distance
  let
    along = big 33 * xOf label.start + big 56 * yOf label.start
    edge = toBigInt (halfStroke style role)
    start = toBigInt (loweredStart style role) - short
    slide = (big 56 * along - big 4225 * edge - fine * start) * partsPerUnit
      / big 65
    moved v = { x: fine * v.x - big 33 * slide, y: fine * v.y - big 56 * slide }
  pure
    (apartBy (fine * hairOf style) (map moved box) (map (scaled fine) stroke))
  where
  anchor =
    { attachment: Point { x: mempty, y: mempty }
    , role: Secondary
    , support: BesideDivider role
    }
  slant size = slantAt style anchor mempty word size
  labelOf primitive = case primitive of
    LabelPrimitive label → Just label
    _ → Nothing

-- | The drawn stroke of the subject divider of a line of the role given,
-- | its center the position given along the line.
dividerStroke ∷ Style → Role → Units → Maybe Polygon
dividerStroke style role position = do
  segment ← Array.head (Array.mapMaybe segmentOf divider.primitives)
  strokeRectangle segment
  where
  divider = shift position (dividerOf style role)

  segmentOf ∷ Primitive → Maybe Segment
  segmentOf primitive = case primitive of
    SegmentPrimitive segment → Just segment
    _ → Nothing

dividerOf ∷ Style → Role → Fragment
dividerOf style role = dividerFragment style
  { divider: SubjectPredicate role, height: mempty, lineRole: role }

hairOf ∷ Style → BigInt
hairOf style = toBigInt (sixteenthOfEm (settingsOf style))

-- | The factor, 65 × 56, by which the slid word's polygons are scaled.
fine ∷ BigInt
fine = big 3640

scaled ∷ BigInt → { x ∷ BigInt, y ∷ BigInt } → { x ∷ BigInt, y ∷ BigInt }
scaled factor v = { x: factor * v.x, y: factor * v.y }

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y

big ∷ Int → BigInt
big = BigInt.fromInt

fixedStyle ∷ Unit → Either String Style
fixedStyle _ = lmap show
  ( mkStyle referenceMetrics (settingsAt (fromInt 1600))
      ∷ Either (Variant (StyleErrors ())) Style
  )
