-- | The reference sentences drawn by hand from T03 rulings 1 to 7, as
-- | amended by R1 (text gap 400) and R3 (Kennedy's extents in bands of
-- | 400), under the fixed metric (1600 units: 960 per code point, ascent
-- | 1280, descent 320). Shared arithmetic:
-- |
-- | - Bands: band j holds 400 j < y ≤ 400 (j + 1), so y = 0 is in band -1.
-- | - A slot's words start at (400, -400) from its left end: padding 400,
-- |   text gap 400. Their box runs from y = -1680 to -80: bands -5 to -1.
-- |   The stretch is 400 + max(advance, (n - 1) × spacing) + 400 for n
-- |   slants.
-- | - A divider at x occupies x - 75 to x + 75 (Primary, 150). The
-- |   subject divider runs from y = -1400 to 1400 (bands -4 to 3), the
-- |   object divider from 0 to -1400 (bands -4 to -1). Each is fitted
-- |   800 after what is before it in every band both occupy, and no
-- |   earlier than the previous slot's last word end or attachment; the
-- |   next slot is fitted 800 after both, its first word or attachment
-- |   no earlier than the divider. Padding never sets a floor.
-- | - Bounds: T01's segment bounds grow a segment's box by half its width
-- |   rounded up, 75 (heavy) or 38 (light), on every side.
-- | - A slant's label starts s along it and 400 off it, toward its upper
-- |   right. Its top corner must clear the baseline by the hang gap, 400
-- |   (T04b ruling 2; the slide, 320 - 400 + 100 = 20, does not bind):
-- |   4s / 5 - 3 (400 + 1280) / 5 ≥ 400, so 4s ≥ 7040, s = 1760. Start
-- |   offset: (1760 (3, 4) + 400 (4, -3)) / 5 = (1056 + 320, 1408 - 240)
-- |   = (1376, 1168).
-- | - Required span: 1760 + advance + 400; the slant is (3k, 4k) for
-- |   k = ceil(span / 5).
-- | - A slant attached at a, light (half width 37.5), has corners
-- |   (a - 30, 22.5), (a + 30, -22.5) at its top. In band -1 it occupies
-- |   a to a + 46.875 (the cap above y = 0), so a to a + 47; in band 0 its
-- |   least x is the corner a - 30. Its label's corners lie at
-- |   a + (2400, 400) (top), a + (1120, 1360), and those plus
-- |   0.6 × advance, 0.8 × advance; in a band of bottom y1 its right end
-- |   is a + 2400 + 0.75 (y1 - 400) while the top edge reaches y1.
-- | - Spacing of attachments: max(800, ceil(5 × 1600 / 4) = 2000,
-- |   ceil((10 × (400 + 1280) + 5 × 75) / 8) = ceil(2146.875) = 2147)
-- |   = 2147.
module Test.Features.Layout (layoutSpec) where

import Prelude

