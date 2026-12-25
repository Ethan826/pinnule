-- | A change of angle preserves the whole stack, including inner floors.
module Test.Features.LayoutClosingSlope (closingSlopeSpec) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe)
import Domain.Extent (noExtent)
import Domain.Geometry (Units, fromInt)
import Domain.ReserveBelow (nothingReserved)
import Domain.Slope (Slope, dimensions)
import Features.Layout.ForkArm (ArmLayout(..), stackArms, stackDetails)
import Features.Layout.ForkStack (stackedClosing)
import Test.Deferred (deferred)
import Test.LayoutFixtures (checkedStyle, fixtureSettings)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

closingSlopeSpec ∷ Spec Unit
closingSlopeSpec = describe "closing arm angle across stacks" do
  it "keeps the inner floors when a gentle stack turns steep" $ deferred \_ → do
    -- 9000 rounds to 9030 on the gentle lattice, above 7.4 T.
    -- Steep rooms would put the second line at 1000. Its floor of
    -- 3000 pushes the next to 7000, and 11850 rounds up to 11872.
    map (_.offsets <<< stackDetails) (firstStack unit) `shouldEqual` pure
      (map fromInt [ 0, 3000, 7000, 11872 ])
  it "keeps the steep lattice when a later fit alone would be gentle"
    $ deferred \_ → do
        map readStack (laterAlone unit) `shouldEqual` pure
          { fall: 21, offsets: map fromInt [ 0, 1000, 2000, 3024 ] }
        -- Rounding 11872 to the gentle lattice first gives 11886 and
        -- then 11984 when restacked steep. A retained slope avoids that.
        map readStack (laterRound unit) `shouldEqual` pure
          { fall: 56, offsets: map fromInt [ 0, 3000, 7000, 11872 ] }
  where
  style _ = checkedStyle fixtureSettings
  firstStack _ = map firstAt (style unit)
  laterAlone _ = map laterAt (style unit)
  laterRound _ = do
    measured ← style unit
    first ← firstStack unit
    pure (stackArms measured ClosingArms later (Just first))
  firstAt measured = stackArms measured ClosingArms fit Nothing
  laterAt measured = stackArms measured ClosingArms later Nothing
  readStack stack =
    { fall: (dimensions details.slope).fall, offsets: details.offsets }
    where
    details = stackDetails stack
  fit slope = fitRooms rooms slope
    where
    rooms =
      if (dimensions slope).fall == 21 then [ 3000, 1000, 5000, 0 ]
      else [ 1000, 4000, 4850, 0 ]
  later = fitRooms [ 1000, 1000, 1000, 0 ]

-- | Use the real sequential stack with otherwise empty pieces.
fitRooms ∷ Array Int → Slope → Array Units → Array Units
fitRooms rooms slope floors =
  stackedClosing slope mempty (Array.mapWithIndex piece rooms)
  where
  piece index room =
    { columns: noExtent
    , room: fromInt room
    , reserved: nothingReserved
    , least: fromMaybe mempty (Array.index floors index)
    }
