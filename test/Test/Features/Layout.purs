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
-- | - The light center gap is 400 - 75 + 38 = 363. The modifier's
-- |   target is 1120 + 75 × 65 / 56 from the center. At the exact
-- |   normal gap, the nearest point is (924, 853), projecting to 1204.
-- |   Its ascent box clears the stroke and its tall-letter box clears
-- |   the descenders. The slant takes ceil((1204 + advance + 400) / 65)
-- |   steps of (33, 56).
-- | - For attachment spacing the larger geometric bound is the stroke:
-- |   ceil((130 × (363 + 1280) + 65 × 75) / 112) = 1951.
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
-- | 400; stretch 400 + 7680 + 400 = 8480. Slant span 1204 + 4800 + 400 =
-- | 6404, k = 99: (3267, 5544), so it ends at (3667, 5544). The
-- | label starts at (1324, 853), and reaches only x = 3250 at y = 1600.
-- | Subject divider: bands -4 to -1 need 8080 + 875 = 8955; bands 0 to 3
-- | at most 3250 + 875; so x = 8955, occupying 8880 to 9030.
-- | Slot 2: band -5 needs 8080 + 400 = 8480, bands -4 to -1 need
-- | 9030 + 400 = 9430: at 9430, words at (9830, -400), box to 14630;
-- | stretch 5600, ending at 15030.
-- | Object divider: bands -4 to -1 need 14630 + 875 = 15505, above the
-- | floor 14630, the end of "makes"; it occupies 15430 to 15580.
-- | Slot 3: words and the slant's cap start at 400 in bands -5 to -1, so
-- | band -5 needs 14630 + 400 = 15030 and bands -4 to -1 need
-- | 15580 + 400 = 15980; in band 0 its slant starts at 367, after the
-- | subject divider's 9030 + 800 - 367 = 9463. At 15980: words at
-- | (16380, -400); slant to (19647, 5544), label at (17304, 853).
-- | The stretch is 7520, ending at 23500.
-- | Bounds: x from -75 to 23500 + 75 = 23575; y from -1680 (words) to
-- | 5544 + 38 = 5582 (slants). The labels' boxes fit inside that box.
clearThinkingDrawing ∷ Strokes → Drawing
clearThinkingDrawing { heavy, light } =
  { bounds: box (-75) (-1680) 23575 5582
  , primitives:
      [ line heavy 0 0 23500 0
      , level "thinking" 400 (-400)
      , line light 400 0 3667 5544
      , slanted "Clear" 1324 853
      , line heavy 8955 (-1400) 8955 1400
      , level "makes" 9830 (-400)
      , line heavy 15505 0 15505 (-1400)
      , level "writing" 16380 (-400)
      , line light 16380 0 19647 5544
      , slanted "clear" 17304 853
      ]
  }

-- | Attachments are 400, 2351 and 4302. The advances 2880, 3840 and
-- | 7680 give spans of 4484, 5444 and 9284, so the slants take 69, 84
-- | and 143 steps. Add (924, 853) to each attachment for the label.
coldRainSlants ∷ Strokes → Array Primitive
coldRainSlants { light } =
  [ line light 400 0 2677 3864
  , slanted "The" 1324 853
  , line light 2351 0 5123 4704
  , slanted "cold" 3275 853
  , line light 4302 0 9021 8008
  , slanted "November" 5226 853
  ]

-- | The divider fits after "rain" and the rightmost slanted label. In
-- | band 3, that label's top edge reaches x = 4302 + 159595/56, rounded
-- | up to 7152. The divider stands at 7152 + 800 + 75 = 8027.
-- | The predicate's first word starts another 800 + 75 right, at 8902.
coldRainPredicate ∷ Strokes → Array Primitive
coldRainPredicate { heavy } =
  [ line heavy 8027 (-1400) 8027 1400, level "is falling" 8902 (-400) ]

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
