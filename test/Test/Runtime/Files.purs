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
import Runtime.Files (ReadFailure(..), readText)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

filesSpec ∷ Spec Unit
filesSpec = describe "Runtime.Files, reading" do
  it "calls a path with nothing at it missing, with Node's message" do
    read ← liftEffect (readText "test/no-such-file.json")
    kindOf read `shouldEqual` "missing: ENOENT"
  it "calls a directory unreadable, with Node's message" do
    read ← liftEffect (readText "test")
    kindOf read `shouldEqual` "unreadable: EISDIR"
  it "reads a file's text" do
    read ← liftEffect (readText "assets/fonts/eb-garamond/source.json")
    kindOf read `shouldEqual` "read"

-- | Which failure, and the code that starts its message; or `read`.
kindOf ∷ Either ReadFailure String → String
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
