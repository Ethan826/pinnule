-- | Horizontal composition by Kennedy's extents (R3), on diagrams built
-- | by hand. Shared arithmetic is in `Test.Features.Layout`'s header: band
-- | j holds 400 j < y ≤ 400 (j + 1); words occupy bands -5 to -1 from
-- | their start to their end; a divider at x occupies x - 75 to x + 75; a
-- | light slant attached at a has its top corners at (a - 30, 22.5) and
-- | (a + 30, -22.5); its label's top corner is at a + (2400, 400) and its
-- | top edge runs on along (3, 4).
module Test.Features.LayoutComposition (layoutCompositionSpec) where

import Prelude

import Data.Maybe (Maybe(..))
import Domain.Geometry (fromInt)
import JS.BigInt as BigInt
import Test.LayoutDiagrams
  ( clause
  , farthestSlantedReach
  , lastDividerAndWords
  , slotOf
  )
import Test.LayoutFixtures
  ( box
  , drawnDiagram
  , fixtureSettings
  , level
  , line
  , withStrokes
  )
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

layoutCompositionSpec ∷ Spec Unit
layoutCompositionSpec = describe "Features.Layout, composition (R3)" do
  it "runs a subject's slant under the predicate's line" $ deferred \_ → do
    -- "dog" (2880) with "extraordinarily" (14400) attached at 400, its
    -- label at (1776, 1168). The divider: bands -4 to -1 need
    -- 3280 + 875 = 4155; band 3 (1200 < y ≤ 1600) holds the label's top
    -- edge to 400 + 2400 + 0.75 × 1200 = 3700, needing 4575, the most.
    -- "barks" (4800): bands -4 to -1 need 4650 + 800 - 400 = 5050, so
    -- its words start at 5450. It draws nothing below the line, so the
    -- label runs on beneath it, to x = 1776 + 1024 + 0.6 × 14400 =
    -- 11440 (114400 tenths), past the start of "barks".
    (lastDividerAndWords <$> drawnDiagram fixtureSettings underPredicate)
      `shouldEqual` withStrokes underPredicateParts
    (farthestSlantedReach <$> drawnDiagram fixtureSettings underPredicate)
      `shouldEqual` pure (Just (BigInt.fromInt 114400))
  it "lets a predicate's slant push the next slot only in deep bands"
    $ deferred \_ → do
        -- "dogs" (3840); divider at 4240 + 875 = 5115, occupying 5040 to
        -- 5190 down to band 3. "eat" (2880) with "often" at 400 and
        -- "noisily" (6720) at 400 + 2147: in band 0 its first slant
        -- starts at the corner 400 - 30 = 370, needing
        -- 5190 + 800 - 370 = 5620, more than bands -4 to -1 need (5590);
        -- so "eat" is at 6020 and "noisily" attaches at 8167. Its stretch
        -- is 3680, ending at 9300. Object divider: bands -4 to -1 need
        -- 6020 + 2880 + 875 = 9775. "bones" (4800) with "big" at 400:
        -- bands -4 to -1 need 9850 + 400 = 10250. In each band k from 1
        -- to 10, "noisily"'s label reaches 8167 + 2400 + 300 k and
        -- "big"'s slant starts at
        -- floor(400 - 30 + 0.75 (400 k - 22.5)) = 353 + 300 k, needing
        -- 10567 + 800 - 353 = 11014 (band 0 needs 10567 + 800 - 370 =
        -- 10997). So "bones" starts at 11014, its words at 11414, where
        -- one rectangle above the line would have put them at 10650.
        (lastDividerAndWords <$> drawnDiagram fixtureSettings deepPush)
          `shouldEqual` withStrokes deepPushParts
  it "places by occupied bands, not by empty padding" $ deferred \_ → do
    -- Padding 2000: "Love" (3840) runs from 2000 to 5840. The divider:
    -- bands -4 to -1 need 5840 + 800 + 75 = 6715, and nothing occupied
    -- forbids it, though "Love"'s stretch runs on to 7840. "conquers"
    -- (7680, words at 2000 in its own coordinates): bands -4 to -1 need
    -- 6715 + 75 + 800 - 2000 = 5590, so its words start at 7590, after
    -- the divider; its stretch ends at 5590 + 2000 + 7680 + 2000 =
    -- 17270. Bounds: x from -75 to 17270 + 75 = 17345 (baseline), y
    -- from -1680 (words) to 1400 + 75 = 1475 (divider). Floors on the
    -- padded stretches would put the divider at 7840 and "conquers" at
    -- 9840.
    drawnDiagram padded loveConquers `shouldEqual` withStrokes paddedLove
  it "keeps a divider after the words it shares no band with" $ deferred \_ → do
    -- Text gap 2000: the words' box runs from y = -3280 to -1680 (bands
    -- -9 to -5) and the divider from -1400 to 1400 (bands -4 to 3), so
    -- they share no band. The divider stands at the end of "Love"'s
    -- words, 400 + 3840 = 4240, not at its stretch's end, 4640.
    -- "conquers": bands -9 to -5 need 4240 + 800 - 400 = 4640, so its
    -- words start at 5040, after the divider; its stretch ends at
    -- 4640 + 400 + 7680 + 400 = 13120. Bounds: x from -75 to 13195, y
    -- from -3280 to 1475.
    drawnDiagram raised loveConquers `shouldEqual` withStrokes raisedLove
  it "starts a slot's words no earlier than its divider" $ deferred \_ → do
    -- Text gap 2000, hang gap 400 and a divider dropping 8000. The
    -- slant's word hangs max(400, 320 - 2000 + 100) = 400 below the
    -- line's center, so it starts
    -- a = ceil((5 × 400 + 3 (2000 + 1280)) / 20) = 592 steps along and
    -- b = 2000 / 5 = 400 off: 592 (3, 4) + 400 (4, -3) = (3376, 1168),
    -- so at (3776, 1168). Its top edge starts at 1280 (4, -3) / 5 from
    -- there, (4800, 400), the hang gap below the line, and runs
    -- x = 4800 + 0.75 (y - 400), reaching 10500 at y = 8000, the bottom
    -- of the divider's last band. So the divider
    -- stands at 10500 + 800 + 75 = 11375. "barks"'s words (bands -9 to
    -- -5) share no band with it (bands -4 to 19); fitted to "dog"'s
    -- words alone they would start at 400 + 2880 + 800 = 4080. The floor
    -- puts them at the divider, 11375.
    (lastDividerAndWords <$> drawnDiagram deepDivider underPredicate)
      `shouldEqual` withStrokes deepDividerParts
  where
  deepDividerParts { heavy } =
    [ line heavy 11375 (-1400) 11375 8000, level "barks" 11375 (-2000) ]
  raised = fixtureSettings { textGap = fromInt 2000 }
  deepDivider = raised { subjectDividerDrop = fromInt 8000 }
  raisedLove { heavy } =
    { bounds: box (-75) (-3280) 13195 1475
    , primitives:
        [ line heavy 0 0 13120 0
        , level "Love" 400 (-2000)
        , line heavy 4240 (-1400) 4240 1400
        , level "conquers" 5040 (-2000)
        ]
    }
  padded = fixtureSettings { wordPadding = fromInt 2000 }
  loveConquers = clause (slotOf "Love" []) (slotOf "conquers" []) []
  paddedLove { heavy } =
    { bounds: box (-75) (-1680) 17345 1475
    , primitives:
        [ line heavy 0 0 17270 0
        , level "Love" 2000 (-400)
        , line heavy 6715 (-1400) 6715 1400
        , level "conquers" 7590 (-400)
        ]
    }
  underPredicate = clause (slotOf "dog" [ "extraordinarily" ])
    (slotOf "barks" [])
    []
  underPredicateParts { heavy } =
    [ line heavy 4575 (-1400) 4575 1400, level "barks" 5450 (-400) ]
  deepPush = clause (slotOf "dogs" [])
    (slotOf "eat" [ "often", "noisily" ])
    [ slotOf "bones" [ "big" ] ]
  deepPushParts { heavy } =
    [ line heavy 9775 0 9775 (-1400), level "bones" 11414 (-400) ]
