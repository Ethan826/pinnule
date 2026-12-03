-- | The command line on an analysis of format 1 (P2-T01 ruling 5): both
-- | `check` and `render` refuse it with exit 1 and one message at the
-- | document's root, saying how to write format 2. Any other format but 2
-- | is refused the same way, naming its value (round 2, F2).
module Test.Program.FormatVersion (formatVersionSpec) where

import Prelude

import Data.Foldable (for_)
import Data.Map as Map
import Data.Tuple (Tuple(..), fst)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Program.Command (Outcome)
import Test.Program.Memory (Disk, memoryCapabilities)
import Test.Program.Running (runOnDisk)
import Test.Spec (Spec, it)
import Test.Spec.Assertions (shouldEqual)

formatVersionSpec ∷ Spec Unit
formatVersionSpec =
  it "refuses a format 1 or unknown analysis once, at the root" do
    metrics ← liftEffect
      (readTextFile UTF8 "assets/fonts/eb-garamond/metrics.json")
    let
      disk = Map.fromFoldable
        [ Tuple "old.json" formatOneDocument
        , Tuple "fonts/eb-garamond/metrics.json" metrics
        ]
    outcomeOf disk [ "check", "old.json" ] `shouldEqual` formatOneRefused
    outcomeOf disk [ "render", "old.json" ] `shouldEqual` formatOneRefused
    for_ unknownFormats \(Tuple written found) → do
      let
        withDocument = Map.insert "other.json" (invalidWithFormat written)
          disk
      outcomeOf withDocument [ "check", "other.json" ]
        `shouldEqual` unknownRefused found

-- | Each format value neither 1 nor 2, as written and as the message
-- | quotes it (P2-T01, round 2, F2).
unknownFormats ∷ Array (Tuple String String)
unknownFormats =
  [ Tuple "3" "3", Tuple "\"2\"" "\"2\"", Tuple "null" "null" ]

-- | A document whose body has failures of its own, none of them reported.
invalidWithFormat ∷ String → String
invalidWithFormat written = """{ "format": """ <> written
  <> """, "sentence": 5, "alternatives": [], "extra": 1 }"""

unknownRefused ∷ String → Outcome
unknownRefused found =
  { stdout: ""
  , stderr: "document: format " <> found <> " is not known; write"
      <> " \"format\": 2 (see skills/pinnule-analysis/format.md)\n"
  , exit: 1
  }

-- | "Love conquers." as T04 ruling 1 wrote it.
formatOneDocument ∷ String
formatOneDocument =
  """{ "sentence": "Love conquers.", "alternatives": [ { "subject": """
    <> """{ "head": { "word": "Love", "category": "noun" }, """
    <> """"modifiers": [] }, "predicate": { "verb": ["conquers"], """
    <> """"modifiers": [], "directObject": null } } ] }"""

formatOneRefused ∷ Outcome
formatOneRefused =
  { stdout: ""
  , stderr: "document: format 1 is no longer read; write \"format\": 2"
      <> " (see skills/pinnule-analysis/format.md)\n"
  , exit: 1
  }

outcomeOf ∷ Disk → Array String → Outcome
outcomeOf disk arguments =
  fst (runOnDisk memoryCapabilities disk arguments)
