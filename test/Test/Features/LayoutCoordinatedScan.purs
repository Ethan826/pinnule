-- | The depth chosen for coordinated phrases is the least that clears at
-- | the gap's width used at placement (owner ruling R1, P2-T04b review
-- | rounds 2 to 4), found with objects reused by band shift (owner
-- | ruling R2), worked with the fixed metric:
-- |
-- | - the reviewers' two sentences, where the step that clears is not
-- |   found by halving or lies above the one chosen against the gap's
-- |   least width, and the corridor's scan running past a band period,
-- |   so that objects are reused;
-- | - the small cases (`Test.CoordinatedScanAnalyses`), whose scans run
-- |   past one band period and at most `smallSpan` steps.
-- |
-- | The brute force and the slow exact scan that check these choices are
-- | in the slow tier (`Test.Features.LayoutCoordinatedOracles`).
-- |
-- | Every check runs when its test runs (`Test.Deferred`), none while the
-- | spec tree is built.
module Test.Features.LayoutCoordinatedScan
  ( layoutCoordinatedScanSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Data.Lazy (force)
import Data.Maybe (Maybe(..))
import Data.Traversable (traverse)
import Domain.Geometry (Units, fromInt)
import Domain.Grammar (Analysis)
import Effect.Aff (Aff)
import Features.Layout.Style (Style)
import Test.CoordinatedScan (laidOf, scanSpans)
import Test.CoordinatedScanAnalyses (corridor, smallCases, wandered)
import Test.CoordinationsIn (onlyCoordination)
import Test.Deferred (deferred)
import Test.LayoutFixtures (referenceStyle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | The steps after which an object at the fixtures' settings repeats
-- | moved, 400 / gcd (400, 4) (`Features.Layout.ObjectCache`).
periodSteps ∷ Int
periodSteps = 100

-- | The most steps a small case's scan may run, so that the slow exact
-- | scan and the brute force over every step stay short: four band
-- | periods.
smallSpan ∷ Int
smallSpan = 400

layoutCoordinatedScanSpec ∷ Spec Unit
layoutCoordinatedScanSpec =
  describe "Features.Layout, coordinated phrases' least depth" do
    it "hangs \"in unreasonable awe\" at step 2386, not 3086" do
      withFixed \style → either fail
        (_ `shouldEqual` { step: Just (fromInt 2386), gaps: [ fromInt 4424 ] })
        (firstLaid style corridor)
    it "hangs \"in awe\" at step 1786 at the gap of 4819 it settles on" do
      withFixed \style → either fail
        (_ `shouldEqual` { step: Just (fromInt 1786), gaps: [ fromInt 4819 ] })
        (firstLaid style wandered)
    it "scans the corridor's phrase past a band period, reusing objects" do
      withFixed \style → either fail
        (_ `shouldEqual` [ true ])
        (pastPeriod <$> (onlyCoordination corridor >>= scanSpans style))
    it "scans each small case past a band period and within the bound" do
      withFixed \style → either fail
        (\found → found `shouldEqual` map (_ { within = true }) found)
        (traverse (smallSpans style) smallCases)
  where
  pastPeriod = map (_ > periodSteps)

-- | The fixed metric's style, or a failure, the check run when the test
-- | runs.
withFixed ∷ (Style → Aff Unit) → Aff Unit
withFixed check = deferred \_ → either fail check (force referenceStyle)

-- | How far the scan of each phrase but the last of the small case's
-- | coordination runs, and whether each runs past a band period and
-- | within `smallSpan` steps.
smallSpans
  ∷ Style
  → Analysis
  → Either String { sentence ∷ String, spans ∷ Array Int, within ∷ Boolean }
smallSpans style analysis = do
  spans ← onlyCoordination analysis >>= scanSpans style
  pure { sentence: analysis.sentence, spans, within: Array.all inBound spans }
  where
  inBound span = span > periodSteps && span <= smallSpan

-- | The first conjunct's step and the gaps of the analysis's one
-- | coordination.
firstLaid
  ∷ Style → Analysis → Either String { step ∷ Maybe Units, gaps ∷ Array Units }
firstLaid style analysis = do
  coordination ← onlyCoordination analysis
  laid ← laidOf style coordination
  pure { step: join (Array.head laid.steps), gaps: laid.gaps }
