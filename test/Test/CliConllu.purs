-- | The real command on CoNLL-U, as separate processes (P2-T06 ruling 4,
-- | P2-T06b ruling 5): a capture piped to `render - --from conllu` writes
-- | the same non-empty SVG as `render <file>.conllu`; `-` without `--from`
-- | exits 2; a coordination (C11) draws; a compound sentence (N06) exits 1
-- | with its refusal on stderr; a capture with two readings (N08) writes
-- | two numbered SVGs, each its reading's drawing, in order; and `--from
-- | json` overrides a `.conllu` suffix.
module Test.CliConllu (cliConlluSpec) where

import Prelude

import Data.Array as Array
import Data.String (Pattern(..), contains)
import Effect (Effect)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Program.Command (Outcome)
import Test.AnalysisJson (loveConquersJson)
import Test.Conllu.Files (captureExpected, captureFile)
import Test.Program.Expected (expectedDocuments)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

type File = { name ∷ String, contents ∷ String }

foreign import runPinnuleWithInputImpl
  ∷ Array File → String → Array String → Effect Outcome

foreign import runPinnuleWritingImpl
  ∷ Array File
  → Array String
  → String
  → Effect { outcome ∷ Outcome, written ∷ Array File }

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
  it "draws a coordination" do
    outcome ← renderCapture "C11"
    outcome.exit `shouldEqual` 0
    contains (Pattern "<svg") outcome.stdout `shouldEqual` true
  it "exits 1 for a compound sentence, its refusal on stderr" do
    outcome ← renderCapture "N06"
    outcome.exit `shouldEqual` 1
    outcome.stdout `shouldEqual` ""
    contains (Pattern "compound-sentence at 7") outcome.stderr
      `shouldEqual` true
  it "writes each reading to its numbered file, in order" do
    capture ← readText (captureFile "N08")
    expected ← expectedDocuments =<< readText (captureExpected "N08")
    result ← liftEffect
      ( runPinnuleWritingImpl [ { name: "N08.conllu", contents: capture } ]
          [ "render", "N08.conllu", "--out-dir", "out" ]
          "out"
      )
    -- The two readings draw differently, so a swapped or repeated
    -- drawing fails below.
    Array.length expected `shouldEqual` 2
    (Array.index expected 0 /= Array.index expected 1) `shouldEqual` true
    result.outcome `shouldEqual` { stdout: "", stderr: "", exit: 0 }
    map _.name result.written `shouldEqual` [ "1.svg", "2.svg" ]
    map _.contents result.written `shouldEqual` expected
  it "reads a .conllu file as JSON with --from json" do
    let files = [ { name: "love.conllu", contents: loveConquersJson } ]
    asJson ← run files "" [ "render", "love.conllu", "--from", "json" ]
    bySuffix ← run files "" [ "render", "love.conllu" ]
    asJson.exit `shouldEqual` 0
    contains (Pattern "<svg") asJson.stdout `shouldEqual` true
    bySuffix.exit `shouldEqual` 1

-- | The capture rendered from its file.
renderCapture ∷ String → Aff Outcome
renderCapture id = do
  capture ← readText (captureFile id)
  run [ { name: id <> ".conllu", contents: capture } ] ""
    [ "render", id <> ".conllu" ]

run ∷ Array File → String → Array String → Aff Outcome
run files input arguments =
  liftEffect (runPinnuleWithInputImpl files input arguments)

readText ∷ String → Aff String
readText file = liftEffect (readTextFile UTF8 file)
