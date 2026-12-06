-- | The writer's refusals of a bad run (P2-T08 ruling 5; review 1, F7),
-- | each on a scratch copy holding a good run whose report is stale and
-- | a bad one: each error of ruling 5's inventory and reasons, run
-- | through the writer, exits 1, names its path, writes nothing to
-- | standard output, and leaves the stale report as it was and the bad
-- | run's report unwritten.
module Test.Program.SkillReportRefusals (refusalsSpec) where

import Prelude

import Data.Array as Array
import Data.String as String
import Data.Traversable (for)
import Effect.Class (liftEffect)
import Program.SkillRun (Entry(..))
import Test.Deferred (deferred)
import Test.Program.SkillReportScratch (refusal, withBadRun, writtenOn)
import Test.Program.SkillRunFixtures
  ( at
  , base
  , json
  , loveConquers
  , manifest
  , plus
  , withEntries
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

refusalsSpec ∷ Spec Unit
refusalsSpec = describe "the writer's refusals, on a scratch copy" do
  inventoryRefusals
  reasonRefusals

inventoryRefusals ∷ Spec Unit
inventoryRefusals = describe "a run that departs from its inventory" do
  it "names a missing reference" $ deferred \_ → do
    left ← liftEffect (writtenOn =<< withBadRun "no-reference" noReference)
    left `shouldEqual` refusal [ at "references/H01.json: missing" ]
  it "names an extra file" $ deferred \_ → do
    left ← liftEffect
      (writtenOn =<< withBadRun "extra-file" (plus (File "notes.txt" "")))
    left `shouldEqual` refusal [ at "notes.txt: not part of the run" ]
  it "names an extra directory" $ deferred \_ → do
    left ← liftEffect
      (writtenOn =<< withBadRun "extra-folder" (plus (Directory "drafts" [])))
    left `shouldEqual` refusal [ at "drafts: not part of the run" ]
  it "names an empty run.json's every failure" $ deferred \_ → do
    left ← liftEffect
      (writtenOn =<< withBadRun "empty-manifest" (withManifest "{}"))
    left `shouldEqual` refusal
      [ at "run.json: models: expected at least one model, found nothing"
      , at "run.json: groups: expected at least one id, found nothing"
      ]
  it "names a run.json with a model name that holds a slash"
    $ deferred \_ → do
        left ← liftEffect
          ( writtenOn =<< withBadRun "slash-model"
              (withManifest "{'models': ['a/b'], 'groups': {'C01': 'corpus'}}")
          )
        left `shouldEqual` refusal
          [ at "run.json: models[0]: expected a model name: one path "
              <> "component, found \"a/b\""
          ]
  it "names a run.json with an unknown group" $ deferred \_ → do
    left ← liftEffect
      ( writtenOn =<< withBadRun "unknown-group"
          (withManifest "{'models': ['m'], 'groups': {'C01': 'other'}}")
      )
    left `shouldEqual` refusal
      [ at "run.json: groups.C01: expected \"in-skill\", \"corpus\" or "
          <> "\"held-out\", found \"other\""
      ]
  where
  withManifest text = withEntries
    ([ File "run.json" (json text) ] <> Array.drop 1 base.entries)
  noReference = withEntries
    [ File "run.json" manifest
    , Directory "references" [ File "C01.json" (loveConquers "Love") ]
    , Directory "m" [ File "C01.txt" "", File "H01.txt" "I decline." ]
    ]

reasonRefusals ∷ Spec Unit
reasonRefusals = describe "a bad reasons.json" do
  it "names a stray key" $ deferred \_ → do
    left ← refusedFor "stray-key" "{'m/C02': 'why'}"
    left `shouldEqual` refusal
      [ at "reasons.json: [\"m/C02\"]: names no record of the run" ]
  it "names a blank reason" $ deferred \_ → do
    left ← refusedFor "blank-reason" "{'m/H01': '  '}"
    left `shouldEqual` refusal [ at "reasons.json: " <> blank <> "\"  \"" ]
  it "names a reason with a line break" $ deferred \_ → do
    left ← refusedFor "broken-reason" "{'m/H01': 'one\\ntwo'}"
    left `shouldEqual` refusal
      [ at "reasons.json: " <> blank <> "\"one\\ntwo\"" ]
  it "names a reason with a Unicode line or paragraph separator"
    $ deferred \_ → do
        lefts ← for [ "2028", "2029", "0085" ] \code →
          refusedFor ("separator-" <> code) ("{'m/H01': 'a\\u" <> code <> "b'}")
        map withoutFound lefts `shouldEqual`
          map (const (refusal [ at "reasons.json: " <> blank ]))
            lefts
  it "names a reason on a record that matches" $ deferred \_ → do
    left ← refusedFor "matched-reason" "{'m/C01': 'why'}"
    left `shouldEqual` refusal
      [ at "reasons.json: [\"m/C01\"]: a reason on a record that matches" ]
  where
  refusedFor name text = liftEffect
    (writtenOn =<< withBadRun name (plus (File "reasons.json" (json text))))
  blank = "[\"m/H01\"]: expected one line of text, not blank, found "
  -- Each error line up to what was found, which holds the separator.
  withoutFound left = left
    { written = left.written
        { stderr = map
            (String.take (String.length (at "reasons.json: " <> blank)))
            left.written.stderr
        }
    }
