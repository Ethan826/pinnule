-- | Exact geometry fixtures at the three fork slopes.
module Test.Features.LayoutForkSlopeFixtures
  ( ForkSlope
  , forkSlopes
  , spacing
  , labelOfWidth
  ) where

import Prelude

import Domain.Geometry (fromInt)
import Domain.Slope (Slope, threeFour, thirtyThreeFiftySix, twentyTwentyOne)
import Features.Layout.ForkLabels (Label, Spacing)

type ForkSlope =
  { slope ∷ Slope
  , run ∷ Int
  , fall ∷ Int
  , length ∷ Int
  , room ∷ Int
  , settledDepth ∷ Int
  }

forkSlopes ∷ Array ForkSlope
forkSlopes =
  [ { slope: threeFour
    , run: 3
    , fall: 4
    , length: 5
    , room: 26
    , settledDepth: 96
    }
  , { slope: twentyTwentyOne
    , run: 20
    , fall: 21
    , length: 29
    , room: 22
    , settledDepth: 84
    }
  , { slope: thirtyThreeFiftySix
    , run: 33
    , fall: 56
    , length: 65
    , room: 32
    , settledDepth: 224
    }
  ]

spacing ∷ Spacing
spacing =
  { hair: fromInt 1
  , halfLine: fromInt 1
  , halfJoiner: fromInt 1
  , lineWidth: fromInt 2
  , link: mempty
  }

labelOfWidth ∷ Int → Label
labelOfWidth width =
  { text: "and"
  , size: { advance: fromInt 2, ascent: fromInt width, descent: mempty }
  }
