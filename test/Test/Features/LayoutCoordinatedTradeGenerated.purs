-- | G4e's trade for joined phrases on generated input, in two ways.
-- |
-- | - Generated scripts (`Test.TradeScans`): the trade takes the step the
-- |   exhaustive scorer takes. Each script's own step is 2 and its bound
-- |   hangs it at 10; the gap at each step from 2 to 12 is drawn from
-- |   nothing to 12 falls; a request for each step from 3 to 9 lands up
-- |   to 2 steps deeper; and at about half of them a part is known, whose
-- |   least gap is no more than the gap where the request lands, and up
-- |   to a fall less, so that the bound it gives is a true bound from
-- |   below, and equal to a score at times.
-- | - Real joined groups, laid out (`Test.TradeGroups`): generated
-- |   analyses of two to five conjuncts on the subject and the verb
-- |   (`Test.CoordinatedAnalysisGenerators`), and the corridor, the
-- |   wandering sentence and the small cases, with the fixed metric. The
-- |   layout draws each phrase before the last at the step and gap an
-- |   exhaustive scorer that prunes nothing chooses. Slow tier only.
module Test.Features.LayoutCoordinatedTradeGenerated
  ( layoutCoordinatedTradeGenerated
  , layoutCoordinatedTradeGroups
  ) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Foldable (for_)
import Data.Lazy (force)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..), fst, snd)
import Domain.Geometry (Units, fromInt)
import Domain.Grammar (Analysis)
import Domain.Slope (modifierDimensions)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Features.Layout.Style (Style)
import Test.CoordinatedAnalysisGenerators (genCoordinated)
import Test.CoordinatedScanAnalyses (corridor, pastPeriodCases, wandered)
import Test.CoordinationsIn (allCoordinations)
import Test.Deferred (deferred)
import Test.LayoutFixtures (referenceStyle)
import Test.QuickCheck (Result, (===))
import Test.QuickCheck.Gen (Gen, chooseInt, randomSample')
import Test.Sampled
  ( SampledGroup
  , defaultSizes
  , property
  , sampled
  )
import Test.Spec.Assertions (fail, shouldEqual)
import Test.TradeGroups (tradeFaults)
import Test.TradeScans (Script, Table, exhaustiveStep, scriptWith, tradedStep)

layoutCoordinatedTradeGenerated ∷ SampledGroup
layoutCoordinatedTradeGenerated =
  { path: [ "Features.Layout, joined phrases traded up" ]
  , checks:
      [ property defaultSizes
          "takes the least score on generated groups, as the scorer does"
          agreeing
      ]
  }

-- | Real joined groups laid out against the exhaustive scorer: the
-- | named ones, and a sample of generated analyses, four at full size.
-- | A request the trade may pass over unhung rarely wins in a real group,
-- | since a part is known only at a step the junction surely takes, so
-- | the sample catches a fault of that pruning now and then, the scripts
-- | above every time.
layoutCoordinatedTradeGroups ∷ SampledGroup
layoutCoordinatedTradeGroups =
  { path: [ "Features.Layout, joined phrases traded up, laid out" ]
  , checks:
      [ sampled { small: 1, full: 1 }
          "draws the named groups where the unpruned scorer does"
          (const (withFixed \style → for_ named (scoredIn style)))
      , sampled { small: 1, full: 4 }
          "draws generated groups where the unpruned scorer does"
          generatedGroups
      ]
  }
  where
  named = [ corridor, wandered ] <> pastPeriodCases

-- | The trade's step and the scorer's on one generated script.
agreeing ∷ Gen Result
agreeing = map agree genScript
  where
  agree script = tradedStep script === exhaustiveStep script

-- | A sample of generated analyses of the size given, each checked.
generatedGroups ∷ Int → Aff Unit
generatedGroups size = do
  sample ← liftEffect (randomSample' size genCoordinated)
  withFixed \style → for_ sample (scoredIn style)

-- | No phrase of any coordination in the analysis drawn otherwise than
-- | the scorer chooses.
scoredIn ∷ Style → Analysis → Aff Unit
scoredIn style analysis = either fail
  (_ `shouldEqual` { sentence: analysis.sentence, faults: [] })
  do
    coordinations ← allCoordinations analysis
    faults ← traverse (tradeFaults style) coordinations
    pure { sentence: analysis.sentence, faults: Array.concat faults }

-- | The fixed metric's style, or a failure, the check run when the test
-- | runs.
withFixed ∷ (Style → Aff Unit) → Aff Unit
withFixed check = deferred \_ → either fail check (force referenceStyle)

genScript ∷ Gen Script
genScript = do
  gaps ← traverse genGap (Array.range 2 12)
  landings ← traverse genLanding (Array.range 3 9)
  known ← traverse (genKnown gaps landings) (Array.range 3 9)
  pure (scriptWith { gaps, landings, known: Array.catMaybes known })

-- | The gap at the step: nothing to 12 falls.
genGap ∷ Int → Gen (Tuple Int Units)
genGap step = Tuple step <<< fromInt <$> chooseInt 0
  (12 * modifierDimensions.fall)

-- | Where a request for the step lands: up to 2 steps deeper.
genLanding ∷ Int → Gen (Tuple Int Int)
genLanding step = Tuple step <<< (_ + step) <$> chooseInt 0 2

-- | At about half the steps, a part whose least gap is the gap where the
-- | request lands, less up to a fall.
genKnown ∷ Table Units → Table Int → Int → Gen (Maybe (Tuple Int Units))
genKnown gaps landings step = do
  known ← chooseInt 0 1
  less ← chooseInt 0 modifierDimensions.fall
  pure (partIf (known == 1) less)
  where
  landed = fromMaybe step (lookedIn landings step)
  gapAt at = fromMaybe mempty (lookedIn gaps at)
  partIf true less = Just (Tuple step (gapAt landed <> fromInt (negate less)))
  partIf false _ = Nothing

lookedIn ∷ ∀ a. Table a → Int → Maybe a
lookedIn table step = snd <$> Array.find (eq step <<< fst) table
