-- | How the writer finds runs and reports (P2-T08 ruling 5; review 1, F1
-- | to F4), on scratch copies: a symbolic link in a run, among the runs,
-- | in the reports directory, at a destination or as that directory is an
-- | error at its path and is never followed; a destination that is a
-- | directory is refused before anything is written; every run's errors
-- | are named together, by the writer and the drift check alike; a
-- | directory with no `run.json` is never read, and a `run.json` that is
-- | a directory is an error.
module Test.Program.SkillReportFinding (findingSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.String (Pattern(..))
import Data.String as String
import Data.Traversable (for)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Perms (all, mkPerms)
import Node.FS.Sync (mkdir', readTextFile, readdir, writeTextFile)
import Program.SkillReport (driftFindings, writeReports)
import Program.SkillReport.Disk (liveDisk)
import Program.SkillRun (Entry(..))
import Test.Deferred (deferred)
import Test.Program.SkillReportScratch
  ( fresh
  , goodDate
  , isThere
  , linked
  , readReport
  , refusal
  , refused
  , reportOf
  , staleText
  , unreadable
  , withBadRun
  , withGoodRun
  , writeReport
  , writeRun
  , writtenOn
  )
import Test.Program.SkillRunFixtures
  ( at
  , base
  , json
  , loveConquers
  , manifest
  , smallRun
  , withEntries
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

linkProblem ∷ String
linkProblem = ": a symbolic link, which is never followed"

-- | Where the good run is, from the scratch root.
goodRun ∷ String → String
goodRun path = "test/fixtures/skill-runs/" <> goodDate <> "/" <> path

findingSpec ∷ Spec Unit
findingSpec = describe "the writer, finding runs and reports" do
  linkSpec
  destinationSpec
  discoverySpec

linkSpec ∷ Spec Unit
linkSpec = describe "a symbolic link" do
  it "in a run is an error at its path" $ deferred \_ → do
    left ← liftEffect do
      root ← withBadRun "run-link" noReference
      linked root (at "references/H01.json") "C01.json"
      writtenOn root
    left `shouldEqual` refusal [ at "references/H01.json" <> linkProblem ]
  it "among the run directories is an error at its path" $ deferred \_ → do
    left ← liftEffect do
      root ← withGoodRun "runs-link"
      linked root "test/fixtures/skill-runs/2026-12-06" goodDate
      writtenOn root
    left `shouldEqual` refusal
      [ "test/fixtures/skill-runs/2026-12-06" <> linkProblem ]
  it "at a destination is refused, its target left as it was"
    $ deferred \_ → do
        result ← liftEffect do
          root ← fresh "destination-link"
          writeRun root (smallRun goodDate)
          writeTextFile UTF8 (root <> "/target.md") "target\n"
          writeReport root "2026-12-09" "placeholder\n"
          linked root (reportOf goodDate) "../../../target.md"
          written ← writeReports liveDisk root
          target ← readTextFile UTF8 (root <> "/target.md")
          pure { written, target }
        result `shouldEqual`
          { written:
              { exit: 1
              , stdout: []
              , stderr:
                  [ reportOf "2026-12-09" <> ": no run directory of its date"
                  , reportOf goodDate <> linkProblem
                  ]
              }
          , target: "target\n"
          }
  it "in the reports directory, or as it, is an error at its path"
    $ deferred \_ → do
        result ← liftEffect do
          inside ← withGoodRun "reports-entry-link"
          linked inside (reportOf "notes") "2026-12-01.md"
          whole ← fresh "reports-link"
          writeRun whole (smallRun goodDate)
          mkdir' (whole <> "/elsewhere") { recursive: true, mode: open }
          mkdir' (whole <> "/docs/corpus") { recursive: true, mode: open }
          linked whole "docs/corpus/skill-runs" "../../elsewhere"
          written ← for [ inside, whole ] \root → writeReports liveDisk root
          followed ← isThere whole ("elsewhere/" <> goodDate <> ".md")
          pure { written, followed }
        result `shouldEqual`
          { written:
              [ refused [ reportOf "notes" <> linkProblem ]
              , refused [ "docs/corpus/skill-runs" <> linkProblem ]
              ]
          , followed: false
          }
  where
  noReference = withEntries
    [ File "run.json" manifest
    , Directory "references" [ File "C01.json" (loveConquers "Love") ]
    , Directory "m" [ File "C01.txt" "", File "H01.txt" "I decline." ]
    ]
  open = mkPerms all all all

destinationSpec ∷ Spec Unit
destinationSpec = describe "a report's destination" do
  it "that is a directory is refused before any report is written"
    $ deferred \_ → do
        left ← liftEffect do
          root ← withBadRun "destination-folder" base
          mkdir' (root <> "/" <> reportOf "2026-12-06")
            { recursive: true, mode: mkPerms all all all }
          writtenOn root
        left `shouldEqual`
          ( refusal
              [ reportOf "2026-12-06" <> ": expected a file, found a directory"
              ]
          ) { badReport = true }
  it "leaves every report as it was when a later one cannot be written"
    $ deferred \_ → do
        result ← liftEffect do
          root ← withGoodRun "write-fails"
          writeRun root (smallRun laterDate)
          writeReport root laterDate staleText
          written ← writeReports (failingFor laterDate) root
          kept ← for [ goodDate, laterDate ] (readReport root)
          left ← Array.sort <$> readdir (root <> "/docs/corpus/skill-runs")
          pure { exit: written.exit, stdout: written.stdout, kept, left }
        result `shouldEqual`
          { exit: 1
          , stdout: []
          , kept: [ staleText, staleText ]
          , left: [ goodDate <> ".md", laterDate <> ".md" ]
          }
  where
  laterDate = "2026-12-02"
  failingFor date = liveDisk { writeFile = writeUnless date }
  writeUnless date path text
    | String.contains (Pattern date) path = pure (Left "refused")
    | otherwise = liveDisk.writeFile path text

discoverySpec ∷ Spec Unit
discoverySpec = describe "finding the runs" do
  it "names every run's errors together, the writer and the drift check"
    $ deferred \_ → do
        found ← liftEffect do
          root ← withBadRun "every-run" (withManifest "{}")
          unreadable root (goodRun "run.json")
          written ← writeReports liveDisk root
          drift ← driftFindings liveDisk root
          kept ← readReport root goodDate
          pure { written: shown written.stderr, drift: shown drift, kept }
        found `shouldEqual`
          { written: expected, drift: expected, kept: staleText }
  it "never reads a directory with no run.json" $ deferred \_ → do
    written ← liftEffect do
      root ← fresh "not-a-run"
      writeRun root (smallRun goodDate)
      writeRun root { date: "expected", entries: [ File "notes.json" "" ] }
      unreadable root "test/fixtures/skill-runs/expected/notes.json"
      writeReports liveDisk root
    written `shouldEqual`
      { exit: 0, stdout: [ "wrote " <> reportOf goodDate ], stderr: [] }
  it "keeps what was read in a run where one file cannot be read"
    $ deferred \_ → do
        stderr ← liftEffect do
          root ← withBadRun "kept-entries" retiredReference
          unreadable root (at "m/H01.txt")
          written ← writeReports liveDisk root
          pure written.stderr
        Array.mapWithIndex (shownUpTo unreadableReply) stderr `shouldEqual`
          [ unreadableReply
          , at "references/C01.json: document: format 1 is no longer read; "
              <> "write \"format\": 2 (see skills/pinnule-analysis/format.md)"
          ]
  it "names a run.json that is a directory" $ deferred \_ → do
    left ← liftEffect
      ( writtenOn =<< withBadRun "folder-manifest"
          ( withEntries
              (Array.cons (Directory "run.json" []) (Array.drop 1 base.entries))
          )
      )
    left `shouldEqual` refusal
      [ at "run.json: expected a file, found a directory" ]
  where
  withManifest text = withEntries
    ([ File "run.json" (json text) ] <> Array.drop 1 base.entries)
  retiredReference = withEntries
    [ File "run.json" manifest
    , Directory "references"
        [ File "C01.json" "{\"format\": 1}"
        , File "H01.json" (loveConquers "Love")
        ]
    , Directory "m" [ File "C01.txt" "", File "H01.txt" "I decline." ]
    ]
  -- The unreadable file's line, the first, up to Node's error code, whose
  -- message names the scratch root's path; every other line whole.
  shown lines = Array.mapWithIndex (shownUpTo unreadableLine) lines
  shownUpTo kept index line
    | index == 0 = String.take (String.length kept) line
    | otherwise = line
  unreadableLine = goodRun "run.json: EACCES"
  unreadableReply = at "m/H01.txt: EACCES"
  expected =
    [ unreadableLine
    , at "run.json: models: expected at least one model, found nothing"
    , at "run.json: groups: expected at least one id, found nothing"
    ]
