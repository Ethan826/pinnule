-- | P3-T01 correction 2, F3: beside a shared object, a part's own object
-- | and an objective complement are each refused, at their own paths, as
-- | P2-T04 ruling 2 reports every failure: the own object's refusal does
-- | not hide the objective complement's, on the same part or another.
module Test.Format.AnalysisObjectiveBesideShared
  ( analysisObjectiveBesideSharedSpec
  ) where

import Prelude

import Data.String (joinWith)
import Test.CompoundJson (documentOf, nounJson, partJson)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisObjectiveBesideSharedSpec ∷ Spec Unit
analysisObjectiveBesideSharedSpec =
  describe "Format.Analysis, an objective complement beside a shared object"
    do
      it "refuses a part's own object and its objective complement both"
        $ deferred \_ →
            decodedAnalysis (parts [ partWith (object <> objective), bare ])
              `shouldEqual` refused (ownObject 0) [ objectiveOnShared 0 ]
      it "refuses one part's own object and another's objective complement"
        $ deferred \_ →
            decodedAnalysis (parts [ partWith object, partWith objective ])
              `shouldEqual` refused (ownObject 0) [ objectiveOnShared 1 ]
      it "refuses an objective complement alone, once" $ deferred \_ →
        decodedAnalysis (parts [ partWith objective, bare ])
          `shouldEqual` refused (objectiveOnShared 0) []
  where
  predicate = "alternatives[0].predicate"
  conjunct index field =
    predicate <> ".conjuncts[" <> show index <> "]." <> field
  ownObject index =
    { path: conjunct index "directObject"
    , expected: "no object of its own beside the shared object"
    , found: "an object"
    }
  objectiveOnShared index =
    { path: conjunct index "objectiveComplement"
    , expected: "an objective complement on a shared object is not drawn yet"
    , found: "an object"
    }
  parts items = documentOf (nounJson "S")
    ( "{ \"conjuncts\": [ " <> joinWith ", " items
        <> " ], \"joiners\": [ { \"conjunction\": \"and\" } ]"
        <> ", \"sharedObject\": "
        <> nounJson "O"
        <> " }"
    )
  bare = partJson "made"
  partWith fields =
    "{ \"verb\": { \"words\": [ \"made\" ] }" <> fields <> " }"
  object = ", \"directObject\": " <> nounJson "P"
  objective = ", \"objectiveComplement\": " <> nounJson "queen"