import Data.Array as Array
import Domain.Geometry (Point(..), Units)
import Domain.Primitive (Drawing, Primitive(..), Segment, rightward)
import Test.Analyses (clearThinking, coldRain, loveConquers)
import Test.Deferred (deferred)
import Test.LayoutFixtures
  ( Strokes
  , box
  , drawn
  , fixtureSettings
  , level
  , line
  , slanted
  , withStrokes
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutSpec ∷ Spec Unit
layoutSpec = describe "Features.Layout, the reference sentences" do
  it "draws \"Love conquers.\" exactly as worked by hand" $ deferred \_ →
    drawn fixtureSettings loveConquers
      `shouldEqual` (pure <$> withStrokes loveConquersDrawing)
  it "draws \"Clear thinking makes clear writing.\" exactly" $ deferred \_ →
    drawn fixtureSettings clearThinking
      `shouldEqual` (pure <$> withStrokes clearThinkingDrawing)
  it "hangs \"The\", \"cold\" and \"November\" in order under \"rain\""
    $ deferred \_ →
        (map slantsOf <$> drawn fixtureSettings coldRain)
          `shouldEqual` (pure <$> withStrokes coldRainSlants)
  it "writes \"is falling\" as one label after the divider" $ deferred \_ →
    (map predicateOf <$> drawn fixtureSettings coldRain)
      `shouldEqual` (pure <$> withStrokes coldRainPredicate)

-- | "Love" (4 code points, 3840) and "conquers" (8, 7680).
-- | Slot 1 at 0: words at (400, -400), box x 400 to 4240 in bands -5 to
-- | -1; stretch 400 + 3840 + 400 = 4640.
-- | Divider: bands -4 to -1 need x - 75 ≥ 4240 + 800, so x = 5115 (above
-- | the floor 4240, the end of "Love"); it occupies 5040 to 5190.
-- | Slot 2 (words at 400 in its own coordinates): band -5 needs
-- | 4240 + 800 - 400 = 4640, bands -4 to -1 need 5190 + 800 - 400 = 5590,
-- | so it starts at 5590; words at (5990, -400); stretch 8480, ending at
-- | 14070.
-- | Bounds: x from -75 (baseline) to 14070 + 75 = 14145; y from -1680
-- | (words) to 1400 + 75 = 1475 (divider).
loveConquersDrawing ∷ Strokes → Drawing
loveConquersDrawing { heavy } =
  { bounds: box (-75) (-1680) 14145 1475
  , primitives:
      [ line heavy 0 0 14070 0
      , level "Love" 400 (-400)
      , line heavy 5115 (-1400) 5115 1400
      , level "conquers" 5990 (-400)
      ]
  }

-- | "thinking" 7680, "Clear" and "clear" 4800, "makes" 4800, "writing"
-- | 6720.
-- | Slot 1 at 0: words at (400, -400), box x 400 to 8080; one slant at
-- | 400; stretch 400 + 7680 + 400 = 8480. Slant span 1760 + 4800 + 400 =
-- | 6960, k = 1392: (4176, 5568), so it ends at (4576, 5568). Label at
-- | (400 + 1376, 1168) = (1776, 1168). In bands 0 to 3 the slant's right
-- | end is its label's, at most 400 + 2400 + 0.75 × 1200 = 3700.
-- | Subject divider: bands -4 to -1 need 8080 + 875 = 8955; bands 0 to 3
-- | at most 3700 + 875; so x = 8955, occupying 8880 to 9030.
-- | Slot 2: band -5 needs 8080 + 400 = 8480, bands -4 to -1 need
-- | 9030 + 400 = 9430: at 9430, words at (9830, -400), box to 14630;
-- | stretch 5600, ending at 15030.
-- | Object divider: bands -4 to -1 need 14630 + 875 = 15505, above the
-- | floor 14630, the end of "makes"; it occupies 15430 to 15580.
-- | Slot 3: words and the slant's cap start at 400 in bands -5 to -1, so
-- | band -5 needs 14630 + 400 = 15030 and bands -4 to -1 need
-- | 15580 + 400 = 15980; in band 0 its slant starts at 370, after the
-- | subject divider's 9030 + 800 - 370 = 9460. At 15980: words at
-- | (16380, -400); slant from 16380 to (20556, 5568), label at
-- | (17756, 1168); stretch 400 + 6720 + 400 = 7520, ending at 23500.
-- | Bounds: x from -75 to 23500 + 75 = 23575; y from -1680 (words) to
-- | 5568 + 38 = 5606 (slants). The labels' boxes reach x = 16380 + 5282
-- | at most ((5 × 1376 + 14400 + 5120) / 5 = 5280, plus the allowance
-- | 2), short of 23575, and y = 5200 + 2 at most, short of 5606.
clearThinkingDrawing ∷ Strokes → Drawing
clearThinkingDrawing { heavy, light } =
  { bounds: box (-75) (-1680) 23575 5606
  , primitives:
      [ line heavy 0 0 23500 0
      , level "thinking" 400 (-400)
      , line light 400 0 4576 5568
      , slanted "Clear" 1776 1168
      , line heavy 8955 (-1400) 8955 1400
      , level "makes" 9830 (-400)
      , line heavy 15505 0 15505 (-1400)
      , level "writing" 16380 (-400)
      , line light 16380 0 20556 5568
      , slanted "clear" 17756 1168
      ]
  }

-- | Attachments at 400, 400 + 2147 = 2547 and 2547 + 2147 = 4694.
-- | "The" (2880): span 1760 + 2880 + 400 = 5040, k = 1008: (3024, 4032).
-- | "cold" (3840): span 6000, k = 1200: (3600, 4800).
-- | "November" (7680): span 9840, k = 1968: (5904, 7872).
-- | Labels at each attachment plus (1376, 1168).
coldRainSlants ∷ Strokes → Array Primitive
coldRainSlants { light } =
  [ line light 400 0 3424 4032
  , slanted "The" 1776 1168
  , line light 2547 0 6147 4800
  , slanted "cold" 3923 1168
  , line light 4694 0 10598 7872
  , slanted "November" 6070 1168
  ]

-- | "rain" (3840) has its box from 400 to 4240; its stretch is
-- | max(4640, 4694 + 400) = 5094. The divider's bands: -4 to -2 need
-- | 4240 + 875 = 5115; band -1 holds the "November" slant's cap to
-- | 4694 + 47 = 4741, needing 5616; band 3 (1200 < y ≤ 1600) holds the
-- | "November" label's top edge to 4694 + 2400 + 0.75 × 1200 = 7994,
-- | needing 7994 + 875 = 8869, the most (bands 0 to 2 need 300 less
-- | each). So the divider stands at 8869, occupying 8794 to 8944.
-- | "is falling" (10 code points, 9600) at 400 in its own coordinates:
-- | band -5 needs 4240 + 400 = 4640, bands -4 to -1 need 8944 + 400 =
-- | 9344. Its slot starts at 9344; words at (9744, -400). "November"'s
-- | label runs on under its line, where it draws nothing.
coldRainPredicate ∷ Strokes → Array Primitive
coldRainPredicate { heavy } =
  [ line heavy 8869 (-1400) 8869 1400, level "is falling" 9744 (-400) ]

-- | The slanted segments and labels, in order.
slantsOf ∷ Drawing → Array Primitive
slantsOf drawing = Array.filter isSlantPart drawing.primitives
  where
  isSlantPart primitive = case primitive of
    SegmentPrimitive segment → isSlanted segment
    CornerPrimitive _ → false
    LabelPrimitive label → label.direction /= rightward
    CurvePrimitive _ → false
  isSlanted segment = not (isLevel segment || isUpright segment)

-- | The upright segments and the horizontal labels after the first.
predicateOf ∷ Drawing → Array Primitive
predicateOf drawing =
  Array.drop 1 (Array.filter isUprightPart drawing.primitives)
  where
  isUprightPart primitive = case primitive of
    SegmentPrimitive segment → isUpright segment
    CornerPrimitive _ → false
    LabelPrimitive label → label.direction == rightward
    CurvePrimitive _ → false

isLevel ∷ Segment → Boolean
isLevel segment = pointY segment.from == pointY segment.to

isUpright ∷ Segment → Boolean
isUpright segment = pointX segment.from == pointX segment.to

pointX ∷ Point → Units
pointX (Point point) = point.x

pointY ∷ Point → Units
pointY (Point point) = point.y
