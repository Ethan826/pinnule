-- | `npm run skill-report` and its drift test (P2-T08 ruling 5), on
-- | scratch copies under `.build/skill-report-tests/`: the writer writes
-- | a missing or stale report and nothing at all when any run fails; the
-- | drift check names a missing, a stale and an orphan report, leaves
-- | each as it was, and compares bytes, not decoded text (review 1, F6).
-- | Then the drift test itself: every committed report matches its run,
-- | byte for byte, generated in memory and never written.
module Test.Program.SkillReport (skillReportSpec) where

import Prelude

import Data.Array as Array
import Data.Maybe (Maybe(..), maybe)
import Data.String (Pattern(..), split)
import Data.Traversable (for)
import Effect.Class (liftEffect)
import Program.SkillReport (driftFindings, writeReports)
import Program.SkillReport.Disk (liveDisk)
import Program.SkillRun (Entry(..), Run)
import Test.Deferred (deferred)
import Test.Program.SkillReportScratch
  ( committedDate
  , copied
  , readReport
  , reportBytes
  , reportOf
  , withCommittedRun
  , writeReport
  , writeReportBytes
  , writeRun
  )
import Test.Program.SkillRunFixtures (json, plus, smallRun)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | The bytes of U+FFFD in UTF-8, and a byte no UTF-8 holds, which a
-- | decoder reads as U+FFFD.
replacementBytes ∷ Array Int
replacementBytes = [ 0xEF, 0xBF, 0xBD ]

invalidByte ∷ Int
invalidByte = 0xFF

-- | The small run with its reply to H01 gone.
brokenRun ∷ String → Run
brokenRun date = run { entries = map withoutReply run.entries }
  where
  run = smallRun date
  withoutReply entry = case entry of
    Directory "m" replies → Directory "m" (Array.filter isKept replies)
    other → other
  isKept entry = case entry of
    File "H01.txt" _ → false
    _ → true

-- | The small run with a reason for H01 that holds U+FFFD.
replacedReason ∷ Run
replacedReason =
  plus (File "reasons.json" (json "{'m/H01': 'declined \xFFFD here'}"))

skillReportSpec ∷ Spec Unit
skillReportSpec = describe "Program.SkillReport" do
  writerSpec
  driftSpec
  describe "the committed skill-run reports" do
    it "match their runs byte for byte" $ deferred \_ → do
      findings ← liftEffect (driftFindings liveDisk ".")
      findings `shouldEqual` []

writerSpec ∷ Spec Unit
writerSpec = describe "the writer, on a scratch copy" do
  it "writes a missing report, which then has no drift" $ deferred \_ → do
    root ← withCommittedRun "missing"
    written ← liftEffect (writeReports liveDisk root)
    written `shouldEqual`
      { exit: 0, stdout: [ "wrote " <> reportOf committedDate ], stderr: [] }
    findings ← liftEffect (driftFindings liveDisk root)
    findings `shouldEqual` []
  it "replaces a stale report" $ deferred \_ → do
    root ← withCommittedRun "stale"
    liftEffect (writeReport root committedDate "stale\n")
    written ← liftEffect (writeReports liveDisk root)
    written.stdout `shouldEqual` [ "wrote " <> reportOf committedDate ]
    findings ← liftEffect (driftFindings liveDisk root)
    findings `shouldEqual` []
  it "reports a second run apart" $ deferred \_ → do
    root ← withCommittedRun "second"
    liftEffect (writeRun root (smallRun "2026-12-06"))
    written ← liftEffect (writeReports liveDisk root)
    written.stdout `shouldEqual`
      [ "wrote " <> reportOf committedDate, "wrote " <> reportOf "2026-12-06" ]
    titles ← liftEffect (traverseTitles root)
    titles `shouldEqual`
      [ Just "# Skill run of 2026-12-05", Just "# Skill run of 2026-12-06" ]
  it "writes nothing when a second run is bad, and names its error"
    $ deferred \_ → do
        root ← withCommittedRun "bad-second"
        liftEffect do
          writeReport root committedDate "stale\n"
          writeRun root (brokenRun "2026-12-07")
        written ← liftEffect (writeReports liveDisk root)
        written `shouldEqual`
          { exit: 1
          , stdout: []
          , stderr: [ "test/fixtures/skill-runs/2026-12-07/m/H01.txt: missing" ]
          }
        kept ← liftEffect (readReport root committedDate)
        kept `shouldEqual` "stale\n"
  where
  traverseTitles root = for [ committedDate, "2026-12-06" ] \date →
    Array.head <<< lines <$> readReport root date
  lines text = split (Pattern "\n") text

driftSpec ∷ Spec Unit
driftSpec = describe "the drift check, on a scratch copy" do
  it "names a missing report" $ deferred \_ → do
    root ← withCommittedRun "drift-missing"
    findings ← liftEffect (driftFindings liveDisk root)
    findings `shouldEqual` [ reportOf committedDate <> ": missing" ]
  it "names a stale report and leaves its bytes as they were"
    $ deferred \_ → do
        root ← withCommittedRun "drift-stale"
        liftEffect (writeReport root committedDate "stale\n")
        findings ← liftEffect (driftFindings liveDisk root)
        kept ← liftEffect (reportBytes root committedDate)
        { findings, kept } `shouldEqual`
          { findings: [ reportOf committedDate <> ": stale" ]
          , kept: [ 0x73, 0x74, 0x61, 0x6C, 0x65, 0x0A ]
          }
  it "names a report that decodes to the same text from other bytes"
    $ deferred \_ → do
        root ← liftEffect (copied "drift-bytes" replacedReason)
        written ← liftEffect (writeReports liveDisk root)
        bytes ← liftEffect (reportBytes root "2026-12-06")
        liftEffect (writeReportBytes root "2026-12-06" (invalidated bytes))
        findings ← liftEffect (driftFindings liveDisk root)
        { exit: written.exit, findings } `shouldEqual`
          { exit: 0, findings: [ reportOf "2026-12-06" <> ": stale" ] }
  it "names a report with no run directory, which the writer refuses"
    $ deferred \_ → do
        root ← withCommittedRun "drift-orphan"
        written ← liftEffect do
          writeReport root "2026-12-09" "# orphan\n"
          writeReports liveDisk root
        findings ← liftEffect (driftFindings liveDisk root)
        let orphan = reportOf "2026-12-09" <> ": no run directory of its date"
        { findings, stderr: written.stderr, exit: written.exit }
          `shouldEqual`
            { findings: [ orphan, reportOf committedDate <> ": missing" ]
            , stderr: [ orphan ]
            , exit: 1
            }

-- | The bytes with the first U+FFFD's three bytes made one invalid byte.
invalidated ∷ Array Int → Array Int
invalidated bytes = maybe bytes (invalidAt bytes)
  (Array.findIndex identity (Array.mapWithIndex startsReplacement bytes))
  where
  startsReplacement index _ =
    Array.slice index (index + Array.length replacementBytes) bytes
      == replacementBytes

-- | The bytes with the three at the index made one invalid byte.
invalidAt ∷ Array Int → Int → Array Int
invalidAt bytes index = Array.take index bytes <> [ invalidByte ]
  <> Array.drop (index + Array.length replacementBytes) bytes
