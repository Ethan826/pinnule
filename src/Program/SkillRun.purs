-- | A skill run checked and read into records (P2-T08 rulings 3 to 5):
-- | each model's reply to each sentence, read (`Format.Reply`) and
-- | compared with the sentence's reference (`Features.Compare`), with the
-- | reason the supervising session gave, if any. The run is
-- | self-contained: its `run.json` gives the models and each id's group,
-- | and its `references/` the analyses as they stood at the run, so a
-- | later revision of a reference or the skill changes no earlier run.
-- | A file that could not be read, a run that departs from its
-- | inventory, a reference that does not decode, and a reason that is
-- | malformed, names no record or explains a match are each an error
-- | naming its path, all named together where their inputs could be read
-- | (`Program.SkillRun.Checks`; review 2, F2), and the run has no
-- | records.
module Program.SkillRun
  ( Run
  , Verdict(..)
  , ReplyRecord
  , RunRecords
  , runsDirectory
  , checkedRun
  , isMatch
  , module Exports
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty (NonEmptyArray)
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Foldable (lookup)
import Data.Maybe (Maybe(..), maybe)
import Data.Tuple (Tuple(..), fst)
import Domain.Grammar (Analysis)
import Features.Compare (differences, inCodePointOrder)
import Format.Json (atField, pathText, rootPath)
import Format.Reply (readReply)
import Format.Reply as Reply
import Format.SkillRun (Group, Manifest)
import Program.Messages (decodingLines)
import Program.SkillRun.Checks
  ( Found
  , checksOf
  , foundIn
  , manifestOf
  , unmanifested
  )
import Program.SkillRun.Inventory (Entry, fileAt)
import Program.SkillRun.Inventory (Entry(..)) as Exports

-- | A run directory by its date, its name, with its entries.
type Run = { date ∷ String, entries ∷ Array Entry }

-- | What a record's reply came to (ruling 1, ruling 3).
data Verdict
  = Match
  | Differs (NonEmptyArray String)
  | NoJsonFound
  | NotJson
  | DoesNotDecode (Array String)

derive instance Eq Verdict

instance Show Verdict where
  show verdict = case verdict of
    Match → "Match"
    Differs paths → shownWith "Differs" (show paths)
    NoJsonFound → "NoJsonFound"
    NotJson → "NotJson"
    DoesNotDecode lines → shownWith "DoesNotDecode" (show lines)

-- | One model's reply to one sentence.
type ReplyRecord =
  { model ∷ String
  , id ∷ String
  , group ∷ Group
  , verdict ∷ Verdict
  , reason ∷ Maybe String
  }

-- | A run's records, per model in `run.json`'s order, each model's in
-- | code-point order of id.
type RunRecords =
  { date ∷ String, models ∷ Array String, records ∷ Array ReplyRecord }

-- | Where the run directories are, from the repository's root.
runsDirectory ∷ String
runsDirectory = "test/fixtures/skill-runs"

-- | The run's records, or every error found in it whose inputs could be
-- | read (review 2, F2): what could not be read, then `run.json`'s
-- | failures, or the inventory's departures and each reference's, then
-- | `reasons.json`'s; and once all of those are none, the reasons that
-- | name no record or explain a match.
checkedRun ∷ Run → Either (NonEmptyArray String) RunRecords
checkedRun run = either (unmanifested prefix run.entries)
  (checkedWith prefix run)
  (manifestOf prefix run.entries)
  where
  prefix = runsDirectory <> "/" <> run.date <> "/"

-- | Whether a record matches: it has an analysis and no differences.
isMatch ∷ ReplyRecord → Boolean
isMatch record = record.verdict == Match

-- | The run's records against its manifest, or every error found.
checkedWith
  ∷ String → Run → Manifest → Either (NonEmptyArray String) RunRecords
checkedWith prefix run manifest =
  case NonEmptyArray.fromArray checks.errors of
    Just errors → Left errors
    Nothing → recordsChecked prefix run.date manifest (foundIn checks)
  where
  checks = checksOf prefix manifest run.entries

-- | The records, once their reasons are each on a record that does not
-- | match; or the reasons' errors.
recordsChecked
  ∷ String
  → String
  → Manifest
  → Found
  → Either (NonEmptyArray String) RunRecords
recordsChecked prefix date manifest found =
  case NonEmptyArray.fromArray (reasonErrors prefix found.reasons records) of
    Just errors → Left errors
    Nothing → Right (explained date manifest found.reasons records)
  where
  records = recordsOf manifest found

-- | The run's records, each with its reason, if any.
explained
  ∷ String
  → Manifest
  → Array (Tuple String String)
  → Array ReplyRecord
  → RunRecords
explained date manifest reasons records =
  { date
  , models: NonEmptyArray.toArray manifest.models
  , records: map (withReason reasons) records
  }

-- | Every record, per model in order, each model's in code-point order of
-- | id.
recordsOf ∷ Manifest → Found → Array ReplyRecord
recordsOf manifest found =
  Array.concatMap modelRecords (NonEmptyArray.toArray manifest.models)
  where
  groups = NonEmptyArray.toArray manifest.groups
  ids = inCodePointOrder (map fst groups)
  modelRecords model = Array.mapMaybe (recordOf model) ids
  recordOf model sentence = ado
    group ← lookup sentence groups
    reference ← lookup sentence found.references
    reply ← fileAt [ model, sentence <> ".txt" ] found.replies
    in
      { model
      , id: sentence
      , group
      , verdict: verdictOf reference reply
      , reason: Nothing
      }

-- | What the reply came to against the reference.
verdictOf ∷ Analysis → String → Verdict
verdictOf reference reply = case readReply reply of
  Reply.NoJsonFound → NoJsonFound
  Reply.NotJson _ → NotJson
  Reply.DoesNotDecode failure → DoesNotDecode (decodingLines failure)
  Reply.Analyzed candidate → compared reference candidate

compared ∷ Analysis → Analysis → Verdict
compared reference candidate = maybe Match Differs
  (NonEmptyArray.fromArray (differences { reference, candidate }))

-- | A reason whose key names no record, or that explains a match.
reasonErrors
  ∷ String → Array (Tuple String String) → Array ReplyRecord → Array String
reasonErrors prefix reasons records = Array.mapMaybe errorOf reasons
  where
  path = prefix <> "reasons.json"
  errorOf (Tuple key _) = map (at key)
    ( maybe (Just "names no record of the run") onRecord
        (Array.find (isKeyOf key) records)
    )
  onRecord record
    | isMatch record = Just "a reason on a record that matches"
    | otherwise = Nothing
  at key problem = path <> ": " <> pathText (atField key rootPath) <> ": "
    <> problem

withReason ∷ Array (Tuple String String) → ReplyRecord → ReplyRecord
withReason reasons record = record { reason = lookup (keyOf record) reasons }

isKeyOf ∷ String → ReplyRecord → Boolean
isKeyOf key record = keyOf record == key

-- | A record's key in `reasons.json`.
keyOf ∷ ReplyRecord → String
keyOf record = record.model <> "/" <> record.id

-- | How `show` writes a constructor applied to one shown argument.
shownWith ∷ String → String → String
shownWith constructor argument = "(" <> constructor <> " " <> argument <> ")"
