-- | Refused relative possessives and adverbs at the command line (P3-T02c
-- | ruling 3): each input is checked and rendered to its refusal, every
-- | failure the decoder reports (`Test.Format.AnalysisPossessiveAdverbs`
-- | pins them) on its own line, exit 1, nothing drawn and no file written.
module Test.Program.CommandPossessiveAdverbs
  ( commandPossessiveAdverbsSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (foldMap, for_)
import Data.Map as Map
import Data.Tuple (Tuple(..))
import Effect.Aff (Aff)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Test.Deferred (deferred)
import Test.FontDisk (garamondTexts, tablesAt)
import Test.Format.AnalysisOutcome (decodedAnalysis, failuresOf)
import Test.PossessiveAdverbJson as Json
import Test.Program.Memory (Disk, memoryCapabilities)
import Test.Program.Running (runOnDisk)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

commandPossessiveAdverbsSpec ∷ Spec Unit
commandPossessiveAdverbsSpec =
  describe "Program.Command, \"whose\", \"where\" and \"when\" refused" do
    it "checks and renders each refusal to its failures, drawing nothing"
      $ deferred \_ → do
          ds11 ← liftEffect (readTextFile UTF8 "docs/corpus/phase-3/DS11.json")
          for_ (inputs ds11) \text → do
            disk ← diskWith text
            Array.null (failuresOf (decodedAnalysis text)) `shouldEqual` false
            map (runOnDisk memoryCapabilities disk)
              [ [ "check", "input.json" ]
              , [ "render", "input.json", "--out-dir", "out" ]
              ]
              `shouldEqual` Array.replicate 2 (Tuple (refusalOf text) disk)
  where
  inputs ds11 =
    [ ds11
    , Json.whoseOnObject
    , Json.whereOnPart
    , Json.whereJoined
    , Json.whereOnAdverb
    , Json.possessiveWhose
    , Json.outsideWhose
    , Json.whoAndWhose
    ]

-- | What the command prints for the refused input: each failure the
-- | decoder reports, on its own line, and exit 1.
refusalOf ∷ String → { stdout ∷ String, stderr ∷ String, exit ∷ Int }
refusalOf text =
  { stdout: ""
  , stderr: foldMap lineOf (failuresOf (decodedAnalysis text))
  , exit: 1
  }
  where
  lineOf failure = failure.path <> ": expected " <> failure.expected
    <> ", found "
    <> failure.found
    <> "\n"

-- | A disk holding the input and EB Garamond's metrics.
diskWith ∷ String → Aff Disk
diskWith text = diskOf <$> garamondTexts
  where
  diskOf texts = Map.fromFoldable
    ( [ Tuple "input.json" text ] <> tablesAt texts
        "fonts/eb-garamond/metrics.json"
    )
