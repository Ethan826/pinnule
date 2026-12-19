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
    -- "dog" advances 2880. Its centered slant attaches 1440 after
    -- the word's start and reaches another 2850 in the divider's
    -- last band. With the divider edge and margin (175), the right
    -- needs 4465, so the least width is 2 × 4465 - 2880 - 1 = 6049.
    -- The attachment is at 1584 + 1440 = 3024, 2624 beyond its
    -- T03 position. The farthest reach is 126588/13 + 2624.
    (lastDividerAndWords <$> drawnDiagram fixtureSettings underPredicate)
      `shouldEqual` withStrokes underPredicateParts
    (farthestSlantedReach <$> drawnDiagram fixtureSettings underPredicate)
      `shouldEqual` pure
        ( Just
            ( BigInt.fromInt 126588 * BigInt.fromInt 21170 +
                BigInt.fromInt 2624 * BigInt.fromInt 275210
            )
        )
  it "accounts for a predicate's slant in the next stretch's deep bands"
    $ deferred \_ → do
        -- "dogs" and "eat" advance 3840 and 2880, so their least
        -- widths are 4960 and 4000. The two verb attachments have a
        -- span of 1951 and stand 465 and 2416 after the verb's start.
        -- The object's one attachment is 2400 after its word start.
        -- Contour rounding in bands 2 and 6 required a gap of 2988
        -- at the old 800 margin, or 2288 at the 100 margin. The
        -- content origins need 2416 + 2288 - 2400 = 2304 apart.
        -- Their least widths already give 4000 apart. The object
        -- divider is at 8960, with words starting at 9520.
        (lastDividerAndWords <$> drawnDiagram fixtureSettings deepPush)
          `shouldEqual` withStrokes deepPushParts
  it "places by occupied bands, not by empty padding" $ deferred \_ → do
    -- Initial padding 2000 does not enter the solve. The words advance
    -- 3840 and 7680. Adding 1120 to each gives the least feasible
    -- widths, 4960 and 8800, since 560 exceeds the margin plus edge.
    drawnDiagram padded loveConquers `shouldEqual` withStrokes paddedLove
  it "keeps a divider after the words it shares no band with" $ deferred \_ → do
    -- Text gap 2000: the words' box runs from y = -3280 to -1680 (bands
    -- -9 to -5) and the divider from -1400 to 1400 (bands -4 to 3), so
    -- they share no band. Half a tall letter beside each word still
    -- sets the widths to 4960 and 8800, with words at 560 and 5520.
    drawnDiagram raised loveConquers `shouldEqual` withStrokes raisedLove
  it "starts a slot's words no earlier than its divider" $ deferred \_ → do
    -- The large gap puts the light word 1963 from its slant. To clear
    -- the stroke, its start moves to (2734, 773) after its attachment.
    -- The divider drops 8000 beyond the heavy edge, to 8075. Its last
    -- band ends at 8400, where the slanted label's top edge rounds up
    -- to x = 8715 beyond the attachment. The right side needs
    -- 1440 + 8715 + 175 = 10330. The least width is
    -- 2 × 10330 - 2880 - 1 = 17779. "barks" begins 560 after it.
    (lastDividerAndWords <$> drawnDiagram deepDivider underPredicate)
      `shouldEqual` withStrokes deepDividerParts
  where
  deepDividerParts { heavy } =
    [ line heavy 17779 (-1400) 17779 8075, level "barks" 18339 (-2000) ]
  raised = fixtureSettings { textGap = fromInt 2000 }
  deepDivider = raised { subjectDividerDrop = FixedLength (fromInt 8000) }
  raisedLove { heavy } =
    { bounds: box (-75) (-3280) 13835 1475
    , primitives:
        [ line heavy 0 0 13760 0
        , level "Love" 560 (-2000)
        , line heavy 4960 (-1400) 4960 1400
        , level "conquers" 5520 (-2000)
        ]
    }
  padded = fixtureSettings { wordPadding = fromInt 2000 }
  loveConquers = clause (slotOf "Love" []) (slotOf "conquers" []) []
  paddedLove { heavy } =
    { bounds: box (-75) (-1680) 13835 1475
    , primitives:
        [ line heavy 0 0 13760 0
        , level "Love" 560 (-400)
        , line heavy 4960 (-1400) 4960 1400
        , level "conquers" 5520 (-400)
        ]
    }
  underPredicate = clause (slotOf "dog" [ "extraordinarily" ])
    (slotOf "barks" [])
    []
  underPredicateParts { heavy } =
    [ line heavy 6049 (-1400) 6049 1400, level "barks" 6609 (-400) ]
  deepPush = clause (slotOf "dogs" [])
    (slotOf "eat" [ "often", "noisily" ])
    [ slotOf "bones" [ "big" ] ]
  deepPushParts { heavy } =
    [ line heavy 8960 0 8960 (-1400), level "bones" 9520 (-400) ]
