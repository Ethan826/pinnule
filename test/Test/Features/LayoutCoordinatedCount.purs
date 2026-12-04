-- | How much layout measures for coordinated phrases nested in one
-- | another (owner ruling R1 of the P2-T04b continuation, 2026-12-03):
-- | "I sat for apples and by me.", the same coordination nested under
-- | "apples" (`Test.CoordinatedTimingCases`), drawn one, two and three
-- | levels deep with the fixed metric, each word its advance is asked for
-- | counted. Only the coordination on "sat" scans for its phrases' least
-- | depth; those nested in an object hang below all to their right, so
-- | each level adds the same number of words measured. An inner
-- | coordination that scanned at every step its outer one tries
-- | multiplied the count by a power of the band period in the depth.
-- |
-- | The counts are exact: the fixed metric and the layout are
-- | deterministic, so any change to how often layout measures shows here.
module Test.Features.LayoutCoordinatedCount
  ( layoutCoordinatedCountSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Traversable (traverse)
import Effect (Effect)
import Effect.Class (liftEffect)
import Test.CoordinatedTimingCases (applesDrawn)
import Test.Metrics (referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | The drawing's outcome, and how many words were measured for it.
type Counted = { outcome ∷ String, calls ∷ Int }

foreign import countedCallsImpl
  ∷ ((String → String) → String) → Effect Counted

layoutCoordinatedCountSpec ∷ Spec Unit
layoutCoordinatedCountSpec =
  describe "Features.Layout, coordinated phrases nested, words measured" do
    it "measures the same number more at each level, to three levels" do
      counted ← liftEffect (traverse countedAt [ 1, 2, 3 ])
      { outcomes: map _.outcome counted
      , calls: map _.calls counted
      , steps: stepsOf (map _.calls counted)
      }
        `shouldEqual`
          { outcomes: [ "drawn", "drawn", "drawn" ]
          , calls: [ 209, 1609, 3009 ]
          , steps: [ 1400, 1400 ]
          }

-- | "I sat for apples and by me." nested the levels given, drawn, each
-- | word measured counted.
countedAt ∷ Int → Effect Counted
countedAt levels = countedCallsImpl drawnCounting
  where
  drawnCounting count = applesDrawn (countingWith count) levels
  countingWith count = referenceMetrics
    { advance = referenceMetrics.advance <<< count }

-- | How much each count exceeds the one before.
stepsOf ∷ Array Int → Array Int
stepsOf counts = Array.zipWith (-) (Array.drop 1 counts) counts
