-- | Relative words in joined phrases and in a coordinated predicate's
-- | shares, decoded (P3-T02b correction 4); `Test.Domain.RelativeJoined`
-- | builds the same in code, refused at the same paths. F1, owner ruling
-- | R9: a relative word as the object of a phrase that is an item of
-- | coordinated modifiers, a verb's or a noun's, at any depth inside the
-- | item, is refused at its value, "a relative word in joined phrases is
-- | not drawn yet"; a relative in a plain phrase beside joined phrases is
-- | accepted, and in the sentence's own clause one still belongs in a
-- | relative clause. F2: a clause's relative words are counted in tree
-- | order, the shared object before the shared modifiers, whatever order
-- | the fields are written in.
module Test.Format.AnalysisRelativeJoined
  ( analysisRelativeJoinedSpec
  , toWhomAndWithMary
  , toWhomAndWithMaryFailures
  , verbJoinedPath
  , nounJoinedPath
  , deeperJoinedPath
  , sharedModifierPath
  ) where

import Prelude

import Data.Either (isRight)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

type Failure = { path ∷ String, expected ∷ String, found ∷ String }

analysisRelativeJoinedSpec ∷ Spec Unit
analysisRelativeJoinedSpec =
  describe "Format.Analysis, relative words in joined phrases" do
    describe "owner ruling R9" do
      it "refuses a relative word in a verb's joined phrase, at its value"
        $ deferred \_ → decodedAnalysis toWhomAndWithMary
            `shouldEqual` refused firstJoined [ needsOne ]
      it "refuses a relative word in a noun's joined phrase, at its value"
        $ deferred \_ → decodedAnalysis (dogsWith whoSawFriendsJson)
            `shouldEqual` refused (joinedAt nounJoinedPath) []
      it "refuses a relative word deeper inside a joined phrase"
        $ deferred \_ →
            decodedAnalysis (dogsWith (iSpokeWith deeperJoinedJson))
              `shouldEqual` refused (joinedAt deeperJoinedPath) [ needsOne ]
      it "accepts a relative in a plain phrase beside joined phrases"
        $ deferred \_ →
            isRight (decodedAnalysis (dogsWith (iSpokeWith besideJoinedJson)))
              `shouldEqual` true
      it "refuses one in the sentence's clause as belonging in a clause"
        $ deferred \_ →
            decodedAnalysis
              (document "I spoke to whom and with Mary." toWhomJson)
              `shouldEqual` refused
                { path: "alternatives[0]." <> verbJoinedPath
                , expected: "a relative word belongs in a relative clause"
                , found: "\"whom\""
                }
                []
    describe "counted in tree order (correction 4, F2)" do
      it "refuses the shared modifier's relative after the shared object's"
        $ deferred \_ → decodedAnalysis (dogsWith sharedBothJson)
            `shouldEqual` refused
              { path: clausePath <> "." <> sharedModifierPath
              , expected: "a relative clause has one relative word"
              , found: "\"whom\""
              }
              []

-- | "Dogs I spoke to whom and with Mary bark.", the relative clause on
-- | "Dogs", its only relative in the first of two joined phrases.
toWhomAndWithMary ∷ String
toWhomAndWithMary = dogsWith toWhomJson

-- | Its refusals, as `pinnule check` reports them.
toWhomAndWithMaryFailures ∷ Array Failure
toWhomAndWithMaryFailures = [ firstJoined, needsOne ]

document ∷ String → String → String
document sentence alternative = "{\"format\":2,\"sentence\":"
  <> show sentence
  <> ",\"alternatives\":["
  <> alternative
  <> "]}"

-- | The relative clause given on "Dogs", then "bark".
dogsWith ∷ String → String
dogsWith clause = document "Dogs I spoke to whom and with Mary bark."
  ( "{\"subject\":{\"head\":{\"noun\":\"Dogs\"},"
      <> "\"modifiers\":[{\"relativeClause\":"
      <> clause
      <> "}]},\"predicate\":{\"verb\":{\"words\":[\"bark\"]}}}"
  )

clausePath ∷ String
clausePath = "alternatives[0].subject.modifiers[0].relativeClause"

needsOne ∷ Failure
needsOne =
  { path: clausePath
  , expected: "a relative clause needs one relative word"
  , found: "an object"
  }

