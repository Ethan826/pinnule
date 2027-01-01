-- | G4e's trade for joined phrases (`Features.Layout.CoordinationTrade`)
-- | run on phrases that draw nothing but the step their junction takes,
-- | and an exhaustive scorer to check it against. A script says where
-- | the phrase hangs at its own step and at the bound, where each
-- | request lands, the gap after it at each step it takes, and what is
-- | known of it at a step without hanging it. The least gap is -1, so no
-- | step is clear by it: the depth scan settles on the earliest hanging
-- | no wider than the bound's, or the bound's.
-- |
-- | The scorer hangs the phrase at every step from its own to the depth
-- | scan's end, the end left out, scores each hanging by the fall of the
-- | junction it takes and the gap after it, and keeps the first of the
-- | least, the settled hanging ahead of them all. It prunes nothing, so
-- | a bound that changed the choice would show.
module Test.TradeScans
  ( Script
  , Table
  , scriptWith
  , tradedStep
  , exhaustiveStep
  , countedTrade
  , falls
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either, hush)
import Data.Foldable (foldl)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Data.String as String
import Data.Tuple (Tuple(..), fst, snd)
import Data.Unfoldable (unfoldr)
import Domain.Extent (noExtent)
import Domain.Fragment (Fragment, unconnected)
import Domain.Geometry (Point(..), Units, boxOf, fromInt, times, toBigInt)
import Domain.Slope (modifierDimensions)
import Effect (Effect)
import Features.Layout.CoordinationDepth (clearestPhrase)
import Features.Layout.CoordinationSettled (Gaps, stepOf)
import Features.Layout.CoordinationTrade (tradedPhrase)
import Features.Layout.Failure (LayoutFailure)
import Features.Layout.Lowering (Contained, Lowerable, Lowering(..))
import Features.Layout.ObjectCache (Kept)
import JS.BigInt as BigInt
import Test.Counted (Counted, countedCalls)

-- | A scripted phrase: its own step, the step the bound hangs it at,
-- | where a request for each step lands, the gap after it at each step
-- | it takes, and the least gap a phrase hung from a step needs, where
-- | that is known without hanging it.
type Script =
  { own ∷ Units
  , bound ∷ Units
  , landing ∷ Units → Units
  , gap ∷ Units → Units
  , known ∷ Units → Maybe Units
  }

-- | Steps and values, each step listed at most once.
type Table a = Array (Tuple Int a)

-- | The script whose own step is 2 and whose bound hangs it at 10, each
-- | request landing where it asks unless listed, each gap 9 falls unless
-- | listed, the bound's nothing unless listed, and nothing known unless
-- | listed.
scriptWith
  ∷ { gaps ∷ Table Units, landings ∷ Table Int, known ∷ Table Units }
  → Script
scriptWith tables =
  { own: fromInt 2
  , bound: fromInt boundStep
  , landing
  , gap
  , known: looked tables.known
  }
  where
  landing step = maybe step fromInt (looked tables.landings step)
  gap step = fromMaybe (usualGap step) (looked tables.gaps step)
  usualGap step
    | step == fromInt boundStep = mempty
    | otherwise = falls 9

-- | The step the trade hangs the phrase at, or nothing if it fails.
tradedStep ∷ Script → Maybe Units
tradedStep script = stepOf <<< _.value <$> hush (tradedWith identity script)

-- | The step of the first hanging of least score among the settled one
-- | and the phrase hung from each step from its own to the end, the end
-- | left out, or nothing if the depth scan fails.
exhaustiveStep ∷ Script → Maybe Units
exhaustiveStep script = do
  settled ← hush (clearestPhrase (gapsOf script) least mempty lowerable)
  let
    end = stepOf settled.value
    requested = map (hungFrom script) (stepsBetween script.own end)
  pure (stepOf (foldl (lessOf script) settled.value requested))
  where
  lowerable = lowerableOf identity script

-- | The step the trade hangs the phrase at, as text, with the count of
-- | its hangings: at its own step and at the bound, and each request.
countedTrade ∷ Script → Effect Counted
countedTrade script = countedCalls outcomeOf
  where
  outcomeOf count = either (const "failed") stepText (tradedWith count script)
  stepText kept = BigInt.toString (toBigInt (stepOf kept.value))

-- | So many falls of the modifier slant, in layout units.
falls ∷ Int → Units
falls count = times (count * modifierDimensions.fall) (fromInt 1)

-- | The step the bound hangs a phrase at.
boundStep ∷ Int
boundStep = 10

-- | The least gap: -1, which no gap here is.
least ∷ Units
least = fromInt (-1)

tradedWith
  ∷ (String → String) → Script → Either LayoutFailure (Kept Fragment)
tradedWith count script =
  tradedPhrase (gapsOf script) least mempty (lowerableOf count script)

-- | The gaps the script gives, the least a known part needs its `along`.
gapsOf ∷ Script → Gaps
gapsOf script =
  { gapOf: script.gap <<< stepOf, atLeast: _.along, blocked: const false }

-- | The scripted phrase, each hanging counted with the function given.
lowerableOf ∷ (String → String) → Script → Lowerable
lowerableOf count script = { hang, within }
  where
  hang lowering objects =
    pure { value: atStep (counted (stepFor lowering)), objects }
  counted step = step <> fromInt (String.length (count ""))
  stepFor lowering = case lowering of
    Nothing → script.own
    Just (FromStep step) → script.landing step
    Just (Beneath _) → script.bound
  within _ step objects = pure { value: partOf <$> script.known step, objects }

partOf ∷ Units → Contained
partOf along = { extent: noExtent, bands: zero, along, fixed: noExtent }

-- | The phrase hung from the step, as the script lands it.
hungFrom ∷ Script → Units → Fragment
hungFrom script step
  | step == script.own = atStep script.own
  | otherwise = atStep (script.landing step)

-- | The first of the two if the second scores no less.
lessOf ∷ Script → Fragment → Fragment → Fragment
lessOf script best next
  | scoreOf script next < scoreOf script best = next
  | otherwise = best

-- | The fall of the junction the phrase takes, and the gap after it.
scoreOf ∷ Script → Fragment → Units
scoreOf script fragment = times modifierDimensions.fall step
  <> script.gap step
  where
  step = stepOf fragment

-- | Every step from the first to the last, the last left out.
stepsBetween ∷ Units → Units → Array Units
stepsBetween first last = unfoldr next first
  where
  next step
    | step >= last = Nothing
    | otherwise = Just (withNext step)
  withNext step = Tuple step (step <> fromInt 1)

looked ∷ ∀ a. Table a → Units → Maybe a
looked table step = snd <$> Array.find (isAt <<< fst) table
  where
  isAt listed = fromInt listed == step

-- | A fragment that draws nothing, its one junction at the step.
atStep ∷ Units → Fragment
atStep step = unconnected
  { bounds: boxOf origin origin
  , anchors:
      { left: origin
      , right: origin
      , attachments: []
      , marked: { first: origin, last: origin }
      }
  , primitives: []
  , shapes: []
  , extent: noExtent
  , junctions: [ step ]
  , crossings: []
  }
  where
  origin = Point { x: fromInt 0, y: fromInt 0 }
