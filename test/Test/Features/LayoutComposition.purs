-- | Horizontal composition by Kennedy's extents (R3) with the G2b marks.
-- | The fixture's exact slanted word starts and attachment spacing are
-- | worked in `Test.Features.Layout`.
module Test.Features.LayoutComposition (layoutCompositionSpec) where

import Prelude

import Data.Maybe (Maybe(..))
import Domain.Geometry (fromInt)
import Features.Layout.Settings (MarkLength(..))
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
    -- "dog" advances 2880. The first slanted label reaches only 3250
    -- at the end of the divider's last band (y = 1600), so "dog"'s end
    -- at 3280 sets the divider at 4155 and "barks" starts at 5030.
    -- The slant's label reaches x = 126588/13 beneath the predicate.
    -- Its x in corner parts is 126588 × (275210/13) = 2679867960.
    (lastDividerAndWords <$> drawnDiagram fixtureSettings underPredicate)
      `shouldEqual` withStrokes underPredicateParts
    (farthestSlantedReach <$> drawnDiagram fixtureSettings underPredicate)
      `shouldEqual` pure (Just (BigInt.fromInt 126588 * BigInt.fromInt 21170))
  it "lets a predicate's slant push the next slot only in deep bands"
    $ deferred \_ → do
        -- "dogs" ends at 4240, so its divider is at 5115. The first
        -- predicate slant reaches left to floor(400 - 56 × 75 / 130)
        -- = 367. The predicate starts at 5190 + 800 - 367 = 5623.
        -- "eat" starts at 6023 and ends at 8903, setting the object
        -- divider to 9778. "noisily" attaches at 7974, then its label's
        -- top edge reaches x = 7974 + 924 + (56 × 1280)/65 at y =
        -- 853 - (33 × 1280)/65. The object's slant starts at 367 in
        -- band 0. Both edges run at 33/56, and their opposite rounding
        -- in bands 2 and 6 sets the largest fit at 10562. The object's
        -- words start at 10962.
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
    -- The large gap puts the light word 1963 from its slant. To clear
    -- the stroke, its start moves to (2734, 773) after its attachment.
    -- The divider drops 8000 beyond the heavy edge, to 8075. Its last
    -- band ends at 8400, where the slanted label's top edge rounds up
    -- to x = 9115. The divider stands at 9990. With the raised words
    -- above its bands, "barks" would fit to the left; the floor puts
    -- its first word at the divider instead.
    (lastDividerAndWords <$> drawnDiagram deepDivider underPredicate)
      `shouldEqual` withStrokes deepDividerParts
  where
  deepDividerParts { heavy } =
    [ line heavy 9990 (-1400) 9990 8075, level "barks" 9990 (-2000) ]
  raised = fixtureSettings { textGap = fromInt 2000 }
  deepDivider = raised { subjectDividerDrop = FixedLength (fromInt 8000) }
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
    [ line heavy 4155 (-1400) 4155 1400, level "barks" 5030 (-400) ]
  deepPush = clause (slotOf "dogs" [])
    (slotOf "eat" [ "often", "noisily" ])
    [ slotOf "bones" [ "big" ] ]
  deepPushParts { heavy } =
    [ line heavy 9778 0 9778 (-1400), level "bones" 10962 (-400) ]
