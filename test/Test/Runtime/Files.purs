-- | Reading a real file (T04 round 4, F16): a failure says whether
-- | nothing is at the path or something is that cannot be read, so the
-- | command can tell an unknown font from an unreadable metrics file.
-- | Listing a directory the test builds under `.build/`, so its entries
-- | stay fixed whatever runs the repository holds (P2-T08 review 1, F5),
-- | each with its own kind, a link never followed (F4).
module Test.Runtime.Files (filesSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Data.Maybe (fromMaybe)
import Data.String (Pattern(..), split)
import Data.Traversable (for)
import Effect (Effect)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS (SymlinkType(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (mkdir', rm', symlink, writeTextFile)
import Runtime.Files
  ( Listed
  , ReadFailure(..)
  , entryKind
  , listDirectory
  , readBytes
  , readText
  )
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

filesSpec ∷ Spec Unit
filesSpec = describe "Runtime.Files, reading" do
  it "calls a path with nothing at it missing, with Node's message"
    $ deferred \_ → do
        read ← liftEffect (readText "test/no-such-file.json")
        kindOf read `shouldEqual` "missing: ENOENT"
  it "calls a directory unreadable, with Node's message" $ deferred \_ → do
    read ← liftEffect (readText "test")
    kindOf read `shouldEqual` "unreadable: EISDIR"
  it "reads a file's text" $ deferred \_ → do
    read ← liftEffect (readText "assets/fonts/eb-garamond/source.json")
    kindOf read `shouldEqual` "read"
  it "reads a file's bytes, every one, as octets" $ deferred \_ → do
    -- The WOFF signature, "wOFF", then the file's length: 19,476 bytes
    -- (P2-T04c, "Before the session").
    read ← liftEffect (readBytes "assets/fonts/eb-garamond/embed.woff")
    either failureKind summary read `shouldEqual`
      "[119,79,70,70], 19476 bytes"
  it "calls a path with no bytes at it missing, with Node's message"
    $ deferred \_ → do
        read ← liftEffect (readBytes "test/no-such-file.woff")
        kindOf read `shouldEqual` "missing: ENOENT"
  it "lists a directory's entries by name, each with its own kind"
    $ deferred \_ → do
        listed ← liftEffect (listDirectory =<< scratchListing)
        either failureKind (show <<< map shownListed) listed `shouldEqual`
          show
            [ "a-folder Folder"
            , "b-file RegularFile"
            , "c-file-link SymbolicLink"
            , "d-folder-link SymbolicLink"
            ]
  it "calls a link a link, never what it points to" $ deferred \_ → do
    kinds ← liftEffect do
      directory ← scratchListing
      for [ "a-folder", "b-file", "c-file-link", "d-folder-link" ] \name →
        entryKind (directory <> "/" <> name)
    map (either failureKind show) kinds `shouldEqual`
      [ "Folder", "RegularFile", "SymbolicLink", "SymbolicLink" ]
  it "calls a path with nothing at it missing when telling its kind"
    $ deferred \_ → do
        kind ← liftEffect (entryKind "test/no-such-file.json")
        kindOf kind `shouldEqual` "missing: ENOENT"
  it "calls a directory that is not there missing" $ deferred \_ → do
    listed ← liftEffect (listDirectory "test/no-such-directory")
    kindOf listed `shouldEqual` "missing: ENOENT"
  it "calls a directory's bytes unreadable, with Node's message"
    $ deferred \_ → do
        read ← liftEffect (readBytes "test")
        kindOf read `shouldEqual` "unreadable: EISDIR"
  where
  summary bytes = show (Array.take 4 bytes) <> ", "
    <> show (Array.length bytes)
    <> " bytes"

-- | A fresh directory under `.build/`, built by the test so its entries
-- | stay fixed (P2-T08 review 1, F5): written in an order other than
-- | their names', a folder, a file, a link to each, then its path.
scratchListing ∷ Effect String
scratchListing = do
  rm' directory { force: true, recursive: true, maxRetries: 0, retryDelay: 0 }
  mkdir' (directory <> "/a-folder") { recursive: true, mode: open }
  symlink "a-folder" (directory <> "/d-folder-link") DirLink
  symlink "b-file" (directory <> "/c-file-link") FileLink
  writeTextFile UTF8 (directory <> "/b-file") "text"
  pure directory
  where
  directory = ".build/files-tests/listing"
  open = mkPerms all all all

shownListed ∷ Listed → String
shownListed listed = listed.name <> " " <> show listed.kind

-- | Which failure, and the code that starts its message; or `read`.
kindOf ∷ ∀ a. Either ReadFailure a → String
kindOf = either failureKind (const "read")

failureKind ∷ ReadFailure → String
failureKind failure = case failure of
  Missing reason → labeled "missing" reason
  Unreadable reason → labeled "unreadable" reason

-- | The label, then the text before the message's first colon: Node's
-- | error code.
labeled ∷ String → String → String
labeled label reason = label <> ": " <> code
  where
  code = fromMaybe reason (Array.head (split (Pattern ":") reason))
