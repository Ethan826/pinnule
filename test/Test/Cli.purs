-- | The real command, once, end to end (T04 ruling 6): `node
-- | bin/pinnule.mjs render` on a fixture in a temporary directory writes
-- | the same SVG as `Program.Command.run` does with in-memory files; and
-- | Node's own message for a missing file stays on one stderr line.
module Test.Cli (cliSpec) where

import Prelude

import Data.Array as Array
import Data.Map as Map
import Data.String (Pattern(..), split)
import Data.Tuple (Tuple(..), fst)
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Program.Command (Outcome)
import Test.AnalysisJson (loveConquersJson)
import Test.Program.Memory (memoryCapabilities)
import Test.Program.Running (runOnDisk)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Test.Spec.Assertions.String (shouldContain)

foreign import runPinnuleImpl
  ∷ String → String → Array String → Effect Outcome

cliSpec ∷ Spec Unit
cliSpec = describe "bin/pinnule.mjs, end to end" do
  it "renders the fixture as Program does, from another directory" do
    inMemory ← programOutcome
    real ← liftEffect
      (runPinnuleImpl "love.json" loveConquersJson [ "render", "love.json" ])
    real `shouldEqual` inMemory
    (inMemory.exit == 0) `shouldEqual` true
  it "prints a missing file whose name holds a newline on one line" do
    real ← liftEffect
      (runPinnuleImpl "love.json" loveConquersJson [ "check", "gone\n.json" ])
    real.exit `shouldEqual` 2
    Array.length (split (Pattern "\n") real.stderr) `shouldEqual` 2
    real.stderr `shouldContain` "cannot read \"gone\\n.json\": ENOENT"
    real.stderr `shouldContain` "'gone\\n.json'\n"

-- | `run` on the same fixture with in-memory files.
programOutcome ∷ Aff Outcome
programOutcome = do
  metrics ← liftEffect
    (readTextFile UTF8 "assets/fonts/eb-garamond/metrics.json")
  pure (fst (runOnDisk memoryCapabilities (disk metrics) arguments))
  where
  arguments = [ "render", "love.json" ]
  disk metrics = Map.fromFoldable
    [ Tuple "love.json" loveConquersJson
    , Tuple "fonts/eb-garamond/metrics.json" metrics
    ]
