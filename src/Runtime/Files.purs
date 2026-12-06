-- | Reading and writing text files on the real file system (T04 ruling 6),
-- | renaming and removing one (P2-T08 review 2, F1), and listing a
-- | directory with each entry's own kind, a symbolic link never followed
-- | (P2-T08 review 1, F4), each failure returned as its message rather
-- | than thrown.
module Runtime.Files
  ( ReadFailure(..)
  , EntryKind(..)
  , Listed
  , failureReason
  , readText
  , readBytes
  , writeText
  , renameFile
  , removeFile
  , listDirectory
  , entryKind
  ) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either(..), either)
import Data.Traversable (traverse)
import Effect (Effect)
import Effect.Exception (Error, message, try)
import Node.Buffer (toArray)
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms, read)
import Node.FS.Stats (Stats, isDirectory, isFile, isSymbolicLink)
import Node.FS.Sync
  ( exists
  , lstat
  , mkdir'
  , readFile
  , readTextFile
  , readdir
  , rename
  , rm'
  , writeTextFile
  )
import Node.Path (concat, dirname)

-- | What a directory's entry is, as its own status gives it: a symbolic
-- | link is one, whatever it points to (P2-T08 review 1, F4), and a
-- | socket, a pipe or a device is special.
data EntryKind = RegularFile | Folder | SymbolicLink | Special

derive instance Eq EntryKind

instance Show EntryKind where
  show kind = case kind of
    RegularFile → "RegularFile"
    Folder → "Folder"
    SymbolicLink → "SymbolicLink"
    Special → "Special"

-- | A directory's entry: its name and its kind.
type Listed = { name ∷ String, kind ∷ EntryKind }

-- | Why a file could not be read, with the system's message: nothing is
-- | at the path, or something is and cannot be read as text (T04 round 4,
-- | F16), so a caller can tell a name that names nothing from a file it
-- | is not allowed to read.
data ReadFailure = Missing String | Unreadable String

-- | The system's message, whichever the failure.
failureReason ∷ ReadFailure → String
failureReason failure = case failure of
  Missing reason → reason
  Unreadable reason → reason

-- | The file's text in UTF-8, or why it could not be read: missing if
-- | nothing is at the path once the read has failed, unreadable otherwise.
readText ∷ String → Effect (Either ReadFailure String)
readText path = try (readTextFile UTF8 path) >>= either failed succeeded
  where
  failed error = Left <<< failureOf error <$> exists path
  succeeded text = pure (Right text)

-- | The file's bytes, each an octet from 0 to 255, or why they could not
-- | be read, as `readText` tells the failures apart.
readBytes ∷ String → Effect (Either ReadFailure (Array Int))
readBytes path = try (readFile path >>= toArray) >>= either failed succeeded
  where
  failed error = Left <<< failureOf error <$> exists path
  succeeded bytes = pure (Right bytes)

-- | Writes the text in UTF-8, making the file's directory first if it is
-- | missing, or returns why it could not.
writeText ∷ String → String → Effect (Either String Unit)
writeText path text = lmap message <$> try do
  mkdir' (dirname path) { recursive: true, mode: directoryPermissions }
  writeTextFile UTF8 path text
  where
  directoryPermissions = mkPerms all read read

-- | Renames the file at the first path to the second, replacing what is
-- | there, or returns why it could not.
renameFile ∷ String → String → Effect (Either String Unit)
renameFile from to = lmap message <$> try (rename from to)

-- | Removes the file at the path, if one is there, or returns why it
-- | could not.
removeFile ∷ String → Effect (Either String Unit)
removeFile path = lmap message <$> try (rm' path options)
  where
  options = { force: true, recursive: false, maxRetries: 0, retryDelay: 0 }

-- | A directory's entries in code-unit order of name, each with its kind
-- | as `entryKind` gives it, or why they could not be listed, as
-- | `readText` tells the failures apart.
listDirectory ∷ String → Effect (Either ReadFailure (Array Listed))
listDirectory path = try listed >>= either failed succeeded
  where
  listed = readdir path >>= traverse entryOf <<< Array.sort
  entryOf name = { name, kind: _ } <<< kindOf <$> lstat (concat [ path, name ])
  failed error = Left <<< failureOf error <$> exists path
  succeeded entries = pure (Right entries)

-- | What is at the path itself, a symbolic link never followed (P2-T08
-- | review 1, F4), or why it could not be told: missing if nothing is
-- | there.
entryKind ∷ String → Effect (Either ReadFailure EntryKind)
entryKind path = try (kindOf <$> lstat path) >>= either failed succeeded
  where
  failed error = Left <<< failureOf error <$> exists path
  succeeded kind = pure (Right kind)

-- | The kind the status gives, a symbolic link before anything else.
kindOf ∷ Stats → EntryKind
kindOf stats
  | isSymbolicLink stats = SymbolicLink
  | isFile stats = RegularFile
  | isDirectory stats = Folder
  | otherwise = Special

-- | `Unreadable` if something is at the path, `Missing` if not.
failureOf ∷ Error → Boolean → ReadFailure
failureOf error present =
  if present then Unreadable (message error) else Missing (message error)
