-- | Scratch copies for the skill-run report's tests (P2-T08 ruling 5),
-- | under `.build/skill-report-tests/`: a fresh root per case, runs and
-- | reports written into it, and what is left there afterward.
module Test.Program.SkillReportScratch
  ( Aftermath
  , committedDate
  , goodDate
  , badDate
  , staleText
  , withGoodRun
  , withBadRun
  , writtenOn
  , refused
  , refusal
  , reportOf
  , fresh
  , writeRun
  , writeReport
  , readReport
  , reportBytes
  , writeReportBytes
  , isThere
  , linked
  , unreadable
  , withCommittedRun
  , copied
  ) where

import Prelude

import Data.Array as Array
import Data.Either (either)
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Buffer (fromArray, toArray)
import Node.Encoding (Encoding(..))
import Node.FS (SymlinkType(..))
import Node.FS.Perms (all, mkPerms, none)
import Node.FS.Sync
  ( chmod
  , exists
  , mkdir'
  , readFile
  , readTextFile
  , rm'
  , symlink
  , writeFile
  , writeTextFile
  )
import Program.SkillReport (Written, readRuns, writeReports)
import Program.SkillReport.Disk (liveDisk)
import Program.SkillRun (Entry(..), Run)
import Test.Program.SkillRunFixtures (smallRun)
import Test.Spec.Assertions (fail)

scratch ∷ String
scratch = ".build/skill-report-tests"

-- | The committed run that the copies hold.
committedDate ∷ String
committedDate = "2026-12-05"

-- | The good run's date; the bad run is the fixtures' own, of
-- | 2026-12-06, so `at` names its paths.
goodDate ∷ String
goodDate = "2026-12-01"

badDate ∷ String
badDate = "2026-12-06"

-- | The good run's report before the writer runs.
staleText ∷ String
staleText = "stale\n"

-- | What the writer left: its result, the good run's report, and
-- | whether the bad run's report is there.
type Aftermath =
  { written ∷ Written, kept ∷ String, badReport ∷ Boolean }

reportOf ∷ String → String
reportOf date = "docs/corpus/skill-runs/" <> date <> ".md"

-- | An empty scratch root for the case. A case makes only files
-- | unreadable, never a directory, so the root can always be removed.
fresh ∷ String → Effect String
fresh name = do
  rm' root { force: true, recursive: true, maxRetries: 0, retryDelay: 0 }
  mkdir' root { recursive: true, mode: mkPerms all all all }
  pure root
  where
  root = scratch <> "/" <> name

-- | The entries written under the directory.
writeEntries ∷ String → Array Entry → Effect Unit
writeEntries directory entries = do
  mkdir' directory { recursive: true, mode: mkPerms all all all }
  for_ entries writeEntry
  where
  writeEntry entry = case entry of
    File name text → writeTextFile UTF8 (inside name) text
    Directory name children → writeEntries (inside name) children
    Unread _ _ → pure unit
  inside name = directory <> "/" <> name

-- | The run written into the root's run directories.
writeRun ∷ String → Run → Effect Unit
writeRun root run =
  writeEntries (root <> "/test/fixtures/skill-runs/" <> run.date) run.entries

writeReport ∷ String → String → String → Effect Unit
writeReport root date text = do
  mkdir' (root <> "/docs/corpus/skill-runs")
    { recursive: true, mode: mkPerms all all all }
  writeTextFile UTF8 (root <> "/" <> reportOf date) text

readReport ∷ String → String → Effect String
readReport root date = readTextFile UTF8 (root <> "/" <> reportOf date)

-- | The report's bytes, each an octet.
reportBytes ∷ String → String → Effect (Array Int)
reportBytes root date = readFile (root <> "/" <> reportOf date) >>= toArray

writeReportBytes ∷ String → String → Array Int → Effect Unit
writeReportBytes root date bytes =
  fromArray bytes >>= writeFile (root <> "/" <> reportOf date)

-- | Whether anything is at the path under the root.
isThere ∷ String → String → Effect Boolean
isThere root path = exists (root <> "/" <> path)

-- | A symbolic link at the path under the root, to the target as given.
linked ∷ String → String → String → Effect Unit
linked root path target = symlink target (root <> "/" <> path) FileLink

-- | The file at the path under the root, made unreadable to its owner.
unreadable ∷ String → String → Effect Unit
unreadable root path = chmod (root <> "/" <> path) (mkPerms none none none)

-- | A fresh root with the good run, its report stale.
withGoodRun ∷ String → Effect String
withGoodRun name = do
  root ← fresh name
  writeRun root (smallRun goodDate)
  writeReport root goodDate staleText
  pure root

-- | A fresh root with the good run, its report stale, and the bad run.
withBadRun ∷ String → Run → Effect String
withBadRun name bad = do
  root ← withGoodRun name
  writeRun root bad
  pure root

-- | Nothing written: exit 1 and exactly the errors, in order.
refused ∷ Array String → Written
refused errors = { exit: 1, stdout: [], stderr: errors }

-- | The writer run on the root, and what it left.
writtenOn ∷ String → Effect Aftermath
writtenOn root = do
  written ← writeReports liveDisk root
  kept ← readReport root goodDate
  badReport ← isThere root (reportOf badDate)
  pure { written, kept, badReport }

-- | A refusal naming exactly the errors, in order.
refusal ∷ Array String → Aftermath
refusal errors =
  { written: refused errors
  , kept: staleText
  , badReport: false
  }

-- | A scratch root holding a copy of the committed run.
withCommittedRun ∷ String → Aff String
withCommittedRun name = do
  runs ← liftEffect (readRuns liveDisk ".")
  case either (const Nothing) (Array.find isCommitted) runs of
    Just run → liftEffect (copied name run)
    Nothing → missingRun
  where
  isCommitted run = run.date == committedDate
  missingRun = fail "no committed run to copy" $> ""

-- | A fresh scratch root of the name holding the run.
copied ∷ String → Run → Effect String
copied name run = do
  root ← fresh name
  writeRun root run
  pure root
