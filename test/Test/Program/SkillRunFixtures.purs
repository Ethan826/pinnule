-- | Small skill runs built in memory for the run's and the report's tests
-- | (P2-T08 rulings 3 to 5): one model, `m`, and two sentences, C01 and
-- | H01, with what each run comes to.
module Test.Program.SkillRunFixtures
  ( json
  , loveConquers
  , replyWith
  , manifest
  , at
  , base
  , smallRun
  , withEntries
  , plus
  , withReplies
  , outcome
  , errorsOf
  , linesOf
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (bimap)
import Data.Either (Either, either)
import Data.String (Pattern(..), Replacement(..), joinWith, replaceAll)
import Data.String as String
import Program.SkillRun (Entry(..), Run, checkedRun)
import Program.SkillRunReport (reportText)

-- | The text with each single quote made a double one.
json ∷ String → String
json = replaceAll (Pattern "'") (Replacement "\"")

loveConquers ∷ String → String
loveConquers noun = json
  ( "{'format': 2, 'sentence': 'Love conquers.', 'alternatives': "
      <> "[{'subject': {'head': {'noun': '"
      <> noun
      <> "'}}, 'predicate': {'verb': {'words': ['conquers']}}}]}"
  )

-- | A reply holding the text in a json block.
replyWith ∷ String → String
replyWith content = joinWith "\n" [ "Here it is.", "```json", content, "```" ]

manifest ∷ String
manifest = json
  ( "{'commit': 'x', 'models': ['m'], "
      <> "'groups': {'H01': 'held-out', 'C01': 'corpus'}}"
  )

-- | Where the run below is, from the repository's root.
at ∷ String → String
at path = "test/fixtures/skill-runs/2026-12-06/" <> path

-- | A run of one model and two sentences: C01 matches, H01 declines.
base ∷ Run
base =
  { date: "2026-12-06"
  , entries:
      [ File "run.json" manifest
      , Directory "references"
          [ File "C01.json" (loveConquers "Love")
          , File "H01.json" (loveConquers "Love")
          ]
      , Directory "m"
          [ File "C01.txt" (replyWith (loveConquers "Love"))
          , File "H01.txt" "I decline."
          ]
      ]
  }

-- | The same run under another date.
smallRun ∷ String → Run
smallRun date = base { date = date }

-- | The run with the entries replaced.
withEntries ∷ Array Entry → Run
withEntries entries = base { entries = entries }

-- | The run's entries with one more at the top.
plus ∷ Entry → Run
plus entry = withEntries (base.entries <> [ entry ])

-- | The run with the model's replies replaced.
withReplies ∷ Array Entry → Run
withReplies replies = withEntries
  [ File "run.json" manifest
  , Directory "references"
      [ File "C01.json" (loveConquers "Love")
      , File "H01.json" (loveConquers "Love")
      ]
  , Directory "m" replies
  ]

-- | The run's errors, or its report.
outcome ∷ Run → Either (Array String) String
outcome run = bimap NonEmptyArray.toArray reportText (checkedRun run)

-- | The run's errors; none if it reports.
errorsOf ∷ Run → Array String
errorsOf run = either identity (const []) (outcome run)

-- | The report's lines; none if the run fails.
linesOf ∷ Run → Array String
linesOf run = either (const []) lines (outcome run)
  where
  lines text = Array.filter (_ /= "") (String.split (Pattern "\n") text)
