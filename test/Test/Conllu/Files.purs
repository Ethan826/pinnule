-- | The CoNLL-U fixtures on disk (P2-T06, P2-T06b): the captured Stanza
-- | parses and the captures with enhanced edges written by hand, each
-- | with its expected outcome under `expected/`, and the hand-written
-- | ones with theirs beside them. Each list names its fixtures, so a test
-- | can check them one to one against the directory.
module Test.Conllu.Files
  ( capturesDirectory
  , writtenDirectory
  , captureIds
  , writtenIds
  , captureFile
  , captureExpected
  , writtenFile
  , writtenExpected
  , enhancedDirectory
  , enhancedIds
  , enhancedFile
  , enhancedExpected
  , idsWithSuffix
  ) where

import Prelude

import Data.Array as Array
import Data.String (Pattern(..), stripSuffix)
import Effect (Effect)
import Node.FS.Sync (readdir)

capturesDirectory ∷ String
capturesDirectory = "test/fixtures/conllu/stanza"

writtenDirectory ∷ String
writtenDirectory = "test/fixtures/conllu/written"

enhancedDirectory ∷ String
enhancedDirectory = "test/fixtures/conllu/enhanced"

-- | Every capture with enhanced edges written by hand (P2-T06b).
enhancedIds ∷ Array String
enhancedIds = [ "E01", "E02", "E03", "E04", "E05", "E06", "E07" ]

-- | Every capture: the corpus rows and the design's named cases.
captureIds ∷ Array String
captureIds =
  [ "C01", "C02", "C03", "C04", "C05", "C06", "C07", "C08", "C09", "C10" ]
    <> [ "C11", "C12", "C13", "C14", "C15", "C16", "C17", "C18", "C19" ]
    <> [ "C20", "C21", "C22", "C23", "C24", "C25", "C26" ]
    <> [ "N01", "N02", "N03", "N04", "N05", "N06", "N07", "N08", "N09" ]
    <> [ "N10", "S01", "S02", "S03", "S04", "S05" ]

-- | Every hand-written fixture (P2-T06 ruling 5).
writtenIds ∷ Array String
writtenIds =
  [ "clearnlp"
  , "conj-appositive"
  , "conj-correlative"
  , "conj-nested"
  , "conj-phrase-mixed"
  , "conj-possessive"
  , "conj-role"
  , "conj-second-cc"
  , "conj-verb-adjective"
  , "conj-verb-subject"
  , "copula"
  , "det-poss"
  , "empty-node-blank"
  , "empty-node-form"
  , "fail-columns"
  , "fail-cycle"
  , "fail-empty-field"
  , "fail-head-not-id"
  , "fail-id-order"
  , "fail-no-root"
  , "fail-no-text"
  , "fail-range-missing"
  , "fail-range-place"
  , "fail-range-reversed"
  , "fail-self-head"
  , "fail-tab-row"
  , "fail-two-texts"
  , "fail-unreachable"
  , "flat-name"
  , "inner-apostrophe"
  , "mr-twice"
  , "normal-bom"
  , "normal-clean"
  , "normal-leading"
  , "normal-trailing"
  , "obl-tmod"
  , "punct-object"
  , "punct-untagged"
  , "punctuation"
  , "punctuation-across"
  , "range-clitic"
  , "repeated"
  , "several-roots"
  , "split-word"
  , "text-mismatch"
  , "trailing-comment"
  , "two-faults"
  , "two-sentences"
  ]

captureFile ∷ String → String
captureFile id = capturesDirectory <> "/" <> id <> ".conllu"

captureExpected ∷ String → String
captureExpected id = capturesDirectory <> "/expected/" <> id <> ".json"

writtenFile ∷ String → String
writtenFile id = writtenDirectory <> "/" <> id <> ".conllu"

writtenExpected ∷ String → String
writtenExpected id = writtenDirectory <> "/" <> id <> ".json"

enhancedFile ∷ String → String
enhancedFile id = enhancedDirectory <> "/" <> id <> ".conllu"

enhancedExpected ∷ String → String
enhancedExpected id = enhancedDirectory <> "/expected/" <> id <> ".json"

-- | The names in the directory that end in the suffix, without it, sorted.
idsWithSuffix ∷ String → String → Effect (Array String)
idsWithSuffix suffix directory =
  Array.sort
    <<< Array.mapMaybe (stripSuffix (Pattern suffix)) <$> readdir directory
