-- | `npm run skill-report` and its drift test (P2-T08 ruling 5), given the
-- | file system as a capability and the repository's root. A run is a
-- | directory under `test/fixtures/skill-runs/` that holds a `run.json`
-- | (`Program.SkillReport.Runs`); each has its report at
-- | `docs/corpus/skill-runs/<date>.md` (`Program.SkillReport.Destinations`).
-- |
-- | All or nothing: the writer finds every run, reads each whole, checks
-- | it, and reads what is at every report's destination before it writes
-- | anything (review 1, F1). On any error, in any run or at any
-- | destination, it names every one and writes nothing, so a bad run
-- | leaves every report untouched. Otherwise it writes each report that
-- | is missing or stale and no other, in two phases (review 2, F1): every
-- | report to a temporary file beside it, `<date>.md.writing`; if any of
-- | those fails, every temporary file is removed and no report is
-- | touched; only then is each renamed over its destination. Its blind
-- | spot: a rename that fails after another succeeded leaves the reports
-- | renamed before it replaced, the rest renamed after it, its own
-- | temporary file in place of nothing, and the run exits 1 naming the
-- | failure; such a temporary file, or one left by a run that was
-- | stopped is named at the next run as a report of no run date. A
-- | report is current when the file's bytes are the UTF-8 of the report
-- | generated (F6). The drift check
-- | generates every report in memory, writes none, and names every error
-- | the writer would, then each report that is missing or stale.
module Program.SkillReport
  ( Written
  , readRuns
  , driftFindings
  , writeReports
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), isJust)
import Data.Traversable (traverse)
import Format.Utf8 (utf8Bytes)
import Program.SkillReport.Destinations
  ( Destinations
  , Existing(..)
  , existingAt
  , listedReports
  )
import Program.SkillReport.Disk (Disk, errorAt, errorsOf, gathered, under)
import Program.SkillReport.Runs (FoundRun, findRuns)
import Program.SkillRun (Run, RunRecords, checkedRun)
import Program.SkillRunReport (reportPath, reportText)

-- | What the writer did: its exit status and the lines it wrote to
-- | standard output and standard error.
type Written = { exit ∷ Int, stdout ∷ Array String, stderr ∷ Array String }

-- | A report as generated: where it goes and its text.
type Report = { path ∷ String, text ∷ String }

-- | A run's report as generated, and what is at its destination.
type Planned = { report ∷ Report, existing ∷ Existing }

-- | Every error found, in runs and at destinations, and the report of
-- | each run that has none.
type Survey = { errors ∷ Array String, planned ∷ Array Planned }

-- | Every run under the root, each with its whole directory read, in
-- | code-unit order of date; or every error found in reading them.
readRuns
  ∷ ∀ m. Monad m ⇒ Disk m → String → m (Either (Array String) (Array Run))
readRuns disk root = (_ >>= runsOf) <$> findRuns disk root
  where
  runsOf found = gathered (map _.run found)

-- | Every error the writer would name, then each report that is missing
-- | or stale; none if every report is current.
driftFindings ∷ ∀ m. Monad m ⇒ Disk m → String → m (Array String)
driftFindings disk root = findingsOf <$> surveyed disk root
  where
  findingsOf survey = survey.errors <> Array.mapMaybe driftOf survey.planned

-- | Writes each report that is missing or stale, or, if there is any
-- | error, names each and writes nothing.
writeReports ∷ ∀ m. Monad m ⇒ Disk m → String → m Written
writeReports disk root = surveyed disk root >>= writtenFrom
  where
  writtenFrom survey
    | Array.null survey.errors = writeAll disk root (outdated survey)
    | otherwise = pure (refused survey.errors)
  outdated survey = map _.report (Array.filter isOutdated survey.planned)
  isOutdated planned = isJust (driftOf planned)

-- | Every run and every destination, read and checked; nothing written.
surveyed ∷ ∀ m. Monad m ⇒ Disk m → String → m Survey
surveyed disk root = findRuns disk root >>= either (pure <<< unlisted) found
  where
  unlisted errors = { errors, planned: [] }
  found runs = listedReports disk root (map _.date runs)
    >>= surveyOf disk root runs

-- | The survey of the runs found, against the reports directory.
surveyOf
  ∷ ∀ m
  . Monad m
  ⇒ Disk m
  → String
  → Array FoundRun
  → Either (Array String) Destinations
  → m Survey
surveyOf disk root runs destinations =
  summed <$> traverse (plannedOf disk root destinations) runs
  where
  summed plans =
    { errors: either identity _.errors destinations
        <> Array.concatMap errorsOf plans
    , planned: Array.mapMaybe (either (const Nothing) Just) plans
    }

