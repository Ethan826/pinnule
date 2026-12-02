-- | Reading and writing text files on the real file system (T04 ruling 6),
-- | each failure returned as its message rather than thrown.
module Runtime.Files
  ( ReadFailure(..)
  , failureReason
  , readText
  , readBytes
  , writeText
  ) where

import Prelude

import Data.Bifunctor (lmap)
import Data.Either (Either(..), either)
import Effect (Effect)
import Effect.Exception (Error, message, try)
import Node.Buffer (toArray)
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms, read)
import Node.FS.Sync (exists, mkdir', readFile, readTextFile, writeTextFile)
import Node.Path (dirname)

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

-- | `Unreadable` if something is at the path, `Missing` if not.
failureOf ∷ Error → Boolean → ReadFailure
failureOf error present =
  if present then Unreadable (message error) else Missing (message error)
