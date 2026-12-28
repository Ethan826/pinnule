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
import Data.Maybe (Maybe(..), isJust)
import Data.Traversable (traverse)
import Domain.Geometry (fromInt)
import Domain.Grammar (Analysis)
import Effect.Aff (Aff)
import Features.Layout.Style (Style)
import Test.CoordinatedContext (hangingOf)
import Test.CoordinatedScan (laidOf, scanFaultsAt, scanSpans)
import Test.CoordinatedScanAnalyses (corridor, smallCases, wandered)
import Test.CoordinationsIn (onlyCoordination)
import Test.Deferred (deferred)
import Test.LayoutFixtures (referenceStyle)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

-- | The steps after which an object at the fixtures' settings repeats
-- | moved, 400 / gcd (400, 56) (`Features.Layout.ObjectCache`).
periodSteps ∷ Int
periodSteps = 50

-- | The most steps a small case's scan may run, so that the slow exact
-- | scan and the brute force over every step stay short: eight band
-- | periods.
smallSpan ∷ Int
smallSpan = 400

layoutCoordinatedScanSpec ∷ Spec Unit
layoutCoordinatedScanSpec =
  describe "Features.Layout, coordinated phrases' least depth" do
    it "gives the corridor's first phrase the least step at the joiner gap" do
      withFixed \style → firstClears style corridor andRoom false
    it "widens the gap for in awe and takes the first step that clears it" do
      withFixed \style → firstClears style wandered orRoom true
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

-- | The room "and" needs at the fixed metric, 980 + 2880 + 0, and "or",
-- | 980 + 1920 + 0 (`Test.Features.LayoutCoordinatedSpacing` works the
-- | clearances).
andRoom ∷ Int
andRoom = 3860

orRoom ∷ Int
orRoom = 2900

-- | Each higher step fails at the width drawn, the joiner's room or, where
-- | the phrase needs it, wider.
firstClears ∷ Style → Analysis → Int → Boolean → Aff Unit
firstClears style analysis room needsWidth = either fail assert do
  coordination ← onlyCoordination analysis
  laid ← laidOf style coordination
  faults ← scanFaultsAt style Nothing (hangingOf coordination) coordination
  pure { laid, faults }
  where
  assert { laid, faults } = do
    let width = Array.head laid.gaps
    isJust (join (Array.head laid.steps)) `shouldEqual` true
    map (_ >= fromInt room) width `shouldEqual` Just true
    map (_ > fromInt room) width `shouldEqual` Just needsWidth
    faults `shouldEqual` []
