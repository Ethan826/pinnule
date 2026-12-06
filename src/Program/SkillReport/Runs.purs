-- | Finding the skill runs (P2-T08 ruling 5; review 1, F2 to F4), from
-- | directory listings alone. A directory under `test/fixtures/skill-runs/`
-- | is a run when its listing holds an entry named `run.json`; that entry
-- | must be a regular file, or it is an error at its path. A directory
-- | with no such entry is not a run and nothing inside it is read. A
-- | symbolic link among the run directories is an error at its path, and
-- | any other entry there is not a run. Each run keeps its own result, so
-- | the errors of every run are named together, and within a run a file
-- | that cannot be read keeps its error while the rest are read (review
-- | 2, F2).
module Program.SkillReport.Runs
  ( FoundRun
  , findRuns
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), maybe)
import Data.Traversable (traverse)
import Program.SkillReport.Disk
  ( Disk
  , failedAt
  , fileProblem
  , linkProblem
  , listedFolder
  , readEntries
  , refusedAt
  , under
  )
import Program.SkillRun (Run, runsDirectory)
import Runtime.Files (EntryKind(..), Listed)

-- | A run directory found: its date, its name, and the run read whole or
-- | every error found in reading it.
type FoundRun = { date ∷ String, run ∷ Either (Array String) Run }

manifestName ∷ String
manifestName = "run.json"

-- | Every run directory, in code-unit order of date; or why the run
-- | directories could not be listed.
findRuns
  ∷ ∀ m. Monad m ⇒ Disk m → String → m (Either (Array String) (Array FoundRun))
findRuns disk root = listedFolder disk root runsDirectory
  >>= either (pure <<< Left) (maybe (pure missing) found)
  where
  missing = refusedAt runsDirectory "missing"
  found listed = Right <<< Array.catMaybes
    <$> traverse (candidateRun disk root) listed

-- | The run the entry is, if it is one: a directory read if it holds a
-- | manifest; a symbolic link an error.
candidateRun
  ∷ ∀ m. Monad m ⇒ Disk m → String → Listed → m (Maybe FoundRun)
candidateRun disk root entry = case entry.kind of
  Folder → datedRun disk root entry.name
  SymbolicLink → linkedRun entry.name
  _ → pure Nothing

-- | A symbolic link among the run directories, as a run in error.
linkedRun ∷ ∀ m. Applicative m ⇒ String → m (Maybe FoundRun)
linkedRun name =
  pure (Just (foundAt name (refusedAt (pathOf name) linkProblem)))

-- | The directory of the date, read whole if it holds a manifest.
datedRun ∷ ∀ m. Monad m ⇒ Disk m → String → String → m (Maybe FoundRun)
datedRun disk root date = disk.listDirectory (under root path)
  >>= either (pure <<< Just <<< foundAt date <<< failedAt path) withListing
  where
  path = pathOf date
  withListing listed = maybe (pure Nothing)
    (map (Just <<< foundAt date) <<< runOf disk root date listed)
    (Array.find isManifest listed)

-- | The run, its whole directory read, if its manifest is a regular
-- | file; or the manifest's error.
runOf
  ∷ ∀ m
  . Monad m
  ⇒ Disk m
  → String
  → String
  → Array Listed
  → Listed
  → m (Either (Array String) Run)
runOf disk root date listed manifest =
  maybe reading (pure <<< refusedAt manifestPath) (fileProblem manifest.kind)
  where
  manifestPath = pathOf date <> "/" <> manifestName
  reading = Right <<< runNamed <$> readEntries disk root (pathOf date) listed
  runNamed entries = { date, entries }

foundAt ∷ String → Either (Array String) Run → FoundRun
foundAt date run = { date, run }

isManifest ∷ Listed → Boolean
isManifest entry = entry.name == manifestName

pathOf ∷ String → String
pathOf name = runsDirectory <> "/" <> name
