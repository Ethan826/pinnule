-- | How much layout measures for coordinated phrases nested in one
-- | another (owner ruling R1 of the P2-T04b continuation, 2026-12-03):
-- | "I sat for apples and by me.", the same coordination nested under
-- | "apples" (`Test.CoordinatedTimingCases`), drawn one, two and three
-- | levels deep with the fixed metric, each word its advance is asked for
-- | counted. Only the coordination on "sat" scans for its phrases' least
-- | depth; those nested in an object hang below all to their right, so
-- | each level adds the same number of words measured. An inner
-- | coordination that scanned at every step its outer one tries
-- | multiplied the count by a power of the band period in the depth. The
-- | same holds to five levels with a descending "yet" at each: a nested
-- | coordination hangs each conjunct before the last once, below all to
-- | its right, and measures its label's clearance against that same
-- | fragment and places it (rulings R24 and R25). Hung once for the
-- | clearance and again below all, each level doubled the work.
-- |
-- | The counts are exact: the fixed metric and the layout are
-- | deterministic, so any change to how often layout measures shows here.
module Test.Features.LayoutCoordinatedCount
  ( layoutCoordinatedCountSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..))
import Effect (Effect)
import Domain.TextMetrics (TextMetrics)
import Effect.Class (liftEffect)
import Test.CoordinatedScanAnalyses (joinedPhrases)
import Test.CoordinatedTimingCases
  ( analysisDrawn
  , applesDrawn
  , applesJoinedDrawn
  )
import Test.Counted (Counted, countedCalls, countingWith)
import Test.Metrics (descendingMetrics, referenceMetrics)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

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
          , calls: [ 11, 25, 39 ]
          , steps: [ 14, 14 ]
          }
    -- G4b step 4: only a label that descends needs its neighbors hung
    -- below the dashed line before the gaps are fitted, and placement
    -- starts from that hanging (ruling R24), so "yet" costs no more than
    -- "and": "for apples" is measured once.
    it "measures the conjuncts before the last once, beside a descender" do
      counted ← liftEffect (traverse countedJoined [ "and", "nor", "yet" ])
      { outcomes: map _.outcome counted, calls: map _.calls counted }
        `shouldEqual`
          { outcomes: [ "drawn", "drawn", "drawn" ], calls: [ 25, 25, 25 ] }
    -- Rulings R24 and R25: a "yet" at every level, beside the written
    -- "and". A conjunct hung for a descending label's clearance and then
    -- hung again below all for its placement doubled what each level
    -- added.
    it "measures the same number more at each level, to five, for yet" do
      counted ← liftEffect (traverse countedNested nestedCases)
      { outcomes: map _.outcome counted
      , and: stepsAndCounts (Array.take 5 counted)
      , yet: stepsAndCounts (Array.drop 5 counted)
      }
        `shouldEqual`
          { outcomes: Array.replicate 10 "drawn"
          , and: { calls: [ 11, 25, 39, 53, 67 ], steps: [ 14, 14, 14, 14 ] }
          , yet: { calls: [ 11, 25, 39, 53, 67 ], steps: [ 14, 14, 14, 14 ] }
          }

-- | "I sat for apples <joiner> beside me." drawn with the fixed metric,
-- | its "y" inked below the base, each word measured counted.
countedJoined ∷ String → Effect Counted
countedJoined joiner = countedCalls drawnCounting
  where
  analysis = joinedPhrases joiner "for" "apples" "beside" "me"
  drawnCounting count = analysisDrawn (countingWith count inked) analysis

-- | Each conjunction, at one to five levels.
nestedCases ∷ Array { joiner ∷ String, levels ∷ Int }
nestedCases = do
  joiner ← [ "and", "yet" ]
  levels ← Array.range 1 5
  pure { joiner, levels }

-- | "I sat for apples <joiner> by me." nested the levels given, drawn with
-- | the fixed metric, its "y" inked below the base, each word measured
-- | counted.
countedNested ∷ { joiner ∷ String, levels ∷ Int } → Effect Counted
countedNested case_ = countedCalls drawnCounting
  where
  drawnCounting count =
    applesJoinedDrawn (countingWith count inked) case_.joiner case_.levels

-- | The fixed metric, its "y" inked below the base.
inked ∷ TextMetrics
inked = descendingMetrics [ Tuple "y" { left: 0, right: 960, depth: 320 } ]

-- | The counts, and how much each exceeds the one before.
stepsAndCounts ∷ Array Counted → { calls ∷ Array Int, steps ∷ Array Int }
stepsAndCounts counted = { calls, steps: stepsOf calls }
  where
  calls = map _.calls counted

-- | "I sat for apples and by me." nested the levels given, drawn, each
-- | word measured counted.
countedAt ∷ Int → Effect Counted
countedAt levels = countedCalls drawnCounting
  where
  drawnCounting count =
    applesDrawn (countingWith count referenceMetrics) levels

-- | How much each count exceeds the one before.
stepsOf ∷ Array Int → Array Int
stepsOf counts = Array.zipWith (-) (Array.drop 1 counts) counts
