-- | Relative clauses in JSON v2 (P3-T02b rulings 2 and 3): the reference
-- | rows decode to their hand-built analyses, and each refusal of ruling
-- | 3 names its path, what it found and its message, once, with a
-- | malformed field beside it reported too; nearby accepted cases decode.
module Test.Format.AnalysisRelatives (analysisRelativesSpec) where

import Prelude

import Data.Either (isRight)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, failuresOf, refused)
import Test.RelativeAnalyses
  ( dogThatBitTheMan
  , heDidWhatWasRight
  , sagesTheWorldSaw
  , theyThatTouchPitch
  )
import Test.RelativeJson
  ( d08
  , d15
  , d16
  , ds07
  , joined
  , noRelative
  , onAppositive
  , onCompound
  , outside
  , twoAntecedents
  , twoOnMan
  , twoOnManMalformed
  , twoRelatives
  , understoodNoAntecedent
  , understoodYou
  , wordInAppositive
  , wordInPossessive
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

type Failure = { path ∷ String, expected ∷ String, found ∷ String }

analysisRelativesSpec ∷ Spec Unit
analysisRelativesSpec = describe "Format.Analysis, relative clauses" do
  it "decodes a subject relative, understood words and a nested clause"
    $ deferred \_ → do
        decodedAnalysis d08 `shouldEqual` pure theyThatTouchPitch
        decodedAnalysis d15 `shouldEqual` pure sagesTheWorldSaw
        decodedAnalysis d16 `shouldEqual` pure heDidWhatWasRight
        decodedAnalysis ds07 `shouldEqual` pure dogThatBitTheMan
  it "refuses a second relative clause on one antecedent, unread, once"
    $ deferred \_ →
        decodedAnalysis twoOnMan `shouldEqual` refused twoOnOne []
  it "reports a malformed field beside the refused clause too"
    $ deferred \_ →
        failuresOf (decodedAnalysis twoOnManMalformed) `shouldEqual`
          [ { path: object <> ".modifiers[0]"
            , expected: modifierKeys
            , found: "the key \"adverb\""
            }
          , twoOnOne
          ]
  it "refuses a relative clause among coordinated modifiers"
    $ deferred \_ →
        decodedAnalysis joined `shouldEqual` refused
          { path: subject
              <> ".modifiers[0].coordinated.conjuncts[1].relativeClause"
          , expected: "joined relative clauses are not drawn yet"
          , found: "an object"
          }
          []
  it "refuses a relative clause on an appositive's head" $ deferred \_ →
    decodedAnalysis onAppositive `shouldEqual` refused
      { path: subject <> ".appositive.modifiers[0].relativeClause"
      , expected: "a relative clause on an appositive is not drawn yet"
      , found: "an object"
      }
      []
  it "refuses a relative word inside an appositive or a possessive"
    $ deferred \_ → do
        decodedAnalysis wordInAppositive `shouldEqual` refused
          (wordHere ".appositive.head.relative" "\"who\"")
          [ needsOne ]
        decodedAnalysis wordInPossessive `shouldEqual` refused
          ( (wordHere ".modifiers[0].possessive.head.relative" "\"whose\"")
              { expected = "write \"whose\" as { \"relative\": \"whose\" } "
                  <> "among the noun's modifiers"
              }
          )
          [ needsOne ]
  it "refuses a relative clause among a compound's shared modifiers"
    $ deferred \_ →
        decodedAnalysis onCompound `shouldEqual` refused
          { path: subject <> ".shared[0].relativeClause"
          , expected:
              "a relative clause on a compound antecedent is not drawn yet"
          , found: "an object"
          }
          []
  it "refuses a relative clause with no relative word, at the clause"
    $ deferred \_ → decodedAnalysis noRelative `shouldEqual` refused needsOne []
  it "refuses a second relative word, at it, written then understood"
    $ deferred \_ →
        decodedAnalysis twoRelatives `shouldEqual` refused
          { path: clausePredicate <> ".directObject.head.understood.relative"
          , expected: "a relative clause has one relative word"
          , found: "\"that\""
          }
          []
  it "refuses a relative word in the sentence's own clause" $ deferred \_ →
    decodedAnalysis outside `shouldEqual` refused
      { path: subject <> ".head.relative"
      , expected: "a relative word belongs in a relative clause"
      , found: "\"Who\""
      }
      []
  it "refuses an understood word but a relative or an antecedent"
    $ deferred \_ → do
        decodedAnalysis understoodYou `shouldEqual` refused
          (understoodAt ".head.understood.pronoun" "\"you\"")
          []
        decodedAnalysis understoodNoAntecedent `shouldEqual` refused
          (understoodAt ".head.understood.noun" "\"thing\"")
          []
  it "accepts relative clauses on two antecedents and a nested clause"
    $ deferred \_ → do
        isRight (decodedAnalysis twoAntecedents) `shouldEqual` true
        isRight (decodedAnalysis ds07) `shouldEqual` true

subject ∷ String
subject = "alternatives[0].subject"

object ∷ String
object = "alternatives[0].predicate.directObject"

-- | The predicate of the relative clause on the subject.
clausePredicate ∷ String
clausePredicate = subject <> ".modifiers[0].relativeClause.predicate"

twoOnOne ∷ Failure
twoOnOne =
  { path: object <> ".modifiers[2].relativeClause"
  , expected: "two relative clauses on one antecedent are not drawn yet"
  , found: "an object"
  }

needsOne ∷ Failure
needsOne =
  { path: subject <> ".modifiers[0].relativeClause"
  , expected: "a relative clause needs one relative word"
  , found: "an object"
  }

-- | A relative word refused in the relative clause on the subject, at the
-- | path given from its subject.
wordHere ∷ String → String → Failure
wordHere path found =
  { path: subject <> ".modifiers[0].relativeClause.subject" <> path
  , expected: "a relative word here is not drawn yet"
  , found
  }

understoodAt ∷ String → String → Failure
understoodAt path found =
  { path: subject <> path
  , expected: "an understood word here is not drawn yet"
  , found
  }

modifierKeys ∷ String
modifierKeys = "one key: \"article\", \"adjective\", \"noun\", \"phrase\", "
  <> "\"coordinated\", \"possessive\", \"relativeClause\" or \"relative\""
