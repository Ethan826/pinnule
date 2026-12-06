-- | A skill run checked and reported (P2-T08 rulings 3 to 5), on small
-- | runs built in memory (`Test.Program.SkillRunFixtures`): the records
-- | and their verdicts and the report's layout here; every way a run
-- | directory can depart from its inventory, and the reasons, in
-- | `Test.Program.SkillRunInventory`.
module Test.Program.SkillRun (skillRunSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.String (Pattern(..), joinWith)
import Data.String as String
import Program.SkillRun (Entry(..))
import Test.Deferred (deferred)
import Test.Program.SkillRunFixtures
  ( base
  , linesOf
  , loveConquers
  , outcome
  , replyWith
  , withReplies
  )
import Test.Program.SkillRunInventory (inventorySpec, reasonsSpec)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

skillRunSpec ∷ Spec Unit
skillRunSpec = describe "Program.SkillRun" do
  reportSpec
  inventorySpec
  reasonsSpec

reportSpec ∷ Spec Unit
reportSpec = describe "the report" do
  it "lays out a table per model, the matches per group and the unexplained"
    $ deferred \_ →
        outcome base `shouldEqual` Right
          ( joinWith "\n"
              [ "# Skill run of 2026-12-06"
              , ""
              , "Each reply in `test/fixtures/skill-runs/2026-12-06/`, read "
                  <> "and compared with its reference. Written by "
                  <> "`npm run skill-report`; do not edit it by hand."
              , ""
              , "## m"
              , ""
              , "| Id | Group | Outcome | Detail | Reason |"
              , "| --- | --- | --- | --- | --- |"
              , "| C01 | corpus | match |  |  |"
              , "| H01 | held-out | no-json-found |  |  |"
              , ""
              , "Matches by group:"
              , ""
              , "- in-skill: 0 of 0"
              , "- corpus: 1 of 1"
              , "- held-out: 0 of 1"
              , ""
              , "Unexplained:"
              , ""
              , "- H01"
              , ""
              ]
          )
  it "gives a mismatch's differences and lists it as unexplained"
    $ deferred \_ →
        Array.drop rowsAt
          ( linesOf
              ( withReplies
                  [ File "C01.txt" (replyWith (loveConquers "Hope"))
                  , File "H01.txt" (replyWith (loveConquers "Love"))
                  ]
              )
          )
          `shouldEqual`
            [ "| C01 | corpus | differs | alternatives[0].subject.head.noun "
                <> "|  |"
            , "| H01 | held-out | match |  |  |"
            , "Matches by group:"
            , "- in-skill: 0 of 0"
            , "- corpus: 0 of 1"
            , "- held-out: 1 of 1"
            , "Unexplained:"
            , "- C01"
            ]
  it "says none are unexplained when every record matches" $ deferred \_ →
    Array.drop (rowsAt + 2)
      ( linesOf
          ( withReplies
              [ File "C01.txt" (replyWith (loveConquers "Love"))
              , File "H01.txt" (replyWith (loveConquers "Love"))
              ]
          )
      )
      `shouldEqual`
        [ "Matches by group:"
        , "- in-skill: 0 of 0"
        , "- corpus: 1 of 1"
        , "- held-out: 1 of 1"
        , "Unexplained: none."
        ]
  it "joins two decoder failures in one row's detail" $ deferred \_ →
    Array.filter (contains "| C01 |")
      ( linesOf
          ( withReplies
              [ File "C01.txt" (replyWith "{\"format\": 2, \"sentence\": 3}")
              , File "H01.txt" "I decline."
              ]
          )
      )
      `shouldEqual`
        [ "| C01 | corpus | does-not-decode | sentence: expected a string, "
            <> "found 3; alternatives: expected at least one alternative, "
            <> "found nothing |  |"
        ]
  it "writes not JSON for a block that does not parse" $ deferred \_ →
    Array.filter (contains "| C01 |")
      ( linesOf
          ( withReplies
              [ File "C01.txt" (replyWith "{"), File "H01.txt" "I decline." ]
          )
      )
      `shouldEqual` [ "| C01 | corpus | not-json | not JSON |  |" ]
  where
  contains text line = String.contains (Pattern text) line
  -- The title, the note and the table's heading and rule come first.
  rowsAt = 5
