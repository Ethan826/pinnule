-- | The reports' side of `npm run skill-report` (P2-T08 ruling 5; review
-- | 1, F1, F4 and F6): what is at each report's destination, read before
-- | anything is written. `docs/corpus/skill-runs/` must be a directory,
-- | or be missing, which holds no report. Each of its entries that is the
-- | report of no run date is an error at its path; a symbolic link there
-- | is one whatever its name. A destination that is a directory, a link
-- | or anything but a regular file is an error at its path, and a report
-- | that is there is read as bytes, to be compared with the UTF-8 of the
-- | report generated.
module Program.SkillReport.Destinations
  ( Existing(..)
  , Destinations
  , listedReports
  , existingAt
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), fromMaybe, maybe)
import Program.SkillReport.Disk
  ( Disk
  , errorAt
  , failedAt
  , fileProblem
  , linkProblem
  , listedFolder
  , refusedAt
  , under
  )
import Program.SkillRunReport (reportPath, reportsDirectory)
import Runtime.Files (EntryKind(..), Listed)

-- | What is at a report's destination: nothing, or a file's bytes.
data Existing = Absent | Holding (Array Int)

-- | The reports directory's entries, and the errors of those that are
-- | not the report of any run date.
type Destinations = { listed ∷ Array Listed, errors ∷ Array String }

orphanProblem ∷ String
orphanProblem = "no run directory of its date"

-- | The reports directory's entries against the run dates; or why the
-- | directory could not be listed.
listedReports
  ∷ ∀ m
  . Monad m
  ⇒ Disk m
  → String
  → Array String
  → m (Either (Array String) Destinations)
listedReports disk root dates =
  map (destinationsOf dates <<< fromMaybe [])
    <$> listedFolder disk root reportsDirectory

-- | What is at the date's report's destination, read; or why it is not a
-- | regular file or could not be read.
existingAt
  ∷ ∀ m
  . Monad m
  ⇒ Disk m
  → String
  → Array Listed
  → String
  → m (Either (Array String) Existing)
existingAt disk root listed date =
  maybe (pure (Right Absent)) existing (Array.find isReport listed)
  where
  path = reportPath date
  isReport entry = entry.name == reportName date
  existing entry = maybe reading (pure <<< refusedAt path)
    (fileProblem entry.kind)
  reading = either (failedAt path) (Right <<< Holding)
    <$> disk.readBytes (under root path)

destinationsOf ∷ Array String → Array Listed → Destinations
destinationsOf dates listed =
  { listed, errors: Array.mapMaybe (entryError dates) listed }

-- | The error of an entry that is not a run date's report: a link, or a
-- | report of no run date. A date's report is `existingAt`'s to judge.
entryError ∷ Array String → Listed → Maybe String
entryError dates entry
  | Array.elem entry.name (map reportName dates) = Nothing
  | otherwise = Just (unwantedError entry)

unwantedError ∷ Listed → String
unwantedError entry = errorAt (pathOf entry) (unwantedProblem entry)

-- | Why an entry that is no run date's report is there in error.
unwantedProblem ∷ Listed → String
unwantedProblem entry
  | entry.kind == SymbolicLink = linkProblem
  | otherwise = orphanProblem

pathOf ∷ Listed → String
pathOf entry = reportsDirectory <> "/" <> entry.name

reportName ∷ String → String
reportName date = date <> ".md"
