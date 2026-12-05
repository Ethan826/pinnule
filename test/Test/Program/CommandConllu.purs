-- | The command line on CoNLL-U (P2-T06 ruling 4, P2-T06b ruling 5),
-- | through `Program.Command.run` with in-memory capabilities: a `.conllu`
-- | file or `--from conllu` goes through the bridge, `--from json`
-- | overrides the suffix, `-` reads standard input and needs `--from`, a
-- | coordination (C11) checks, and a decoding or mapping failure exits 1
-- | with its message (a compound sentence, N06).
module Test.Program.CommandConllu (commandConlluSpec) where

import Prelude

import Data.Array as Array
import Data.Map as Map
import Data.Maybe (fromMaybe)
import Data.String (Pattern(..), contains, split)
import Data.Tuple (Tuple(..), fst)
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Program.Command (Outcome)
import Test.AnalysisJson (loveConquersJson)
import Test.Conllu.Files (captureFile, writtenFile)
import Test.FontDisk (garamondFiles)
import Test.Program.Memory (Disk, memoryCapabilities, standardInput)
import Test.Program.Running (runOnDisk)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

commandConlluSpec ∷ Spec Unit
commandConlluSpec = describe "Program.Command, CoNLL-U" do
  it "renders a .conllu file through the bridge" do
    disk ← diskWithCapture "C01"
    let outcome = outcomeOf disk [ "render", "C01.conllu" ]
    outcome.exit `shouldEqual` 0
    contains (Pattern "<svg") outcome.stdout `shouldEqual` true
  it "renders standard input with --from conllu as it renders the file" do
    disk ← diskWithCapture "C01"
    outcomeOf disk [ "render", "-", "--from", "conllu" ]
      `shouldEqual` outcomeOf disk [ "render", "C01.conllu" ]
  it "checks standard input with --from json" do
    disk ← diskWith [ Tuple standardInput loveConquersJson ]
    (outcomeOf disk [ "check", "-", "--from", "json" ]).exit `shouldEqual` 0
  it "refuses - without --from as a usage error" do
    disk ← diskWithCapture "C01"
    let outcome = outcomeOf disk [ "render", "-" ]
    outcome.exit `shouldEqual` 2
    firstLine outcome `shouldEqual` "- needs --from conllu or --from json"
  it "refuses a --from that names no format as a usage error" do
    disk ← diskWithCapture "C01"
    let outcome = outcomeOf disk [ "check", "C01.conllu", "--from", "xml" ]
    outcome.exit `shouldEqual` 2
    firstLine outcome `shouldEqual` "unknown format \"xml\" for --from"
  it "reads a .conllu file as JSON with --from json" do
    disk ← diskWith [ Tuple "love.conllu" loveConquersJson ]
    (outcomeOf disk [ "check", "love.conllu", "--from", "json" ]).exit
      `shouldEqual` 0
    (outcomeOf disk [ "check", "love.conllu" ]).exit `shouldEqual` 1
  it "checks a coordination" do
    disk ← diskWithCapture "C11"
    outcomeOf disk [ "check", "C11.conllu" ] `shouldEqual`
      { stdout: "", stderr: "", exit: 0 }
  it "exits 1 for a refused capture, with the refusal on stderr" do
    disk ← diskWithCapture "N06"
    outcomeOf disk [ "check", "N06.conllu" ] `shouldEqual`
      { stdout: ""
      , stderr: "compound-sentence at 7: \"sang\" is a conjunct verb with "
          <> "a subject of its own, so a compound sentence: a second "
          <> "clause, Phase 3\n"
      , exit: 1
      }
  it "exits 1 for text that does not decode, naming line and field" do
    text ← readText (writtenFile "fail-self-head")
    disk ← diskWith [ Tuple "bad.conllu" text ]
    outcomeOf disk [ "check", "bad.conllu" ] `shouldEqual`
      { stdout: ""
      , stderr: "line 2, HEAD: a word is its own head\n"
      , exit: 1
      }

outcomeOf ∷ Disk → Array String → Outcome
outcomeOf disk arguments =
  fst (runOnDisk memoryCapabilities disk arguments)

-- | The capture as `<id>.conllu` and as standard input, with the fonts.
diskWithCapture ∷ String → Aff Disk
diskWithCapture id = do
  text ← readText (captureFile id)
  diskWith [ Tuple (id <> ".conllu") text, Tuple standardInput text ]

diskWith ∷ Array (Tuple String String) → Aff Disk
diskWith files = do
  fonts ← garamondFiles "eb-garamond"
  pure (Map.fromFoldable (files <> fonts))

readText ∷ String → Aff String
readText file = liftEffect (readTextFile UTF8 file)

firstLine ∷ Outcome → String
firstLine outcome =
  fromMaybe "" (Array.head (split (Pattern "\n") outcome.stderr))
