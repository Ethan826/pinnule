-- | Runs one tier of the specs (P2-T04e ruling 1): the one the environment
-- | variable PINNULE_TEST_TIER names, `fast` or `slow`, which
-- | `scripts/build.mjs . test <tier>` sets. `tierSpec` gives each tier
-- | name's spec, and scripts/tiers.mjs reads it to check what each tier
-- | runs. After the run it prints how long each top-level describe took,
-- | slowest first (ruling 3), and writes the name of every test it ran to
-- | `.build/tests/<tier>.txt`.
-- |
-- | PINNULE_TEST_PART, `1` to `4`, runs one part of the slow tier alone
-- | (CI-1): the tests `test/fixtures/slow-tests.txt` gives it, chosen by
-- | Test.SlowParts and run by Test.PartRunner. Any other value, or a part
-- | with the fast tier, is refused with status 2 before any test runs, and
-- | so is a list or a spec that the choice refuses; scripts/build.mjs
-- | refuses the same values first, in the same words. A part writes the
-- | tests that ran and passed to `.build/tests/slow-<part>.txt`, and fails
-- | if any test was pending.
module Test.Main (main, tierSpec) where

import Prelude

import Data.Maybe (Maybe(..), maybe)
import Data.String (joinWith)
import Effect (Effect)
import Effect.Aff (launchAff_)
import Effect.Class (liftEffect)
import Effect.Ref as Ref
import Node.Process (exit', lookupEnv)
import Test.PartRunner (refuse, runChosen, runSlowPart, writeNames)
import Test.Spec (Spec)
import Test.Spec.Console (write)
import Test.Spec.Summary (successful)
import Test.Tier.Fast (fastSpec)
import Test.Tier.Slow (slowSpec)
import Test.Timing
  ( Measured
  , Results
  , describeTimings
  , testNames
  , timed
  , timingReport
  )

-- | Runs the tier the environment names, or the part of the slow tier.
main ∷ Effect Unit
main = do
  tier ← lookupEnv "PINNULE_TEST_TIER"
  part ← lookupEnv "PINNULE_TEST_PART"
  maybe (refuse tierMessage) (chosen part) (tier >>= named)
  where
  named name = map (withTier name) (tierSpec name)
  withTier name spec = { tier: name, spec }
  chosen value run = maybe (whole run) (inPart run) value

-- | The spec a tier name runs, if it names a tier.
tierSpec ∷ String → Maybe (Spec Unit)
tierSpec "fast" = Just fastSpec
tierSpec "slow" = Just slowSpec
tierSpec _ = Nothing

-- | The whole tier, every test in it.
whole ∷ { tier ∷ String, spec ∷ Spec Unit } → Effect Unit
whole run = launchAff_ do
  record ← liftEffect (Ref.new [])
  results ← runChosen identity (timed record run.spec)
  measured ← liftEffect (Ref.read record)
  liftEffect (finishWhole run.tier results measured)

-- | One part of the slow tier, once the value, the list and the spec
-- | allow it.
inPart ∷ { tier ∷ String, spec ∷ Spec Unit } → String → Effect Unit
inPart run value
  | run.tier /= "slow" = refuse fastPartMessage
  | otherwise = runSlowPart run.spec value

-- | Prints the timing report, writes the test names, and exits 0 if every
-- | test passed, 1 if not.
finishWhole ∷ String → Results → Array Measured → Effect Unit
finishWhole tier results measured = do
  write (timingReport tier (describeTimings results measured))
  writeNames tier (joinWith "\n" (testNames results) <> "\n")
  exit' (if successful results then 0 else 1)

tierMessage ∷ String
tierMessage = "Set PINNULE_TEST_TIER to fast or slow, as `npm run test` "
  <> "and `npm run test:slow` do (scripts/build.mjs . test <tier>).\n"

-- | In the words of scripts/build.mjs, which refuses the same values.
fastPartMessage ∷ String
fastPartMessage = "PINNULE_TEST_PART names a part of the slow tier; "
  <> "unset it to run the fast tier.\n"
