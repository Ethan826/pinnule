-- | A skill run checked (P2-T08 rulings 4 and 5), on small runs built in
-- | memory: every way a run directory can depart from its inventory, and
-- | the reasons, each error named by its path.
module Test.Program.SkillRunInventory (inventorySpec, reasonsSpec) where

import Prelude

import Data.Array as Array
import Data.String (Pattern(..))
import Data.String as String
import Program.SkillRun (Entry(..))
import Test.Deferred (deferred)
import Test.Program.SkillRunFixtures
  ( at
  , base
  , errorsOf
  , json
  , linesOf
  , loveConquers
  , manifest
  , plus
  , replyWith
  , withEntries
  , withReplies
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

inventorySpec ∷ Spec Unit
inventorySpec = describe "the run directory" do
  it "names a missing reply" $ deferred \_ →
    errorsOf (withReplies [ File "C01.txt" (replyWith (loveConquers "Love")) ])
      `shouldEqual` [ at "m/H01.txt: missing" ]
  it "names a reply without a reference" $ deferred \_ →
    errorsOf
      ( withEntries
          [ File "run.json" manifest
          , Directory "references" [ File "C01.json" (loveConquers "Love") ]
          , Directory "m"
              [ File "C01.txt" (replyWith (loveConquers "Love"))
              , File "H01.txt" "I decline."
              ]
          ]
      )
      `shouldEqual` [ at "references/H01.json: missing" ]
  it "names an extra file and an extra directory anywhere" $ deferred \_ →
    [ errorsOf (plus (File "notes.txt" ""))
    , errorsOf (plus (Directory "drafts" []))
    , errorsOf
        ( withReplies
            [ File "C01.txt" (replyWith (loveConquers "Love"))
            , File "H01.txt" "I decline."
            , File "C02.txt" ""
            ]
        )
    ]
      `shouldEqual`
        [ [ at "notes.txt: not part of the run" ]
        , [ at "drafts: not part of the run" ]
        , [ at "m/C02.txt: not part of the run" ]
        ]
  it "names a run.json that is not JSON" $ deferred \_ →
    map (String.contains (Pattern (at "run.json: document: expected JSON")))
      (errorsOf (withManifest "{"))
      `shouldEqual` [ true ]
  it "names an empty or malformed run.json" $ deferred \_ →
    map (errorsOf <<< withManifest)
      [ "{}"
      , "{'models': [], 'groups': {'C01': 'corpus'}}"
      , "{'models': ['m'], 'groups': {}}"
      , "{'models': ['m'], 'groups': {'C01': 'other'}}"
      , "{'models': ['a/b'], 'groups': {'C01': 'corpus'}}"
      ]
      `shouldEqual` map (map (append (at "run.json: ")))
        [ [ "models: expected at least one model, found nothing"
          , "groups: expected at least one id, found nothing"
          ]
        , [ "models: expected at least one model, found an empty array" ]
        , [ "groups: expected at least one id, found an empty object" ]
        , [ "groups.C01: expected \"in-skill\", \"corpus\" or \"held-out\", "
              <> "found \"other\""
          ]
        , [ "models[0]: expected a model name: one path component, found "
              <> "\"a/b\""
          ]
        ]
  it "names a missing run.json" $ deferred \_ →
    errorsOf (withEntries (Array.drop 1 base.entries))
      `shouldEqual` [ at "run.json: missing" ]
  it "names a reference that does not decode" $ deferred \_ →
    errorsOf
      ( withEntries
          [ File "run.json" manifest
          , Directory "references"
              [ File "C01.json" "{\"format\": 1}"
              , File "H01.json" (loveConquers "Love")
              ]
          , Directory "m"
              [ File "C01.txt" "", File "H01.txt" "I decline." ]
          ]
      )
      `shouldEqual`
        [ at "references/C01.json: document: format 1 is no longer read; "
            <> "write \"format\": 2 (see skills/pinnule-analysis/format.md)"
        ]
  it "names missing replies, a retired reference and a blank reason together"
    $ deferred \_ →
        errorsOf
          ( withEntries
              [ File "run.json" manifest
              , File "reasons.json" (json "{'m/H01': ' '}")
              , Directory "references"
                  [ File "C01.json" "{\"format\": 1}"
                  , File "H01.json" (loveConquers "Love")
                  ]
              , Directory "m" []
              ]
          )
          `shouldEqual`
            [ at "m/H01.txt: missing"
            , at "m/C01.txt: missing"
            , at "references/C01.json: document: format 1 is no longer "
                <> "read; write \"format\": 2 (see "
                <> "skills/pinnule-analysis/format.md)"
            , at "reasons.json: [\"m/H01\"]: expected one line of text, not "
                <> "blank, found \" \""
            ]
  it "writes a model's name on one heading line" $ deferred \_ →
    Array.filter (String.contains (Pattern "#"))
      ( linesOf
          ( withEntries
              [ File "run.json"
                  ( json
                      ( "{'models': ['m\\n## extra\\u2028x'], "
                          <> "'groups': {'H01': 'held-out'}}"
                      )
                  )
              , Directory "references" [ File "H01.json" (loveConquers "Love") ]
              , Directory "m\n## extra\x2028x" [ File "H01.txt" "I decline." ]
              ]
          )
      )
      `shouldEqual` [ "# Skill run of 2026-12-06", "## m ## extra x" ]
  where
  withManifest text = withEntries
    ([ File "run.json" (json text) ] <> Array.drop 1 base.entries)

reasonsSpec ∷ Spec Unit
reasonsSpec = describe "the reasons" do
  it "puts a reason in its row, escaped, and explains the record"
    $ deferred \_ →
        Array.filter isShown
          (linesOf (withReasons "{'m/H01': 'declined | see \\\\ notes'}"))
          `shouldEqual`
            [ "| H01 | held-out | no-json-found |  | "
                <> "declined \\| see \\\\ notes |"
            , "Unexplained: none."
            ]
  it "names a stray key, a blank reason, a line break and a reason on a match"
    $ deferred \_ →
        map (errorsOf <<< withReasons)
          [ "{'m/C02': 'why'}"
          , "{'m/H01': '  '}"
          , "{'m/H01': 'one\\ntwo'}"
          , "{'m/C01': 'why'}"
          ]
          `shouldEqual` map (map (append (at "reasons.json: ")))
            [ [ "[\"m/C02\"]: names no record of the run" ]
            , [ blankReason <> "\"  \"" ]
            , [ blankReason <> "\"one\\ntwo\"" ]
            , [ "[\"m/C01\"]: a reason on a record that matches" ]
            ]
  where
  withReasons text = plus (File "reasons.json" (json text))
  isShown line = line == "Unexplained: none."
    || String.contains (Pattern "| H01 |") line
  blankReason = "[\"m/H01\"]: expected one line of text, not blank, found "
