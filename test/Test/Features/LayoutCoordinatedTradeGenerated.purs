-- | G4e's trade for joined phrases on generated scripts
-- | (`Test.TradeScans`): the trade takes the step the exhaustive scorer
-- | takes. Each script's own step is 2 and its bound hangs it at 10; the
-- | gap at each step from 2 to 12 is drawn from nothing to 12 falls; a
-- | request for each step from 3 to 9 lands up to 2 steps deeper; and at
-- | about half of them a part is known, whose least gap is no more than
-- | the gap where the request lands, and up to a fall less, so that the
-- | bound it gives is a true bound from below, and equal to a score at
-- | times.
module Test.Features.LayoutCoordinatedTradeGenerated
  ( layoutCoordinatedTradeGenerated
  ) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Traversable (traverse)
import Data.Tuple (Tuple(..), fst, snd)
import Domain.Geometry (Units, fromInt)
import Domain.Slope (modifierDimensions)
import Test.QuickCheck (Result, (===))
import Test.QuickCheck.Gen (Gen, chooseInt)
import Test.Sampled (SampledGroup, defaultSizes, property)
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

-- | The trade's step and the scorer's on one generated script.
agreeing ∷ Gen Result
agreeing = map agree genScript
  where
  agree script = tradedStep script === exhaustiveStep script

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
