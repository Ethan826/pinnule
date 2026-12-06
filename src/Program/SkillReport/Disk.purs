-- | The file system as the skill-run report needs it (P2-T08 ruling 5),
-- | a capability given as a record, and a directory read whole through
-- | it into entries, every path that could not be read named with its
-- | system's message. Kinds come from each entry's own status, so a
-- | symbolic link is never followed: one anywhere in a run is an error
-- | at its path (P2-T08 review 1, F4), as is a socket, a pipe or a
-- | device. Paths are from the repository's root, under the root given.
module Program.SkillReport.Disk
  ( Disk
  , liveDisk
  , listedFolder
  , readEntries
  , fileProblem
  , folderProblem
  , linkProblem
  , failedAt
  , refusedAt
  , failureLine
  , errorAt
  , gathered
  , errorsOf
  , under
  ) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..), maybe)
import Data.Traversable (traverse)
import Effect (Effect)
import Program.SkillRun (Entry(..))
import Runtime.Files
  ( EntryKind(..)
  , Listed
  , ReadFailure(..)
  , entryKind
  , failureReason
  , listDirectory
  , readBytes
  , readText
  , removeFile
  , renameFile
  , writeText
  )

-- | Listing a directory, telling what is at a path without following a
-- | link, reading a file as text or as bytes, writing one, renaming one
-- | over another and removing one, each failure a value.
type Disk m =
  { listDirectory ∷ String → m (Either ReadFailure (Array Listed))
  , entryKind ∷ String → m (Either ReadFailure EntryKind)
  , readFile ∷ String → m (Either ReadFailure String)
  , readBytes ∷ String → m (Either ReadFailure (Array Int))
  , writeFile ∷ String → String → m (Either String Unit)
  , renameFile ∷ String → String → m (Either String Unit)
  , removeFile ∷ String → m (Either String Unit)
  }

linkProblem ∷ String
linkProblem = "a symbolic link, which is never followed"

specialProblem ∷ String
specialProblem = "neither a regular file nor a directory"

-- | The real file system.
liveDisk ∷ Disk Effect
liveDisk =
  { listDirectory
  , entryKind
  , readFile: readText
  , readBytes
  , writeFile: writeText
  , renameFile
  , removeFile
  }

-- | The entries of the directory at the path, if one is there; nothing
-- | if nothing is; or why it is not a directory or could not be listed.
listedFolder
  ∷ ∀ m
  . Monad m
  ⇒ Disk m
  → String
  → String
  → m (Either (Array String) (Maybe (Array Listed)))
listedFolder disk root path = disk.entryKind (under root path) >>= listedAs
  where
  listedAs found = case found of
    Left (Missing _) → pure (Right Nothing)
    Left failure → pure (failedAt path failure)
    Right kind → listedIf kind
  listedIf kind = maybe listing (pure <<< refusedAt path) (folderProblem kind)
  listing = either (failedAt path) (Right <<< Just) <$> disk.listDirectory
    (under root path)

-- | The listed entries of the directory at the path, each file read and
-- | each directory read in turn. An entry that could not be read, or is
-- | neither a regular file nor a directory, is kept with its error, and
-- | the rest are read all the same (P2-T08 review 2, F2).
readEntries
  ∷ ∀ m
  . Monad m
  ⇒ Disk m
  → String
  → String
  → Array Listed
  → m (Array Entry)
readEntries disk root path listed = traverse entryOf listed
  where
  entryOf entry
    | entry.kind == Folder = directoryEntry entry
    | otherwise = regularEntry entry
  regularEntry entry = maybe (fileEntry entry)
    (pure <<< unreadAt entry <<< errorAt (inside entry))
    (fileProblem entry.kind)
  directoryEntry entry = disk.listDirectory (under root (inside entry))
    >>= either (pure <<< failedEntry entry) (childrenOf entry)
  childrenOf entry children = Directory entry.name
    <$> readEntries disk root (inside entry) children
  fileEntry entry = either (failedEntry entry) (File entry.name)
    <$> disk.readFile (under root (inside entry))
  failedEntry entry failure =
    unreadAt entry (failureLine (inside entry) failure)
  unreadAt entry = Unread entry.name
  inside entry = path <> "/" <> entry.name

-- | Why an entry of the kind is not the regular file wanted there; none
-- | if it is one.
fileProblem ∷ EntryKind → Maybe String
fileProblem kind = case kind of
  RegularFile → Nothing
  Folder → Just "expected a file, found a directory"
  SymbolicLink → Just linkProblem
  Special → Just specialProblem

-- | Why an entry of the kind is not the directory wanted there; none if
-- | it is one.
folderProblem ∷ EntryKind → Maybe String
folderProblem kind = case kind of
  RegularFile → Just "expected a directory, found a file"
  Folder → Nothing
  SymbolicLink → Just linkProblem
  Special → Just specialProblem

-- | The problem at the path, as the only error.
refusedAt ∷ ∀ a. String → String → Either (Array String) a
refusedAt path problem = Left [ errorAt path problem ]

-- | The path and its system's message, as the only error.
failedAt ∷ ∀ a. String → ReadFailure → Either (Array String) a
failedAt path failure = Left [ failureLine path failure ]

-- | The path and its system's message.
failureLine ∷ String → ReadFailure → String
failureLine path failure = errorAt path (failureReason failure)

-- | The problem, named by its path.
errorAt ∷ String → String → String
errorAt path problem = path <> ": " <> problem

-- | Every value, or every error of those that failed, in order.
gathered
  ∷ ∀ a. Array (Either (Array String) a) → Either (Array String) (Array a)
gathered results = case Array.concatMap errorsOf results of
  [] → Right (Array.mapMaybe valueOf results)
  errors → Left errors
  where
  valueOf = either (const Nothing) Just

-- | The errors of a result; none if it holds a value.
errorsOf ∷ ∀ a. Either (Array String) a → Array String
errorsOf = either identity (const [])

-- | The path from the repository's root, under the root given.
under ∷ String → String → String
under root path = root <> "/" <> path