-- | The joined refusal of "whom" at the path from the clause's own.
joinedAt ∷ String → Failure
joinedAt path =
  { path: clausePath <> "." <> path
  , expected: "a relative word in joined phrases is not drawn yet"
  , found: "\"whom\""
  }

firstJoined ∷ Failure
firstJoined = joinedAt verbJoinedPath

-- | Each path from a clause's own.
verbJoinedPath ∷ String
verbJoinedPath = "predicate.verb.modifiers[0].coordinated.conjuncts[0]"
  <> ".phrase.object.head.relative"

nounJoinedPath ∷ String
nounJoinedPath = "predicate.directObject.modifiers[0].coordinated"
  <> ".conjuncts[0].phrase.object.head.relative"

deeperJoinedPath ∷ String
deeperJoinedPath = "predicate.verb.modifiers[0].coordinated.conjuncts[0]"
  <> ".phrase.object.modifiers[0].phrase.object.head.relative"

sharedModifierPath ∷ String
sharedModifierPath = "predicate.shared[0].phrase.object.head.relative"

-- | A phrase, its object's JSON given.
phraseJson ∷ String → String → String
phraseJson preposition object = "{\"phrase\":{\"preposition\":"
  <> show preposition
  <> ",\"object\":"
  <> object
  <> "}}"

whomJson ∷ String
whomJson = "{\"head\":{\"relative\":\"whom\"}}"

maryJson ∷ String
maryJson = "{\"head\":{\"name\":[\"Mary\"]}}"

-- | Two items joined by "and".
joinedJson ∷ String → String → String
joinedJson first second = "{\"coordinated\":{\"conjuncts\":["
  <> first
  <> ","
  <> second
  <> "],\"joiners\":[{\"conjunction\":\"and\"}]}}"

-- | "I spoke …", the verb's modifiers given.
iSpokeWith ∷ String → String
iSpokeWith modifiers = "{\"subject\":{\"head\":{\"pronoun\":\"I\"}},"
  <> "\"predicate\":{\"verb\":{\"words\":[\"spoke\"],\"modifiers\":["
  <> modifiers
  <> "]}}}"

-- | "I spoke to whom and with Mary"
toWhomJson ∷ String
toWhomJson = iSpokeWith
  (joinedJson (phraseJson "to" whomJson) (phraseJson "with" maryJson))

-- | "to friends of whom and with Mary"
deeperJoinedJson ∷ String
deeperJoinedJson = joinedJson
  ( phraseJson "to"
      ( "{\"head\":{\"noun\":\"friends\"},\"modifiers\":["
          <> phraseJson "of" whomJson
          <> "]}"
      )
  )
  (phraseJson "with" maryJson)

-- | "to whom with Mary and with Ann"
besideJoinedJson ∷ String
besideJoinedJson = phraseJson "to" whomJson <> ","
  <> joinedJson (phraseJson "with" maryJson)
    (phraseJson "with" "{\"head\":{\"name\":[\"Ann\"]}}")

-- | "who saw friends of whom and of Mary"
whoSawFriendsJson ∷ String
whoSawFriendsJson = "{\"subject\":{\"head\":{\"relative\":\"who\"}},"
  <> "\"predicate\":{\"verb\":{\"words\":[\"saw\"]},\"directObject\":"
  <> "{\"head\":{\"noun\":\"friends\"},\"modifiers\":["
  <> joinedJson (phraseJson "of" whomJson) (phraseJson "of" maryJson)
  <> "]}}}"

-- | "I wrote and sang which with whom": a relative in the shared object
-- | and one in a shared modifier's phrase, the shared modifiers written
-- | before the shared object.
sharedBothJson ∷ String
sharedBothJson = "{\"subject\":{\"head\":{\"pronoun\":\"I\"}},"
  <> "\"predicate\":{\"conjuncts\":[{\"verb\":{\"words\":[\"wrote\"]}},"
  <> "{\"verb\":{\"words\":[\"sang\"]}}],"
  <> "\"joiners\":[{\"conjunction\":\"and\"}],"
  <> "\"shared\":["
  <> phraseJson "with" whomJson
  <> "],\"sharedObject\":{\"head\":{\"relative\":\"which\"}}}}"
