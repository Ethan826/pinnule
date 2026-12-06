-- | A skill run's report as Markdown (P2-T08 ruling 5), a pure function
-- | of the run's records with no dates, times, versions or paths of its
-- | own. Per model, in `run.json`'s order: a table of every record in
-- | code-point order of id (id, group, outcome, detail, reason); the
-- | matches per group, always in-skill, corpus and held-out, each "n of
-- | m"; then the records that do not match and have no reason, or none.
-- | In every cell and in each model's heading a backslash is written
-- | `\\`, a bar `\|`, and a line break one space: a line feed, a carriage
-- | return, a next line or a Unicode line or paragraph separator (P2-T08
-- | review 2, F4 and F5). Lines end in a line feed, the file in exactly
-- | one.
module Program.SkillRunReport
  ( reportText
  , reportsDirectory
  , reportPath
  , outcomeName
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Maybe (fromMaybe, isNothing)
import Data.String (Pattern(..), Replacement(..), joinWith, replaceAll)
import Data.Tuple (Tuple(..))
import Format.SkillRun (Group, groupName, groupNames)
import Program.SkillRun
  ( ReplyRecord
  , RunRecords
  , Verdict(..)
  , isMatch
  , runsDirectory
  )

-- | Where the reports are written, from the repository's root.
reportsDirectory ∷ String
reportsDirectory = "docs/corpus/skill-runs"

tableHeading ∷ Array String
tableHeading = [ "Id", "Group", "Outcome", "Detail", "Reason" ]

tableRule ∷ Array String
tableRule = map (const "---") tableHeading

-- | What a cell's text replaces, in order: a backslash first, so that the
-- | bars' escapes are not escaped again.
cellReplacements ∷ Array (Tuple String String)
cellReplacements =
  [ Tuple "\\" "\\\\"
  , Tuple "|" "\\|"
  , Tuple "\r\n" " "
  , Tuple "\n" " "
  , Tuple "\r" " "
  , Tuple "\x0085" " "
  , Tuple "\x2028" " "
  , Tuple "\x2029" " "
  ]

-- | Where the report of the run of the date is written.
reportPath ∷ String → String
reportPath date = reportsDirectory <> "/" <> date <> ".md"

-- | The report, every line ended by a line feed.
reportText ∷ RunRecords → String
reportText run = joinWith "\n" (heading <> sections) <> "\n"
  where
  heading =
    [ "# Skill run of " <> run.date
    , ""
    , "Each reply in `" <> runsDirectory <> "/" <> run.date
        <> "/`, read and compared with its reference. Written by "
        <> "`npm run skill-report`; do not edit it by hand."
    ]
  sections = Array.concatMap (modelSection run.records) run.models

-- | The outcome's name, as the report and the expected outcomes write it.
outcomeName ∷ Verdict → String
outcomeName verdict = case verdict of
  Match → "match"
  Differs _ → "differs"
  NoJsonFound → "no-json-found"
  NotJson → "not-json"
  DoesNotDecode _ → "does-not-decode"

-- | The model's table, its matches per group and its unexplained records.
modelSection ∷ Array ReplyRecord → String → Array String
modelSection records model =
  [ "", "## " <> escaped model, "", row tableHeading, row tableRule ]
    <> map (row <<< cells) own
    <> [ "", "Matches by group:", "" ]
    <> map (groupCount own) groups
    <> [ "" ]
    <> unexplained own
  where
  own = Array.filter isOwn records
  isOwn record = record.model == model
  groups = map second (NonEmptyArray.toArray groupNames)
  second (Tuple _ group) = group

-- | A table row of the cells as given.
row ∷ Array String → String
row values = "| " <> joinWith " | " values <> " |"

-- | A record's cells, escaped.
cells ∷ ReplyRecord → Array String
cells record = map escaped
  [ record.id
  , groupName record.group
  , outcomeName record.verdict
  , detailOf record.verdict
  , fromMaybe "" record.reason
  ]

-- | "group: n of m", the records of the group that match of all of it.
groupCount ∷ Array ReplyRecord → Group → String
groupCount records group = "- " <> groupName group <> ": "
  <> show (Array.length (Array.filter isMatch inGroup))
  <> " of "
  <> show (Array.length inGroup)
  where
  inGroup = Array.filter isInGroup records
  isInGroup record = record.group == group

-- | Each record that does not match and has no reason, or none.
unexplained ∷ Array ReplyRecord → Array String
unexplained records = case Array.filter isUnexplained records of
  [] → [ "Unexplained: none." ]
  left → unexplainedList left
  where
  isUnexplained record = not (isMatch record) && isNothing record.reason

-- | The records listed under "Unexplained", one id a line.
unexplainedList ∷ Array ReplyRecord → Array String
unexplainedList records = [ "Unexplained:", "" ] <> map listed records
  where
  listed record = "- " <> escaped record.id

-- | The differences, or the decoder's lines, joined in their order; "not
-- | JSON" for content that does not parse; nothing otherwise. The
-- | parser's own message is left out, since it comes from the JavaScript
-- | runtime and may change with its version.
detailOf ∷ Verdict → String
detailOf verdict = case verdict of
  Differs paths → joinWith "; " (NonEmptyArray.toArray paths)
  DoesNotDecode lines → joinWith "; " lines
  NotJson → "not JSON"
  _ → ""

-- | The text with each backslash and bar escaped and each line break one
-- | space.
escaped ∷ String → String
escaped text = Array.foldl replaced text cellReplacements
  where
  replaced written (Tuple from to) =
    replaceAll (Pattern from) (Replacement to) written
