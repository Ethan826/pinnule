-- | The skill run's specs in the fast tier (P2-T08): reading a reply,
-- | comparing two analyses with the comparison's properties at their
-- | small sizes, the run's records against their expected outcomes, and
-- | the run report with its writer and its drift test.
module Test.SkillRun.Specs (skillRunSpecs) where

import Prelude

import Test.Features.Compare (compareSpec)
import Test.Features.CompareComplements (compareComplementsSpec)
import Test.Features.CompareProperties (compareProperties)
import Test.Format.Reply (replySpec)
import Test.Format.SkillRun (skillRunDecodingSpec)
import Test.Format.Utf8 (utf8Spec)
import Test.Program.SkillReport (skillReportSpec)
import Test.Program.SkillReportFinding (findingSpec)
import Test.Program.SkillReportRefusals (refusalsSpec)
import Test.Program.SkillRun (skillRunSpec)
import Test.Program.SkillRunRecords (skillRunRecordsSpec)
import Test.Spec (Spec)
import Test.Tier.FastSampled (smallGroup)

skillRunSpecs ∷ Spec Unit
skillRunSpecs = do
  replySpec
  compareSpec
  compareComplementsSpec
  smallGroup compareProperties
  skillRunDecodingSpec
  skillRunSpec
  skillRunRecordsSpec
  utf8Spec
  skillReportSpec
  refusalsSpec
  findingSpec
