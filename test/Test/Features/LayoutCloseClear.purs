-- | G4c's claim that at every distance from 0.95 to 1.2 tall letters the
-- | lowered word clears the subject divider by an em / 16 (procedure step
-- | 3), checked at every whole distance of the window rather than a
-- | sample of them, for a heavy and a light line, in the fixed metric
-- | and EB Garamond, by the polygon oracle written apart from layout
-- | (`Test.Overlap`, `Test.OverlapMargin`): the word's box as its label
-- | is drawn, and the divider's stroke as its segment is drawn.
module Test.Features.LayoutCloseClear (layoutCloseClearSpec) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant)
import Domain.Diagram (Divider(..), Role(..))
import Domain.Fragment (shift)
import Domain.Geometry (Point(..), Units, fromInt, toBigInt)
import Domain.Primitive (Primitive(..))
import Features.Layout.DividerStart (closeDistances)
import Features.Layout.Dividers (dividerFragment)
import Features.Layout.Slant (slantAt)
import Features.Layout.SlantSpacing (Support(..))
import Features.Layout.Style
  ( Style
  , StyleErrors
  , fontOf
  , mkStyle
  , settingsAt
  , settingsOf
  , sixteenthOfEm
  , sizeOf
  )
import Test.Deferred (deferred)
import Test.GaramondLayout (garamondSettings, withGaramond)
import Test.Metrics (referenceMetrics)
import Test.Overlap (strokeRectangle, textQuadrilateral)
import Test.OverlapMargin (apartBy)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCloseClearSpec ∷ Spec Unit
layoutCloseClearSpec =
  describe "Features.Layout, the lowered word beside the divider" do
    it "keeps an em / 16 at every distance, in the fixed metric"
      $ deferred \_ →
          map tooNear (fixedStyle unit) `shouldEqual` pure []
    it "keeps an em / 16 at every distance, in EB Garamond" $ deferred \_ →
      withGaramond (garamondSettings unit) \_ style →
        tooNear style `shouldEqual` []

-- | Each word, line weight and whole distance of the window at which the
-- | word's box comes nearer the divider's stroke than an em / 16, or
-- | cannot be read.
tooNear ∷ Style → Array String
tooNear style = do
  role ← [ Primary, Secondary ]
  word ← words
  distance ← distancesOf style
  if apart style role word distance == Just true then []
  else [ caseName role word distance ]

-- | How a failing case is named.
caseName ∷ Role → String → Units → String
caseName role word distance = show role <> " " <> word <> " " <> show distance

-- | Words of one letter, of an x-height's letters, of a tall first
-- | letter, and long.
words ∷ Array String
words = [ "o", "m", "the", "Suspension", "dangerous" ]

-- | Every whole distance from the window's least to its most.
distancesOf ∷ Style → Array Units
distancesOf style = Array.filter (_ <= window.most)
  (map ((window.least <> _) <<< fromInt) (Array.range 0 600))
  where
  window = closeDistances style

-- | Whether the last word of a slant hanging from a line of the role
-- | given, lowered beside its subject divider standing the distance
-- | away, keeps an em / 16 from the divider's stroke.
apart ∷ Style → Role → String → Units → Maybe Boolean
apart style role word distance = do
  size ← either (const Nothing) Just (sizeOf style word)
  label ← Array.head (Array.mapMaybe labelOf (slant size).primitives)
  box ← textQuadrilateral
    { start: label.start
    , direction: label.direction
    , advance: toBigInt size.advance
    , above: toBigInt (fontOf style).ascent
    , below: toBigInt (fontOf style).descent
    }
  segment ← Array.head (Array.mapMaybe segmentOf divider.primitives)
  stroke ← strokeRectangle segment
  pure (apartBy (toBigInt (sixteenthOfEm (settingsOf style))) box stroke)
  where
  anchor =
    { attachment: Point { x: mempty, y: mempty }
    , role: Secondary
    , support: BesideDivider role
    }
  slant size = slantAt style anchor mempty word size
  divider = shift distance
    ( dividerFragment style
        { divider: SubjectPredicate role, height: mempty, lineRole: role }
    )
  labelOf primitive = case primitive of
    LabelPrimitive label → Just label
    _ → Nothing
  segmentOf primitive = case primitive of
    SegmentPrimitive segment → Just segment
    _ → Nothing

fixedStyle ∷ Unit → Either String Style
fixedStyle _ = lmap show
  ( mkStyle referenceMetrics (settingsAt (fromInt 1600))
      ∷ Either (Variant (StyleErrors ())) Style
  )
