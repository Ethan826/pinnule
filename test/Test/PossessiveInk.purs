-- | The "whose" leg in its word's descender band (P3-T02c, owner ruling
-- | R7). In EB Garamond the descent, 298/1000 em, outreaches the text gap,
-- | so D12's leg runs through the band of "whose" below its baseline
-- | before it meets the slant's middle; it passes only because no glyph
-- | of "whose" has ink there, and the same drawing fails once the data
-- | gives one. Layout places the leg by the same rule: with the fixed
-- | metric at the reference settings, a text gap of 175 against a descent
-- | of 320, ink under the middle moves the contact to the nearest lattice
-- | point clear of it, and the drawing passes the oracle.
module Test.PossessiveInk (possessiveInkSpec) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either, either, note)
import Data.Maybe (Maybe, fromMaybe)
import Data.String (Pattern(..), contains)
import Data.Tuple (Tuple(..))
import Data.Variant (Variant)
import Domain.Geometry (fromInt)
import Domain.Primitive (Drawing, Label, Segment)
import Domain.TextMetrics
  ( DescenderBox
  , Length
  , TextMetrics
  , Unmeasurable
  , lengthUnits
  )
import Effect.Aff (Aff)
import Features.Layout.Style (Style, StyleErrors, mkStyle, settingsAt)
import Test.Deferred (deferred)
import Test.DrawingChecks (clearanceFaults)
import Test.DrawingShapes (bodyOf, labelOf, placedStroke, placedText)
import Test.GaramondLayout (drawnAll, garamondSettings, withGaramond)
import Test.Metrics (Ink, descendingMetrics)
import Test.Overlap (Polygon, interiorsMeet)
import Test.PossessiveAdverbAnalyses (unhappyIsTheMan)
import Test.PossessiveDrawn (legOf, middleOf, slantOf)
import Test.RelativeConnectors (connectorsOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | D12's one drawing, its leg and the slant the leg meets.
type Found = { drawing ∷ Drawing, leg ∷ Segment, slant ∷ Segment }

possessiveInkSpec ∷ Spec Unit
possessiveInkSpec = describe "Features.Layout, the \"whose\" leg's band (R7)" do
  it "runs D12's leg through the band of \"whose\" in EB Garamond"
    $ deferred \_ → withGaramond (garamondSettings unit) \metrics style →
        either fail (enteringBand metrics) (foundWith style)
  it "passes D12's leg only while \"whose\" has no ink there"
    $ deferred \_ → withGaramond (garamondSettings unit) \metrics style →
        either fail (inkedOrNot metrics) (foundWith style)
  it "meets the middle with no ink under it, faultless" $ deferred \_ →
    fixedContact [] true
  it "moves the contact off ink under the middle, faultless" $ deferred \_ →
    -- "whose" starts 1935 along its slant, and the middle lies 1630
    -- along the word, within h, from 960 to 1920: the leg from there
    -- leaves the band about 1520 along, through h's ink.
    fixedContact [ fullInk "h" ] false
  where
  fullInk character =
    Tuple character { left: 0, right: 960, depth: 320 } ∷ Tuple String Ink

-- | D12 drawn with the fixed metric, the inks given, at the reference
-- | settings: whether its leg meets the slant's middle is as given, and
-- | the drawing passes the clearance oracle.
fixedContact ∷ Array (Tuple String Ink) → Boolean → Aff Unit
fixedContact inks atMiddle = either fail checked (styleFor >>= foundWith)
  where
  metrics = descendingMetrics inks
  styleFor = lmap show
    ( mkStyle metrics (settingsAt (fromInt 1600))
        ∷ Either (Variant (StyleErrors ())) Style
    )
  checked found = do
    (found.leg.to == middleOf found.slant) `shouldEqual` atMiddle
    clearanceFaults metrics (fromInt 225) found.drawing `shouldEqual` []

-- | D12's one drawing in the style, its leg and the slant the leg meets.
foundWith ∷ Style → Either String Found
foundWith style = do
  drawings ← drawnAll style unhappyIsTheMan
  drawing ← note "not one drawing" (Array.head drawings)
  connector ← note "no connector" (Array.head (connectorsOf drawing))
  leg ← note "no leg" (legOf drawing connector)
  slant ← note "no slant" (slantOf drawing leg)
  pure { drawing, leg, slant }

-- | That the leg's stroke meets the whole box of "whose" but not its body
-- | above the baseline: it runs through the band.
enteringBand ∷ TextMetrics → Found → Aff Unit
enteringBand metrics found = either fail check (whoseIn found.drawing)
  where
  legShape = (placedStroke found.leg).polygon
  check label = do
    meets legShape (placedText metrics label).polygon `shouldEqual` true
    meets legShape (bodyOf metrics label) `shouldEqual` false

-- | That the drawing passes the oracle as it is, and fails it once the
-- | data gives "whose" ink across its whole advance, as deep as the
-- | font's descent: the leg then comes near it.
inkedOrNot ∷ TextMetrics → Found → Aff Unit
inkedOrNot metrics found = do
  clearanceFaults metrics gap found.drawing `shouldEqual` []
  Array.filter (contains (Pattern "descender"))
    (clearanceFaults inked gap found.drawing)
    `shouldEqual`
      [ (placedStroke found.leg).name
          <> " comes within 100 of the descender of \"o\" in label \"whose\""
      ]
  where
  gap = (garamondSettings unit).textGap
  inked = metrics { descenders = inkedWhose metrics }

-- | The metric's descenders, with one box under the whole of "whose".
inkedWhose ∷ TextMetrics → String → Either Unmeasurable (Array DescenderBox)
inkedWhose metrics text
  | text == "whose" = inkUnder metrics text
  | otherwise = metrics.descenders text

-- | One box under the word's whole advance, as deep as the font's
-- | descent, or the character the metric cannot measure.
inkUnder ∷ TextMetrics → String → Either Unmeasurable (Array DescenderBox)
inkUnder metrics text = map (boxUnder metrics) (metrics.advance text)

-- | One box under a word's whole advance, as deep as the font's descent.
boxUnder ∷ TextMetrics → Length → Array DescenderBox
boxUnder metrics advance =
  [ { left: fromInt 0
    , right: lengthUnits advance
    , depth: lengthUnits metrics.descent
    , character: "o"
    }
  ]

whoseIn ∷ Drawing → Either String Label
whoseIn drawing = note "no \"whose\" label"
  ( Array.find (_.text >>> eq "whose")
      (Array.mapMaybe labelOf drawing.primitives)
  )

meets ∷ Maybe Polygon → Maybe Polygon → Boolean
meets a b = fromMaybe false (interiorsMeet <$> a <*> b)
