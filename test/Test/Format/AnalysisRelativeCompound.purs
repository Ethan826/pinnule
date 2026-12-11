-- | Relative words inside a conjunct of a compound part, decoded (P3-T02b
-- | correction 5, F1, owner ruling R10; correction 6, F1, owner ruling
-- | R11); `Test.Domain.RelativeCompound` builds the same in code, refused
-- | at the same paths (`Test.Format.AnalysisRelativeCompoundJson`). A
-- | relative word anywhere inside a conjunct of a compound subject,
-- | object or complement in a relative clause, heading it or in a phrase
-- | on it, is refused at its value, "a relative word in a compound part
-- | is not drawn yet", in either conjunct; the clause then has no
-- | relative word. Inside joined phrases or an appositive on a conjunct,
-- | those refusals win; a relative clause nested in a conjunct counts its
-- | own. In the sentence's own clause one still belongs in a relative
-- | clause.
module Test.Format.AnalysisRelativeCompound
  ( analysisRelativeCompoundSpec
  , friendsOfWhom
  , friendsOfWhomFailures
  , peopleMaryAndWho
  , peopleMaryAndWhoFailures
  ) where

import Prelude

import Data.Either (isRight)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.Format.AnalysisRelativeCompoundJson
  ( Failure
  , annAndFriendsJson
  , annAndWhomJson
  , annJson
  , appositivePath
  , clausePath
  , complementPath
  , compoundAt
  , document
  , friendsJoinedJson
  , friendsOfWhomJson
  , joinedPath
  , maryAndWhoJson
  , maryJson
  , maryWhoJson
  , needsOne
  , nestedJson
  , objectPath
  , objectPhrasePath
  , peopleWith
  , phraseObjectPath
  , subjectFirstPath
  , subjectJson
  , subjectSecondPath
  , wasWhoAndAnnJson
  , whoAndMaryJson
  , whoJson
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisRelativeCompoundSpec ∷ Spec Unit
analysisRelativeCompoundSpec =
  describe "Format.Analysis, relative words in compound parts (R10, R11)" do
    it "refuses one in a compound subject's second conjunct, at its value"
      $ deferred \_ → decodedAnalysis peopleMaryAndWho
          `shouldEqual` refused (compoundAt subjectSecondPath "who")
            [ needsOne ]
    it "refuses one in a compound subject's first conjunct, at its value"
      $ deferred \_ →
          decodedAnalysis
            (peopleWith "People who and Mary called left." whoAndMaryJson)
            `shouldEqual` refused (compoundAt subjectFirstPath "who")
              [ needsOne ]
    it "refuses one in a compound object's conjunct"
      $ deferred \_ →
          decodedAnalysis
            (peopleWith "People Mary saw Ann and whom left." annAndWhomJson)
            `shouldEqual` refused (compoundAt objectPath "whom")
              [ needsOne ]
    it "refuses one in a compound complement's conjunct"
      $ deferred \_ →
          decodedAnalysis
            (peopleWith "People Mary was who and Ann left." wasWhoAndAnnJson)
            `shouldEqual` refused (compoundAt complementPath "who")
              [ needsOne ]
    it "refuses one in a phrase on a compound subject's conjunct (R11)"
      $ deferred \_ →
          decodedAnalysis friendsOfWhom
            `shouldEqual` refused (compoundAt phraseObjectPath "whom")
              [ needsOne ]
    it "refuses one in a phrase on a compound object's conjunct (R11)"
      $ deferred \_ →
          decodedAnalysis
            ( peopleWith "People Mary saw Ann and friends of whom left."
                annAndFriendsJson
            )
            `shouldEqual` refused (compoundAt objectPhrasePath "whom")
              [ needsOne ]
    it "lets the joined refusal win inside a conjunct (R11, R9)"
      $ deferred \_ →
          decodedAnalysis
            ( peopleWith
                "People friends of whom and of Ann and Mary called left."
                (subjectJson friendsJoinedJson maryJson)
            )
            `shouldEqual` refused
              { path: clausePath <> "." <> joinedPath
              , expected: "a relative word in joined phrases is not drawn yet"
              , found: "\"whom\""
              }
              [ needsOne ]
    it "lets the appositive's refusal win inside a conjunct (R11)"
      $ deferred \_ →
          decodedAnalysis
            ( peopleWith "People Mary who and Ann called left."
                (subjectJson maryWhoJson annJson)
            )
            `shouldEqual` refused
              { path: clausePath <> "." <> appositivePath
              , expected: "a relative word here is not drawn yet"
              , found: "\"who\""
              }
              [ needsOne ]
    it "accepts a relative in a clause nested in a conjunct"
      $ deferred \_ →
          isRight
            ( decodedAnalysis
                (document "Mary and friends who called left." nestedJson)
            )
            `shouldEqual` true
    it "refuses one in the sentence's clause as belonging in a clause"
      $ deferred \_ →
          decodedAnalysis
            (document "Mary and who called." (subjectJson maryJson whoJson))
            `shouldEqual` refused
              { path: "alternatives[0].subject.conjuncts[1].head.relative"
              , expected: "a relative word belongs in a relative clause"
              , found: "\"who\""
              }
              []

-- | "People Mary and who called left.", the relative clause on "People",
-- | its only relative the second conjunct of its subject.
peopleMaryAndWho ∷ String
peopleMaryAndWho =
  peopleWith "People Mary and who called left." maryAndWhoJson

-- | Its refusals, as `pinnule check` reports them.
peopleMaryAndWhoFailures ∷ Array Failure
peopleMaryAndWhoFailures = [ compoundAt subjectSecondPath "who", needsOne ]

-- | "People friends of whom and Mary called left.", the relative clause's
-- | only relative in a phrase on its subject's first conjunct.
friendsOfWhom ∷ String
friendsOfWhom = peopleWith "People friends of whom and Mary called left."
  friendsOfWhomJson

-- | Its refusals, as `pinnule check` reports them.
friendsOfWhomFailures ∷ Array Failure
friendsOfWhomFailures = [ compoundAt phraseObjectPath "whom", needsOne ]
