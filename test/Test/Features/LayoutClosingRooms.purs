-- | Exact rooms before selecting a fork's common minimum.
module Test.Features.LayoutClosingRooms (closingRoomsSpec) where

import Prelude

import Data.Array as Array
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Domain.Geometry (Units, fromInt)
import Domain.Primitive (Pattern(..), mkStroke)
import Domain.Slope (Slope, thirtyThreeFiftySix, twentyTwentyOne)
import Features.Layout.ForkFrame (gapRooms)
import Features.Layout.ForkLabels (Label, Spacing)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

type RoomFixture =
  { text ∷ String
  , advance ∷ Int
  , ascent ∷ Int
  , descent ∷ Int
  , gentle ∷ Array Int
  , steep ∷ Array Int
  }

closingRoomsSpec ∷ Spec Unit
closingRoomsSpec = describe "the room beside light closing arms" do
  for_ fixtures fixtureSpec
  where
  fixtureSpec fixture = it ("measures " <> fixture.text <> " in each gap")
    $ deferred \_ → do
        rooms twentyTwentyOne fixture `shouldEqual` map fromInt fixture.gentle
        rooms thirtyThreeFiftySix fixture `shouldEqual` map fromInt
          fixture.steep

-- | Line margin c is 175. For widths 1120 and 1420 the gentle
-- | depths are 1521 and 1836 and the steep depths are 2406 and 2915.
-- | Add the advance to 2d, d + c, or 2c for the three gap types.
-- | With width 1123 the gentle depth is ceil(1324.05 + 199.375)
-- | = 1524. Rounding the two terms separately would give 1525.
fixtures ∷ Array RoomFixture
fixtures =
  [ { text: "x"
    , advance: 960
    , ascent: 1120
    , descent: 0
    , gentle: [ 4002, 2656, 1310 ]
    , steep: [ 5772, 3541, 1310 ]
    }
  , { text: "and"
    , advance: 2880
    , ascent: 1120
    , descent: 0
    , gentle: [ 5922, 4576, 3230 ]
    , steep: [ 7692, 5461, 3230 ]
    }
  , { text: "(and)"
    , advance: 4800
    , ascent: 1120
    , descent: 300
    , gentle: [ 8472, 6811, 5150 ]
    , steep: [ 10630, 7890, 5150 ]
    }
  , { text: "ink"
    , advance: 960
    , ascent: 1123
    , descent: 0
    , gentle: [ 4008, 2659, 1310 ]
    , steep: [ 5782, 3546, 1310 ]
    }
  ]

rooms ∷ Slope → RoomFixture → Array Units
rooms slope fixture =
  roomAt [ label ] 0 <> roomAt [ label, label ] 0 <> roomAt
    [ label, label, label ]
    1
  where
  label ∷ Label
  label =
    { text: fixture.text
    , size:
        { advance: fromInt fixture.advance
        , ascent: fromInt fixture.ascent
        , descent: fromInt fixture.descent
        }
    }
  arm = mkStroke (fromInt 75) Solid
  roomAt joiners index =
    Array.slice index (index + 1)
      (gapRooms slope spacing arm { joiners, correlative: Nothing })

spacing ∷ Spacing
spacing =
  { hair: fromInt 100
  , halfLine: fromInt 75
  , halfJoiner: fromInt 38
  , lineWidth: fromInt 150
  , link: fromInt 800
  }
