-- | The 2026-12-05 skill run against its expected outcomes (P2-T08,
-- | "Before the session"): every record gives exactly its expected group,
-- | outcome and differences in order, and the records and the expected
-- | file match one to one.
module Test.Program.SkillRunRecords (skillRunRecordsSpec) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Tuple (Tuple(..), fst)
import Effect.Class (liftEffect)
import Format.Json
  ( Decoder
  , arrayOf
  , decodeText
  , entriesOf
  , field
  , objectOf
  , optionalField
  , string
  )
import Format.SkillRun (groupName)
import Program.SkillReport (readRuns)
import Program.SkillReport.Disk (liveDisk)
import Program.SkillRun (ReplyRecord, Verdict(..), checkedRun)
import Program.SkillRunReport (outcomeName)
import Runtime.Files (readText)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (fail, shouldEqual)

type Expected = { group ∷ String, outcome ∷ String, differences ∷ Array String }

runDate ∷ String
runDate = "2026-12-05"

expectedPath ∷ String
expectedPath = "test/fixtures/skill-runs/expected/" <> runDate <> ".json"

-- | The run's records: two models, 41 sentences each.
recordCount ∷ Int
recordCount = 82

-- | The expected file's records, built when a test runs, not at load.
expectedDecoder ∷ Unit → Decoder (Array (Tuple String Expected))
expectedDecoder _ = entriesOf "a record" Just
  (objectOf [ "group", "outcome", "differences" ] fieldsOf)
  where
  fieldsOf fields = ado
    group ← field "group" string fields
    outcome ← field "outcome" string fields
    differences ← optionalField "differences" (arrayOf string) fields
    in { group, outcome, differences: fromMaybe [] differences }

actualOf ∷ ReplyRecord → Tuple String Expected
actualOf record = Tuple (record.model <> "/" <> record.id)
  { group: groupName record.group
  , outcome: outcomeName record.verdict
  , differences: differencesOf record.verdict
  }

differencesOf ∷ Verdict → Array String
differencesOf verdict = case verdict of
  Differs paths → NonEmptyArray.toArray paths
  _ → []

skillRunRecordsSpec ∷ Spec Unit
skillRunRecordsSpec = describe "the 2026-12-05 skill run" do
  it "gives every record its expected group, outcome and differences"
    $ deferred \_ → do
        expectedText ← liftEffect (readText expectedPath)
        runs ← liftEffect (readRuns liveDisk ".")
        case expectedText, runs of
          Right text, Right found → compareWith text found
          _, _ → fail "the run or its expected outcomes could not be read"
  where
  compareWith text found =
    case decodeText (expectedDecoder unit) text, run found of
      Right expected, Just (Right records) → do
        let actual = map actualOf records.records
        Array.length actual `shouldEqual` recordCount
        map fst (Array.filter isH08 actual)
          `shouldEqual` [ "claude-sonnet-5-5/H08" ]
        Array.sortWith fst actual `shouldEqual` Array.sortWith fst expected
      expected, checked → fail (notCompared expected checked)
  notCompared expected checked = "not compared: "
    <> show (map (const unit) expected)
    <> ", "
    <> show (map (map (const unit)) checked)
  run found = checkedRun <$> Array.find isDated found
  isDated candidate = candidate.date == runDate
  isH08 (Tuple key value) = key == "claude-sonnet-5-5/H08"
    && value.outcome == "differs"
