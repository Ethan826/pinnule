-- | P3-T01 review 3, F1 (P3-T01b ruling 4): beside a shared object, a
-- | part's own object is refused from the JSON itself, so the smart
-- | constructor never runs; the subjective complements and the shared
-- | complement it would refuse there are still refused, each at its own
-- | path, as P2-T04 ruling 2 reports every failure, and none twice.
module Test.Format.AnalysisComplementsBesideShared
  ( analysisComplementsBesideSharedSpec
  ) where

import Prelude

import Data.String (joinWith)
import Test.CompoundJson (documentOf, nounJson, partJson)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisComplementsBesideSharedSpec ∷ Spec Unit
analysisComplementsBesideSharedSpec =
  describe "Format.Analysis, complements beside a refused own object" do
    it "refuses a part's own object and its subjective complement both"
      $ deferred \_ →
          decodedAnalysis
            (parts "" [ partWith (object <> subjective), bare ])
            `shouldEqual` refused (ownObject 0) [ subjectiveTakesNone 0 ]
    it "refuses one part's own object and another's subjective complement"
      $ deferred \_ →
          decodedAnalysis
            (parts "" [ partWith object, partWith subjective ])
            `shouldEqual` refused (ownObject 0) [ subjectiveTakesNone 1 ]
    it "refuses a part's own object and the shared complement both"
      $ deferred \_ →
          decodedAnalysis (parts sharedComplement [ partWith object, bare ])
            `shouldEqual` refused (ownObject 0) [ sharedBesideShared ]
    it "refuses a subjective complement beside an objective one once"
      $ deferred \_ →
          decodedAnalysis
            (parts "" [ partWith (object <> subjective <> objective), bare ])
            `shouldEqual` refused (subjectiveTakesNone 0)
              [ ownObject 0, objectiveOnShared 0 ]
    it "refuses the subjective complement once beside a malformed objective"
      $ deferred \_ →
          decodedAnalysis
            (parts "" [ partWith (object <> subjective <> malformed), bare ])
            `shouldEqual` refused (malformedObjective 0)
              [ subjectiveTakesNone 0, ownObject 0, objectiveOnShared 0 ]
    it "reports nothing new beside a valid objective neighbor"
      $ deferred \_ →
          decodedAnalysis
            ( parts ""
                [ partWith (object <> subjective <> malformed)
                , partWith (subjective <> objective)
                ]
            )
            `shouldEqual` refused (malformedObjective 0)
              [ subjectiveTakesNone 0
              , subjectiveTakesNone 1
              , ownObject 0
              , objectiveOnShared 0
              , objectiveOnShared 1
              ]
    it "refuses a subjective complement alone, once" $ deferred \_ →
      decodedAnalysis (parts "" [ partWith subjective, bare ])
        `shouldEqual` refused (subjectiveTakesNone 0) []
    it "refuses the shared complement alone, once" $ deferred \_ →
      decodedAnalysis (parts sharedComplement [ bare, bare ])
        `shouldEqual` refused sharedBesideShared []
  where
  predicate = "alternatives[0].predicate"
  conjunct index field =
    predicate <> ".conjuncts[" <> show index <> "]." <> field
  ownObject index =
    { path: conjunct index "directObject"
    , expected: "no object of its own beside the shared object"
    , found: "an object"
    }
  subjectiveTakesNone index =
    { path: conjunct index "subjectiveComplement"
    , expected: "a subjective complement takes no object"
    , found: "an object"
    }
  malformedObjective index =
    { path: conjunct index "objectiveComplement"
    , expected: "an object or null"
    , found: "false"
    }
  objectiveOnShared index =
    { path: conjunct index "objectiveComplement"
    , expected: "an objective complement on a shared object is not drawn yet"
    , found: "an object"
    }
  sharedBesideShared =
    { path: predicate <> ".sharedComplement"
    , expected: "no shared complement beside the shared object"
    , found: "an object"
    }
  parts shared items = documentOf (nounJson "S")
    ( "{ \"conjuncts\": [ " <> joinWith ", " items
        <> " ], \"joiners\": [ { \"conjunction\": \"and\" } ]"
        <> ", \"sharedObject\": "
        <> nounJson "O"
        <> shared
        <> " }"
    )
  bare = partJson "made"
  partWith fields =
    "{ \"verb\": { \"words\": [ \"made\" ] }" <> fields <> " }"
  object = ", \"directObject\": " <> nounJson "P"
  subjective = ", \"subjectiveComplement\": " <> nounJson "king"
  objective = ", \"objectiveComplement\": " <> nounJson "queen"
  malformed = ", \"objectiveComplement\": false"
  sharedComplement = ", \"sharedComplement\": " <> nounJson "rich"
