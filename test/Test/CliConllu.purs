-- | The real command on CoNLL-U, as separate processes (P2-T06 ruling 4):
-- | a capture piped to `render - --from conllu` writes the same non-empty
-- | SVG as `render <file>.conllu`; `-` without `--from` exits 2; a refused
-- | capture exits 1 with its refusal on stderr; and `--from json`
-- | overrides a `.conllu` suffix.
module Test.CliConllu (cliConlluSpec) where

import Prelude

import Data.String (Pattern(..), contains)
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Program.Command (Outcome)
import Test.AnalysisJson (loveConquersJson)
import Test.Conllu.Files (captureFile)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

type File = { name ∷ String, contents ∷ String }

foreign import runPinnuleWithInputImpl
  ∷ Array File → String → Array String → Effect Outcome

cliConlluSpec ∷ Spec Unit
cliConlluSpec = describe "bin/pinnule.mjs on CoNLL-U, end to end" do
  it "renders piped input as it renders the file, a non-empty SVG" do
    capture ← readText (captureFile "C01")
    let files = [ { name: "C01.conllu", contents: capture } ]
    piped ← run files capture [ "render", "-", "--from", "conllu" ]
    fromFile ← run files "" [ "render", "C01.conllu" ]
    piped.exit `shouldEqual` 0
    contains (Pattern "<svg") piped.stdout `shouldEqual` true
    piped `shouldEqual` fromFile
  it "exits 2 for - without --from" do
    capture ← readText (captureFile "C01")
    outcome ← run [] capture [ "render", "-" ]
    outcome.exit `shouldEqual` 2
    outcome.stdout `shouldEqual` ""
    contains (Pattern "- needs --from conllu or --from json") outcome.stderr
      `shouldEqual` true
  it "exits 1 for a refused capture, its refusal on stderr" do
    capture ← readText (captureFile "C11")
    outcome ← run [ { name: "C11.conllu", contents: capture } ] ""
      [ "render", "C11.conllu" ]
    outcome.exit `shouldEqual` 1
    contains (Pattern "coordination at 3") outcome.stderr `shouldEqual` true
  it "reads a .conllu file as JSON with --from json" do
    let files = [ { name: "love.conllu", contents: loveConquersJson } ]
    asJson ← run files "" [ "render", "love.conllu", "--from", "json" ]
    bySuffix ← run files "" [ "render", "love.conllu" ]
    asJson.exit `shouldEqual` 0
    contains (Pattern "<svg") asJson.stdout `shouldEqual` true
    bySuffix.exit `shouldEqual` 1

run ∷ Array File → String → Array String → Aff Outcome
run files input arguments =
  liftEffect (runPinnuleWithInputImpl files input arguments)

readText ∷ String → Aff String
readText file = liftEffect (readTextFile UTF8 file)
