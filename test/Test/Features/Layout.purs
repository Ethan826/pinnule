-- | The reference sentences drawn by hand from T03 rulings 1 to 7, as
-- | amended by R1 (text gap 400) and R3 (Kennedy's extents in bands of
-- | 400), under the fixed metric (1600 units: 960 per code point, ascent
-- | 1280, descent 320). Shared arithmetic:
-- |
-- | - Bands: band j holds 400 j < y ≤ 400 (j + 1), so y = 0 is in band -1.
-- | - A stretch's words are centered with half the tall letter, 560,
-- |   beside them. Their box runs from y = -1680 to -80: bands -5 to -1.
-- | - A divider at x occupies x - 75 to x + 75 (Primary, 150). The
-- |   subject divider runs from y = -1400 to 1400 (bands -4 to 3), the
-- |   object divider from 0 to -1400 (bands -4 to -1). Each keeps 100
-- |   units (1/16 em) of clearance in every shared band (G2d).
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
-- | The own widths are 3840 + 1120 = 4960 and 7680 + 1120 = 8800.
-- | Their half-letter padding exceeds the divider's half-width plus
-- | the margin (175), so both own widths simultaneously clear and are
-- | the least. Words start at 560 and 4960 + 560 = 5520.
-- | Bounds: x from -75 (baseline) to 13760 + 75 = 13835; y from -1680
-- | (words) to 1400 + 75 = 1475 (divider).
loveConquersDrawing ∷ Strokes → Drawing
loveConquersDrawing { heavy } =
  { bounds: box (-75) (-1680) 13835 1475
  , primitives:
      [ line heavy 0 0 13760 0
      , level "Love" 560 (-400)
      , line heavy 4960 (-1400) 4960 1400
      , level "conquers" 5520 (-400)
      ]
  }

-- | "thinking" 7680, "Clear" and "clear" 4800, "makes" 4800, "writing"
-- | 6720.
-- | The own widths are 8800, 5920 and 7840: dividers at 8800 and
-- | 14720, line end 22560. The words start at 560, 9360 and 15280.
-- | The single attachments stand at the centers, 4400 and 18640.
-- | Each slant takes 99 steps (3267, 5544); its rightmost reach in
-- | the divider's last lower band is 2850 beyond its attachment.
-- | All shared bands clear at the own widths, including the two
-- | slants whose attachments are 14240 apart.
-- | The last slanted label reaches 19564 + (4800 × 33 + 1280 × 56)
-- | / 65, rounded up and given the 2-unit angle allowance: 23106.
-- | Bounds: x from -75 to 23106; y from -1680 (words) to
-- | 5544 + 38 = 5582 (slants). The labels' boxes fit inside that box.
clearThinkingDrawing ∷ Strokes → Drawing
clearThinkingDrawing { heavy, light } =
  { bounds: box (-75) (-1680) 23106 5582
  , primitives:
      [ line heavy 0 0 22560 0
      , level "thinking" 560 (-400)
      , line light 4400 0 7667 5544
      , slanted "Clear" 5324 853
      , line heavy 8800 (-1400) 8800 1400
      , level "makes" 9360 (-400)
      , line heavy 14720 0 14720 (-1400)
      , level "writing" 15280 (-400)
      , line light 18640 0 21907 5544
      , slanted "clear" 19564 853
      ]
  }

-- | Attachments are 1063, 3014 and 4965 (derived below).
-- | The advances 2880 and 3840 give spans 4484 and 5444, so the first
-- | two slants take 69 and 84 steps. Add (924, 853) to each attachment
-- | for the label. "November" is the subject's last modifier and stands
-- | close beside the divider (G4c): the divider ends 75 + 1325 = 1400
-- | below the line, so its word starts no nearer than (56 (12 × 33 ×
-- | 1120 + 10 × 56 × 1400) - 10 × 75 × 65² + 2 × 1120 × 65 × 56) /
-- | 36400, rounded up to 2026, from the line's edge, 2113.1 from the
-- | slant's top. The first point past it is 14 steps on, (1386, 1637),
-- | projecting to 2114, and the slant takes ceil((2114 + 7680 + 400) /
-- | 65) = 157 steps.
coldRainSlants ∷ Strokes → Array Primitive
coldRainSlants { light } =
  [ line light 1063 0 3340 3864
  , slanted "The" 1987 853
  , line light 3014 0 5786 4704
  , slanted "cold" 3938 853
  , line light 4965 0 10146 8792
  , slanted "November" 6351 1637
  ]

-- | Rain advances 3840. The three attachments span 3902, so the first
-- | is 31 before the word and the last 3871 after its start. The
-- | divider stands ceil(0.95 × 1120) = 1064 past the last (G4c), so the
-- | right side needs 3871 + 1064 = 4935 units from the words' start. The
-- | least width is 2 × 4935 - 3840 - 1 = 6029, giving word start
-- | floor((6029 - 3840)/2) = 1094 and first attachment 1063. The
-- | predicate's own width suffices, starting its word 560 after the
-- | divider at 6589.
coldRainPredicate ∷ Strokes → Array Primitive
coldRainPredicate { heavy } =
  [ line heavy 6029 (-1400) 6029 1400, level "is falling" 6589 (-400) ]

-- | The slanted segments and labels, in order.
slantsOf ∷ Drawing → Array Primitive
slantsOf drawing = Array.filter isSlantPart drawing.primitives
  where
  isSlantPart primitive = case primitive of
    SegmentPrimitive segment → isSlanted segment
    CornerPrimitive _ → false
    PolylinePrimitive _ → false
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
    PolylinePrimitive _ → false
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
