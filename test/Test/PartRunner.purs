-- | How Test.Main runs a spec (CI-1): the whole of a tier, or one part of
-- | the slow tier. `runSlowPart` takes the spec it runs, so that a test
-- | can run it on a small spec of its own (CI-1 review, F2). It reads the
-- | list of slow tests and writes the names of the tests that ran and
-- | passed under the current directory, and ends the process: status 2 for
-- | a value, a list or a spec it refuses, before any test runs; 1 if a
-- | test failed or was pending; 0 if not.
module Test.PartRunner
  ( refuse
  , runChosen
  , runSlowPart
  , writeNames
  ) where

import Prelude

import Data.Either (either)
import Data.Foldable (foldMap, traverse_)
import Data.Maybe (isNothing, maybe)
import Effect (Effect)
import Effect.Aff (Aff, launchAff_)
import Effect.Class (liftEffect)
import Effect.Ref as Ref
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (exists, mkdir', readTextFile, writeTextFile)
import Node.Process (exit')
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
import Test.Timing (Measured, Results, describeTimings, timed, timingReport)

-- | Where each run writes the names of the tests it ran.
namesDirectory ∷ String
namesDirectory = ".build/tests"

-- | The status for a run refused before any test runs.
refusedStatus ∷ Int
refusedStatus = 2

-- | Runs the part of the spec that the value names, once the value, the
-- | list and the spec allow it.
runSlowPart ∷ Spec Unit → String → Effect Unit
runSlowPart spec value =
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

-- | Writes the names a run gives to `.build/tests/<tier>.txt`.
writeNames ∷ String → String → Effect Unit
writeNames tier names = do
  mkdir' namesDirectory { recursive: true, mode: mkPerms all all all }
  writeTextFile UTF8 (namesDirectory <> "/" <> tier <> ".txt") names

-- | Prints the message and exits with the status of a refused run.
refuse ∷ String → Effect Unit
refuse message = do
  write message
  exit' refusedStatus

noListMessage ∷ String
noListMessage = "There is no list of slow tests at " <> listPath <> ".\n"

-- | In the words of scripts/build.mjs, which refuses the same values.
partMessage ∷ String → String
partMessage value = "Set PINNULE_TEST_PART to 1, 2, 3 or 4, or unset it "
  <> "to run the whole slow tier; it is "
  <> show value
  <> ".\n"
