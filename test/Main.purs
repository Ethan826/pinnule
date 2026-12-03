-- | Runs one tier of the specs (P2-T04e ruling 1): the one the environment
-- | variable PINNULE_TEST_TIER names, `fast` or `slow`, which
-- | `scripts/build.mjs . test <tier>` sets. `tierSpec` gives each tier
-- | name's spec, and scripts/tiers.mjs reads it to check what each tier
-- | runs. After the run it prints how long each top-level describe took,
-- | slowest first (ruling 3), and writes the name of every test it ran to
-- | `.build/tests/<tier>.txt`.
module Test.Main (main, tierSpec) where

import Prelude

import Data.Maybe (Maybe(..), maybe)
import Data.String (joinWith)
import Effect (Effect)
import Effect.Aff (launchAff_)
import Effect.Class (liftEffect)
import Effect.Ref as Ref
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (mkdir', writeTextFile)
import Node.Process (exit', lookupEnv)
import Test.Spec (Spec)
import Test.Spec.Console (write)
import Test.Spec.Reporter (consoleReporter)
import Test.Spec.Runner.Node (runSpecAndGetResults)
import Test.Spec.Runner.Node.Config (fromCommandLine)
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

-- | Where each tier writes the names of the tests it ran.
namesDirectory ∷ String
namesDirectory = ".build/tests"

-- | The status for a run with no tier, or one this module does not know.
unknownTierStatus ∷ Int
unknownTierStatus = 2

-- | Runs the tier the environment names.
main ∷ Effect Unit
main = lookupEnv "PINNULE_TEST_TIER" >>= maybe refuse chosen
  where
  chosen tier = maybe refuse (launchAff_ <<< run tier) (tierSpec tier)
  run tier spec = do
    config ← fromCommandLine
    record ← liftEffect (Ref.new [])
    results ← runSpecAndGetResults config [ consoleReporter ]
      (timed record spec)
    measured ← liftEffect (Ref.read record)
    liftEffect (finish tier results measured)

-- | The spec a tier name runs, if it names a tier.
tierSpec ∷ String → Maybe (Spec Unit)
tierSpec "fast" = Just fastSpec
tierSpec "slow" = Just slowSpec
tierSpec _ = Nothing

-- | Prints the timing report, writes the test names, and exits 0 if every
-- | test passed, 1 if not.
finish ∷ String → Results → Array Measured → Effect Unit
finish tier results measured = do
  write (timingReport tier (describeTimings results measured))
  mkdir' namesDirectory { recursive: true, mode: mkPerms all all all }
  writeTextFile UTF8 (namesDirectory <> "/" <> tier <> ".txt") names
  exit' (if successful results then 0 else 1)
  where
  names = joinWith "\n" (testNames results) <> "\n"

refuse ∷ Effect Unit
refuse = do
  write "Set PINNULE_TEST_TIER to fast or slow, as `npm run test` and "
  write "`npm run test:slow` do (scripts/build.mjs . test <tier>).\n"
  exit' unknownTierStatus
