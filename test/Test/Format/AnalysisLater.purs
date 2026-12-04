-- | Keys JSON v2 reserves for a later tranche (P2-T01 ruling 4): each is
-- | refused at its own path as not supported yet, which is not the
-- | failure of an unknown field. A name, a possessive and an appositive
-- | are read since P2-T05 (`Test.Format.AnalysisNames`,
-- | `Test.Format.AnalysisAppositives`).
module Test.Format.AnalysisLater (analysisLaterSpec) where

import Prelude

import Data.Foldable (for_)
import Test.AnalysisJson (loveConquersWith)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.Spec (Spec, it)
import Test.Spec.Assertions (shouldEqual)

analysisLaterSpec ∷ Spec Unit
analysisLaterSpec = do
  for_ laterKeys \{ text, path, found } →
    it ("names " <> path <> " as not supported yet") $ deferred \_ →
      decodedAnalysis text `shouldEqual` refused
        { path, expected: unsupported, found }
        []

unsupported ∷ String
unsupported = "not supported yet (Phase 2)"

-- | One document per key the format names for a later tranche, with the
-- | path it must be refused at and what is found there.
laterKeys ∷ Array { text ∷ String, path ∷ String, found ∷ String }
laterKeys =
  [ { text: subjectWith (loveWithModifier (wordObjectUnder "article"))
    , path: "alternatives[0].subject.modifiers[0].article"
    , found: "an object"
    }
  , { text: subjectWith (loveWithModifier (wordObjectUnder "noun"))
    , path: "alternatives[0].subject.modifiers[0].noun"
    , found: "an object"
    }
  ]
  where
  subjectWith subject = loveConquersWith _ { subject = subject }
  loveWithModifier item =
    "{ \"head\": { \"noun\": \"Love\" }, \"modifiers\": [ " <> item <> " ] }"
  wordObjectUnder key = "{ \"" <> key <> "\": { \"word\": \"true\" } }"
