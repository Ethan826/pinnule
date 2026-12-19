-- | Words in EB Garamond at 1600 units per em (G2b rulings 4 and 9).
-- | The ascent is 1612, the descent 477 and the tall letter 1127. The
-- | primary center gap is 225, and the light center gap is 188.
module Test.Features.LayoutOnTheLine (layoutOnTheLineSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Foldable (minimum)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Traversable (traverse)
import Domain.Geometry (Point(..), fromInt, toBigInt)
import Domain.Primitive (Drawing, Label, rightward)
import Domain.TextMetrics (TextMetrics, lengthUnits)
import Features.Layout.Style (fontFamilyFor, settingsAt)
import JS.BigInt (BigInt)
import JS.BigInt as BigInt
import Test.Analyses (clearThinking, coldRain, loveConquers)
import Test.Deferred (deferred)
import Test.DrawingChecks (clearanceFaults)
import Test.GaramondLayout
  ( drawnAll
  , drawnWith
  , garamondSettings
  , withGaramond
  )
import Test.LayoutDiagrams
  ( clause
  , isLevel
  , isSlanted
  , isSlantedLabel
  , isUpright
  , labelsOf
  , segmentsOf
  , slotOf
  )
import Test.Metrics (advanceIn)
import Test.Overlap
  ( Polygon
  , interiorsMeet
  , partsPerUnit
  , strokeRectangle
  , textQuadrilateral
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutOnTheLineSpec ∷ Spec Unit
layoutOnTheLineSpec = describe "Features.Layout, words on the line" do
  it "stands each word on the primary line 225 above its center" $ deferred \_ →
    withGaramond (garamondSettings unit) \_ style →
      map (map levelRises) (traverse (drawnAll style) references)
        `shouldEqual` Right
          (whole [ [ 225, 225 ], [ 225, 225, 225 ], [ 225, 225 ] ])
  -- The light stroke has half-width 38 after rounding, so the center
  -- gap is 38 + 150. The normal dot product is 65 × 188 = 12220.
  it "sets every slanted word 188 units from its slant's center"
    $ deferred \_ → do
        withGaramond (garamondSettings unit) \_ style →
          map (map offSlants) (traverse (drawnAll style) references)
            `shouldEqual` Right
              (whole [ [], [ 12220, 12220 ], [ 12220, 12220, 12220 ] ])
  it "keeps an exact 115-unit center gap even off the slant lattice"
    $ deferred \_ → do
        -- A primary center gap of 138 at 1000 has 138 - 47 = 91 beyond
        -- the edge. On a light stroke the center gap is 91 + 24 = 115,
        -- so the normal dot product is 65 × 115 = 7475.
        withGaramond (gapRoundingSettings unit) \_ style →
          map offSlants (drawnAll style clearThinking)
            `shouldEqual` Right (map BigInt.fromInt [ 7475, 7475 ])
  it "lets a word in each sentence cross its line with its descenders"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style → do
          crossed metrics "conquers" (drawnAll style loveConquers)
            `shouldEqual` Right [ true ]
          crossed metrics "thinking" (drawnAll style clearThinking)
            `shouldEqual` Right [ true ]
          crossed metrics "is falling" (drawnAll style coldRain)
            `shouldEqual` Right [ true ]
  -- The rounded edge is 75. Along the slant the start target is
  -- 1127 + 75 × 65 / 56. With an exact normal gap of 188, the nearest
  -- whole point is (791, 972), whose along projection is 1239.
  -- The ascent box starts at y = 972 - 33 × 1612 / 65 = 153.6,
  -- 153.6 × 275210 = 42272256 corner parts, above the tall-letter
  -- box's top and below the bottom stroke edge.
  it "hangs each full ascent box clear of the stroke below its carrier"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          map (map (Array.concatMap (slantedTops metrics)))
            (traverse (drawnAll style) references)
            `shouldEqual` Right
              ( whole
                  [ []
                  , [ 42272256, 42272256 ]
                  , [ 42272256, 42272256, 42272256 ]
                  ]
              )
  it "keeps that start when the leg and joiner hang gap changes"
    $ deferred \_ → do
        withGaramond (leastHang unit) \metrics style → do
          map (clearanceFaults metrics (leastHang unit).textGap)
            (drawnWith style clearThinkingAlone)
            `shouldEqual` Right []
          map (slantedTops metrics) (drawnWith style clearThinkingAlone)
            `shouldEqual` Right [ BigInt.fromInt 42272256 ]
  -- "Love" advances ceil(1907 × 1.6) = 3052. The half tall-letter
  -- padding is ceil(1127/2) = 564, exceeding the divider half-width
  -- plus the em/16 margin (175). The least stretch is 4180 wide.
  -- "conquers" starts another 564 after the divider.
  it "centers Love and conquers with half a tall letter on either side"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \_ style →
          map (map dividerAndWords) (drawnAll style loveConquers)
            `shouldEqual` Right (whole [ [ 4180, 564, 4744 ] ])
  -- The slants attach every ceil(65 × 2089 / 56) = 2425.
  -- Their span is 4850; "rain" advances ceil(1506 × 1.6) = 2410.
  -- The last attachment stands 3630 after the word's start.
  -- Its upper-left ascent corner is (2179.8, 153.6)
  -- from that attachment. The last band of the divider ends at y = 1200,
  -- where the long upper edge reaches 2179.8 + (1200 - 153.6) × 33 / 56
  -- = 2796.43, rounded up to 2797. The slant and earlier words lie left.
  -- The right side needs 3630 + 2797 + 175 = 6602 from the word's
  -- start. The least width is 2 × 6602 - 2410 - 1 = 10793, and the
  -- word starts at 4191. "is falling" starts at 10793 + 564 = 11357.
  it "fits the cold rain's subject divider to its lowered slanted words"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \_ style →
          map (map dividerAndWords) (drawnAll style coldRain)
            `shouldEqual` Right (whole [ [ 10793, 4191, 11357 ] ])
  where
  references = [ loveConquers, clearThinking, coldRain ]
  leastHang _ = (garamondSettings unit) { hangGap = fromInt 76 }
  gapRoundingSettings _ = (settingsAt (fromInt 1000))
    { fontFamily = fontFamilyFor "EB Garamond", textGap = fromInt 138 }
  clearThinkingAlone = clause (slotOf "thinking" [ "Clear" ])
    (slotOf "makes" [])
    []

whole ∷ ∀ f g. Functor f ⇒ Functor g ⇒ f (g Int) → f (g BigInt)
whole = map (map BigInt.fromInt)

-- | Each level word's height above the level line.
levelRises ∷ Array Drawing → Array BigInt
levelRises drawings = Array.concatMap risesIn drawings
  where
  risesIn drawing = map (riseAbove drawing) (levelLabels drawing)
  riseAbove drawing label = lineY drawing - yOf label.start

-- | Sixty-five times each slanted word's distance from the nearest slant on its
-- | descender side.
offSlants ∷ Array Drawing → Array BigInt
offSlants drawings = Array.concatMap offsetsIn drawings
  where
  offsetsIn drawing = Array.mapMaybe (nearestSlant drawing)
    (Array.filter isSlantedLabel (labelsOf drawing))
  nearestSlant drawing label = minimum
    (Array.filter (_ > zero) (map (normalProduct label) (slants drawing)))
  slants drawing = Array.filter isSlanted (segmentsOf drawing)
  normalProduct label slant =
    BigInt.fromInt 56 * (xOf label.start - xOf slant.from)
      - BigInt.fromInt 33 * (yOf label.start - yOf slant.from)

-- | Whether the named word's text box meets the level line's stroke, in
-- | each drawing.
crossed
  ∷ TextMetrics
  → String
  → Either String (Array Drawing)
  → Either String (Array Boolean)
crossed metrics word drawings = map (crossesItsLine metrics word) <$> drawings

crossesItsLine ∷ TextMetrics → String → Drawing → Boolean
crossesItsLine metrics word drawing = Array.any meetsLine
  (Array.filter named (labelsOf drawing))
  where
  named label = label.text == word
  line = Array.head (Array.filter isLevel (segmentsOf drawing))
    >>= strokeRectangle
  meetsLine label = fromMaybe false
    (interiorsMeet <$> quadrilateral metrics label <*> line)

-- | The highest point of each slanted word's exact box below the level
-- | line's center, in oracle parts.
slantedTops ∷ TextMetrics → Drawing → Array BigInt
slantedTops metrics drawing = Array.mapMaybe depthOf
  (Array.filter isSlantedLabel (labelsOf drawing))
  where
  depthOf label = map belowLine (topOf metrics label)
  belowLine top = top - partsPerUnit * lineY drawing

-- | The divider's x, then each level word's start.
dividerAndWords ∷ Drawing → Array BigInt
dividerAndWords drawing = map (xOf <<< _.from) dividers
  <> map (xOf <<< _.start) (levelLabels drawing)
  where
  dividers = Array.filter isUpright (segmentsOf drawing)

levelLabels ∷ Drawing → Array Label
levelLabels drawing = Array.filter isLevelLabel (labelsOf drawing)
  where
  isLevelLabel label = label.direction == rightward

-- | The highest point of a label's exact text box, in oracle parts.
topOf ∷ TextMetrics → Label → Maybe BigInt
topOf metrics label = quadrilateral metrics label >>= lowestY
  where
  lowestY polygon = minimum (map _.y polygon)

quadrilateral ∷ TextMetrics → Label → Maybe Polygon
quadrilateral metrics label = advanceIn metrics label.text >>= placedWith
  where
  placedWith advance = textQuadrilateral
    { start: label.start
    , direction: label.direction
    , advance
    , above: toBigInt (lengthUnits metrics.ascent)
    , below: toBigInt (lengthUnits metrics.descent)
    }

-- | The y of the drawing's level line, the clause's baseline.
lineY ∷ Drawing → BigInt
lineY drawing = case Array.head (Array.filter isLevel (segmentsOf drawing)) of
  Just line → yOf line.from
  Nothing → zero

xOf ∷ Point → BigInt
xOf (Point point) = toBigInt point.x

yOf ∷ Point → BigInt
yOf (Point point) = toBigInt point.y