-- | The run's report and what is at its destination; or the errors of
-- | both. Where the reports directory could not be listed, its error is
-- | the survey's and the run has no plan.
plannedOf
  ∷ ∀ m
  . Monad m
  ⇒ Disk m
  → String
  → Either (Array String) Destinations
  → FoundRun
  → m (Either (Array String) Planned)
plannedOf disk root destinations found =
  joined (found.run >>= reportOf) <$> existing
  where
  existing = either (const (pure (Left []))) existingThere destinations
  existingThere listing = existingAt disk root listing.listed found.date

-- | The report and what is at its destination, or the errors of either.
joined
  ∷ Either (Array String) Report
  → Either (Array String) Existing
  → Either (Array String) Planned
joined report existing = case report, existing of
  Right generated, Right there → Right (plan generated there)
  _, _ → Left (bothErrors report existing)

plan ∷ Report → Existing → Planned
plan report existing = { report, existing }

bothErrors
  ∷ Either (Array String) Report → Either (Array String) Existing → Array String
bothErrors report existing = errorsOf report <> errorsOf existing

-- | The run's report, or its errors.
reportOf ∷ Run → Either (Array String) Report
reportOf run = lmap NonEmptyArray.toArray (map generated (checkedRun run))
  where
  generated ∷ RunRecords → Report
  generated records =
    { path: reportPath records.date, text: reportText records }

-- | The report's finding: missing, or stale when the file's bytes are
-- | not the UTF-8 of the report; none if current.
driftOf ∷ Planned → Maybe String
driftOf { report, existing } = case existing of
  Absent → Just (errorAt report.path "missing")
  Holding bytes
    | bytes == utf8Bytes report.text → Nothing
    | otherwise → Just (errorAt report.path "stale")

-- | Writes every report in two phases (review 2, F1): each to its
-- | temporary file first; then, only if all were written, each renamed
-- | over its destination. If any could not be written, every temporary
-- | file is removed and no report is touched.
writeAll ∷ ∀ m. Monad m ⇒ Disk m → String → Array Report → m Written
writeAll disk root reports =
  traverse (staged disk root) reports >>= settled
  where
  settled results
    | Array.null (errorsIn results) = installAll disk root reports
    | otherwise = discardAll disk root reports (errorsIn results)
  errorsIn = Array.concatMap errorsOf

-- | Every temporary file renamed over its destination.
installAll ∷ ∀ m. Monad m ⇒ Disk m → String → Array Report → m Written
installAll disk root reports = installed <$> traverse (renamed disk root)
  reports

-- | Every temporary file removed, nothing touched: exit 1, the errors
-- | that stopped the writing, then any removal's.
discardAll
  ∷ ∀ m. Monad m ⇒ Disk m → String → Array Report → Array String → m Written
discardAll disk root reports errors =
  discarded <$> traverse (removed disk root) reports
  where
  discarded removals = refused (errors <> Array.concatMap errorsOf removals)

-- | Each report renamed into place: the lines naming those written, and
-- | why any could not be.
installed ∷ Array (Either (Array String) String) → Written
installed results =
  { exit: if Array.null failures then 0 else 1
  , stdout: Array.mapMaybe (either (const Nothing) Just) results
  , stderr: failures
  }
  where
  failures = Array.concatMap errorsOf results

-- | The report written to its temporary file, or why it could not be.
staged
  ∷ ∀ m. Monad m ⇒ Disk m → String → Report → m (Either (Array String) Unit)
staged disk root report = either (failedFor report) Right
  <$> disk.writeFile (under root (temporaryPath report.path)) report.text

-- | The report's temporary file renamed over its destination: the line
-- | naming it, or why it could not be.
renamed
  ∷ ∀ m. Monad m ⇒ Disk m → String → Report → m (Either (Array String) String)
renamed disk root report = either (failedFor report) wrote
  <$> disk.renameFile (under root (temporaryPath report.path))
    (under root report.path)
  where
  wrote _ = Right ("wrote " <> report.path)

-- | The report's temporary file removed, if it is there, or why it could
-- | not be.
removed
  ∷ ∀ m. Monad m ⇒ Disk m → String → Report → m (Either (Array String) Unit)
removed disk root report = either (failedFor report) Right
  <$> disk.removeFile (under root (temporaryPath report.path))

failedFor ∷ ∀ a. Report → String → Either (Array String) a
failedFor report reason = Left [ errorAt report.path reason ]

-- | Where a report is written before it is renamed into place: beside
-- | it, under a name that is no run date's report.
temporaryPath ∷ String → String
temporaryPath path = path <> ".writing"

-- | Nothing written: exit 1 and each error.
refused ∷ Array String → Written
refused errors = { exit: 1, stdout: [], stderr: errors }
