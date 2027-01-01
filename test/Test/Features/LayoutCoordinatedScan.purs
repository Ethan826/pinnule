-- | The depth chosen for coordinated phrases is the least that clears at
-- | the gap's width used at placement (owner ruling R1, P2-T04b review
-- | rounds 2 to 4), found with objects reused by band shift (owner
-- | ruling R2), worked with the fixed metric:
-- |
-- | - the reviewers' second sentence, where the step that clears lies
-- |   above the one chosen against the gap's least width; and, since G4e
-- |   hangs the first (the corridor) a step below its own at a wider gap
-- |   (`Features.Layout.CoordinationTrade`), "I sat upon pineapples and
-- |   underneath us.", whose scan runs past two band periods, so that
-- |   objects are reused;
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
import Test.CoordinatedScanAnalyses (joinedPhrases, pastPeriodCases, wandered)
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
    -- G4e: the corridor's first phrase now hangs a step below its own at
    -- a gap wider than the joiner's, which costs less than the fall the
    -- least step took (`Features.Layout.CoordinationTrade`); this phrase
    -- still hangs at the least step, past two band periods.
    it "gives a deep phrase the least step at the joiner gap" do
      withFixed \style → firstClears style farDown andRoom false
    it "widens the gap for in awe and takes the first step that clears it" do
      withFixed \style → firstClears style wandered orRoom true
    -- G4e: the corridor's phrase, a step below its own, no longer runs
    -- past a band period; this one runs past two.
    it "scans a phrase past two band periods, reusing objects" do
      withFixed \style → either fail
        (_ `shouldEqual` [ true ])
        (pastPeriods <$> (onlyCoordination farDown >>= scanSpans style))
    it "scans each small case past a band period and within the bound" do
      withFixed \style → either fail
        (\found → found `shouldEqual` map (_ { within = true }) found)
        (traverse (smallSpans style) pastPeriodCases)
  where
  pastPeriods = map (_ > 2 * periodSteps)
  farDown = joinedPhrases "and" "upon" "pineapples" "underneath" "us"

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
