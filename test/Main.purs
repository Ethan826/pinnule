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
-- | Test.SlowParts. Any other value, or a part with the fast tier, is
-- | refused with status 2 before any test runs, and so is a list or a spec
-- | that the choice refuses. A part writes the tests that ran and passed
-- | to `.build/tests/slow-<part>.txt`, and fails if any test was pending.
module Test.Main (main, tierSpec) where

import Prelude

import Data.Either (either)
import Data.Foldable (foldMap, traverse_)
import Data.Maybe (Maybe(..), isNothing, maybe)
import Data.String (joinWith)
import Effect (Effect)
import Effect.Aff (Aff, launchAff_)
import Effect.Class (liftEffect)
import Effect.Ref as Ref
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (exists, mkdir', readTextFile, writeTextFile)
import Node.Process (exit', lookupEnv)
import Test.SlowParts
  ( Part
  , keepNamed
  , listPath
  , namesFile
  , partFrom
  , partLabel
  , partNames
  , pendingRefusal
  )
import Test.Spec (Spec, SpecTree)
import Test.Spec.Console (write)
import Test.Spec.Reporter (consoleReporter)
import Test.Spec.Runner (TreeFilter(..), evalSpecT)
import Test.Spec.Runner.Node (generateTestTree)
import Test.Spec.Runner.Node.Config (fromCommandLine, toSpecConfig)
import Test.Spec.Runner.Node.Persist (persistResults)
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

-- | The status for a run refused before any test runs.
refusedStatus ∷ Int
refusedStatus = 2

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
  | otherwise = slowPart run.spec value

slowPart ∷ Spec Unit → String → Effect Unit
slowPart spec value =
  maybe (refuse (partMessage value)) (listed spec) (partFrom value)

listed ∷ Spec Unit → Part → Effect Unit
listed spec part = do
  present ← exists listPath
  if present then chosenFrom spec part else refuse noListMessage

-- | Reads the list and runs the part, or refuses every fault it finds.
chosenFrom ∷ Spec Unit → Part → Effect Unit
chosenFrom spec part = readTextFile UTF8 listPath >>= choose
  where
  choose list = either refuseAll (runPart spec part) (partNames list part spec)
  refuseAll refusals = refuse (foldMap (_ <> "\n") refusals)

runPart ∷ Spec Unit → Part → Array String → Effect Unit
runPart spec part names = launchAff_ do
  record ← liftEffect (Ref.new [])
  results ← runChosen (keepNamed names) (timed record spec)
  measured ← liftEffect (Ref.read record)
  liftEffect (finishPart part results measured)

-- | Runs the spec with the command line's configuration, its trees kept by
-- | the given choice after the command line's own filter, as spec-node's
-- | runSpecAndGetResults runs it.
runChosen
  ∷ (∀ g i. Array (SpecTree g i) → Array (SpecTree g i))
  → Spec Unit
  → Aff Results
runChosen keep spec = do
  config ← fromCommandLine
  specConfig ← toSpecConfig config
  results ← generateTestTree
    (evalSpecT (chosenConfig specConfig) [ consoleReporter ] spec)
  persistResults results
  pure results
  where
  chosenConfig base = base { exit = false, filterTree = kept base.filterTree }
  kept (TreeFilter own) = TreeFilter \trees → keep (own trees)

-- | Prints the timing report, writes the test names, and exits 0 if every
-- | test passed, 1 if not.
finishWhole ∷ String → Results → Array Measured → Effect Unit
finishWhole tier results measured = do
  write (timingReport tier (describeTimings results measured))
  writeNames tier (joinWith "\n" (testNames results) <> "\n")
  exit' (if successful results then 0 else 1)

-- | Prints the timing report, writes the tests that ran and passed, and
-- | exits 0 if every test passed and none was pending, 1 if not.
finishPart ∷ Part → Results → Array Measured → Effect Unit
finishPart part results measured = do
  write (timingReport tier (describeTimings results measured))
  writeNames tier (namesFile results)
  traverse_ write pending
  exit' (if successful results && isNothing pending then 0 else 1)
  where
  tier = "slow-" <> partLabel part
  pending = pendingRefusal results

writeNames ∷ String → String → Effect Unit
writeNames tier names = do
  mkdir' namesDirectory { recursive: true, mode: mkPerms all all all }
  writeTextFile UTF8 (namesDirectory <> "/" <> tier <> ".txt") names

refuse ∷ String → Effect Unit
refuse message = do
  write message
  exit' refusedStatus

tierMessage ∷ String
tierMessage = "Set PINNULE_TEST_TIER to fast or slow, as `npm run test` "
  <> "and `npm run test:slow` do (scripts/build.mjs . test <tier>).\n"

fastPartMessage ∷ String
fastPartMessage = "PINNULE_TEST_PART names a part of the slow tier; "
  <> "unset it to run the fast tier.\n"

noListMessage ∷ String
noListMessage = "There is no list of slow tests at " <> listPath <> ".\n"

partMessage ∷ String → String
partMessage value = "Set PINNULE_TEST_PART to 1, 2, 3 or 4, or unset it "
  <> "to run the whole slow tier; it is "
  <> show value
  <> ".\n"
