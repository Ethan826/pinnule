-- | Words on the line (T04b rulings 1 to 3 and 5), in EB Garamond at 1600
-- | units: ascent 1612, descent 477, textGap 75 + 100 = 175 and hangGap
-- | 75 + 600 = 675. A level word's baseline stands 175 above its line's
-- | center, so its descenders cross the line; a slanted word's baseline
-- | lies 175 off its slant, and its text box at least 675 below the line
-- | it hangs from. Distances are in units; text boxes in tenths.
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
  , strokeRectangle
  , textQuadrilateral
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutOnTheLineSpec ∷ Spec Unit
layoutOnTheLineSpec = describe "Features.Layout, words on the line" do
  it "stands every level word 175 above its line's center" $ deferred \_ →
    withGaramond (garamondSettings unit) \_ style →
      map (map levelRises) (traverse (drawnAll style) references)
        `shouldEqual` Right
          (whole [ [ 175, 175 ], [ 175, 175, 175 ], [ 175, 175 ] ])
  -- 175 = 5 × 35, so the text gap needs no rounding off the slant. A
  -- start's distance from a slant is (start - attachment) · (4, -3)
  -- / 5; five times it is 875.
  it "sets every slanted word 175 off its slant, the gap a whole fifth"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \_ style →
          map (map offSlants) (traverse (drawnAll style) references)
            `shouldEqual` Right (whole [ [], [ 875, 875 ], [ 875, 875, 875 ] ])
  it "rounds the gap off a slant up to whole fifths: 138 to 140" $ deferred \_ →
    -- Set the gap to 138 explicitly. Off a slant it is rounded up
    -- to 5 × ceil(138 / 5) = 140, so the start is a
    -- whole point; five times its distance off the slant is 700.
    -- Rounding down would give 135, and 675.
    withGaramond (gapRoundingSettings unit) \_ style →
      map offSlants (drawnAll style clearThinking)
        `shouldEqual` Right (map BigInt.fromInt [ 700, 700 ])
  it "lets a word in each sentence cross its line with its descenders"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style → do
          crossed metrics "conquers" (drawnAll style loveConquers)
            `shouldEqual` Right [ true ]
          crossed metrics "thinking" (drawnAll style clearThinking)
            `shouldEqual` Right [ true ]
          crossed metrics "is falling" (drawnAll style coldRain)
            `shouldEqual` Right [ true ]
  it "hangs every slanted word's box at least 675 below its line"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \metrics style →
          map (map (Array.concatMap (slantedTops metrics)))
            (traverse (drawnAll style) references)
            `shouldEqual` Right
              (whole [ [], [ 6758, 6758 ], [ 6758, 6758, 6758 ] ])
  -- With hangGap 76 the slide binds: the corner must lie max(76,
  -- 477 - 175 + 100) = 402 below the line. The start is a (3, 4) + 35
  -- (4, -3); its highest corner lies (5 (4a - 105) - 3 × 1612) / 5 =
  -- 4a - 1072.2 below. a = ceil((5 × 402 + 3 × (175 + 1612)) / 20)
  -- = ceil(368.55) = 369 gives 403.8, 4038 tenths; 368 would give
  -- 399.8. The reference hangGap 675 gives a = ceil(436.8) = 437 and
  -- 675.8, 6758 tenths.
  it "slides a slant's word down past the descenders on its line"
    $ deferred \_ → do
        withGaramond (leastHang unit) \metrics style → do
          map (clearanceFaults metrics (leastHang unit).textGap)
            (drawnWith style clearThinkingAlone)
            `shouldEqual` Right []
          map (slantedTops metrics) (drawnWith style clearThinkingAlone)
            `shouldEqual` Right [ BigInt.fromInt 4038 ]
        withGaramond (garamondSettings unit) \metrics style →
          map (slantedTops metrics) (drawnWith style clearThinkingAlone)
            `shouldEqual` Right [ BigInt.fromInt 6758 ]
  -- "Love" advances ceil(1907 × 1.6) = 3052 from the padding of 400,
  -- so its box ends at x = 3452 in every band it occupies, from
  -- y = -175 - 1612 = -1787 to -175 + 477 = 302; it shares with the
  -- divider (-1400 to 1400) the bands from -1400 to 302. The divider's
  -- left edge stands 800 further: x - 75 = 4252, so x = 4327.
  -- "conquers" starts 800 past its right edge, 4327 + 75 + 800 = 5202.
  -- Lowering the words keeps these x-extents, so this divider stands
  -- where T04 put it; the slanted words' dividers do move.
  it "stands the subject divider the slot gap from Love and conquers"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \_ style →
          map (map dividerAndWords) (drawnAll style loveConquers)
            `shouldEqual` Right (whole [ [ 4327, 400, 5202 ] ])
  -- "November" advances ceil(4132 × 1.6) = 6612. The slants attach at
  -- 400, then every max(800, ceil(5 × (1612 + 477) / 4) = 2612,
  -- ceil((10 × 1787 + 5 × 75) / 8) = 2281) = 2612: "November" at
  -- 5624. Its word starts 437 (3, 4) + 35 (4, -3) = (1451, 1643) past
  -- the attachment (the slide's working above), so the top corner,
  -- 1612 up from the start across the slant, is (1451, 1643) + 1612
  -- (4, -3) / 5 = (2740.6, 675.8), and the top edge runs from it
  -- along (3, 4). The divider, from y = -1400 to 1400, occupies the
  -- 400-unit bands -4 to 3, the last up to y = 1600, where that edge
  -- reaches 2740.6 + (1600 - 675.8) × 3 / 4 = 3433.75, rounded up to
  -- 3434: x = 5624 + 3434 = 9058. The slant's own right edge, 37.5
  -- across from its center, there reaches 30 + (1600 + 22.5) × 3 / 4
  -- = 1246.9 past 5624, less; the earlier words lie 2612 further
  -- left. So the divider stands at 9058 + 800 + 75 = 9933. "is
  -- falling", padded by 400, starts 800 past the divider's right
  -- edge: 9933 + 75 + 800 = 10808.
  it "fits the cold rain's subject divider to its lowered slanted words"
    $ deferred \_ →
        withGaramond (garamondSettings unit) \_ style →
          map (map dividerAndWords) (drawnAll style coldRain)
            `shouldEqual` Right (whole [ [ 9933, 400, 10808 ] ])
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

-- | Five times each slanted word's distance from the nearest slant on its
-- | descender side.
offSlants ∷ Array Drawing → Array BigInt
offSlants drawings = Array.concatMap offsetsIn drawings
  where
  offsetsIn drawing = Array.mapMaybe (nearestSlant drawing)
    (Array.filter isSlantedLabel (labelsOf drawing))
  nearestSlant drawing label = minimum
    (Array.filter (_ > zero) (map (fiveTimesOff label) (slants drawing)))
  slants drawing = Array.filter isSlanted (segmentsOf drawing)
  fiveTimesOff label slant =
    BigInt.fromInt 4 * (xOf label.start - xOf slant.from)
      - BigInt.fromInt 3 * (yOf label.start - yOf slant.from)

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
-- | line's center, in tenths.
slantedTops ∷ TextMetrics → Drawing → Array BigInt
slantedTops metrics drawing = Array.mapMaybe depthOf
  (Array.filter isSlantedLabel (labelsOf drawing))
  where
  depthOf label = map belowLine (topOf metrics label)
  belowLine top = top - BigInt.fromInt 10 * lineY drawing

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

-- | The highest point of a label's exact text box, in tenths.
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
