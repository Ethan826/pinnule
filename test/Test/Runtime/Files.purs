-- | Reading a real file (T04 round 4, F16): a failure says whether
-- | nothing is at the path or something is that cannot be read, so the
-- | command can tell an unknown font from an unreadable metrics file.
module Test.Runtime.Files (filesSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either, either)
import Data.Maybe (fromMaybe)
import Data.String (Pattern(..), split)
import Effect.Class (liftEffect)
import Runtime.Files (ReadFailure(..), readBytes, readText)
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
  it "calls a directory's bytes unreadable, with Node's message"
    $ deferred \_ → do
        read ← liftEffect (readBytes "test")
        kindOf read `shouldEqual` "unreadable: EISDIR"
  where
  summary bytes = show (Array.take 4 bytes) <> ", "
    <> show (Array.length bytes)
    <> " bytes"

-- | Which failure, and the code that starts its message; or `read`.
kindOf ∷ ∀ a. Either ReadFailure a → String
kindOf = either failureKind (const "read")

failureKind ∷ ReadFailure → String
failureKind failure = case failure of
  Missing reason → labelled "missing" reason
  Unreadable reason → labelled "unreadable" reason

-- | The label, then the text before the message's first colon: Node's
-- | error code.
labelled ∷ String → String → String
labelled label reason = label <> ": " <> code
  where
  code = fromMaybe reason (Array.head (split (Pattern ":") reason))
