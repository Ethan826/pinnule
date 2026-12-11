-- | The documents, paths and refusals `Test.Format.AnalysisRelativeCompound`
-- | decodes and `Test.Domain.RelativeCompound` builds in code (P3-T02b
-- | corrections 5 and 6, owner rulings R10 and R11): relative clauses on
-- | "People" whose relative words stand inside a conjunct of a compound
-- | part, each path from the relative clause's own.
module Test.Format.AnalysisRelativeCompoundJson
  ( Failure
  , appositivePath
  , clausePath
  , compoundAt
  , complementPath
  , document
  , joinedPath
  , needsOne
  , objectPath
  , objectPhrasePath
  , peopleWith
  , phraseObjectPath
  , subjectFirstPath
  , subjectSecondPath
  , subjectJson
  , annJson
  , maryJson
  , whoJson
  , annAndFriendsJson
  , annAndWhomJson
  , friendsJoinedJson
  , friendsOfWhomJson
  , maryAndWhoJson
  , maryWhoJson
  , nestedJson
  , wasWhoAndAnnJson
  , whoAndMaryJson
  ) where

import Prelude

type Failure = { path ∷ String, expected ∷ String, found ∷ String }

document ∷ String → String → String
document sentence alternative = "{\"format\":2,\"sentence\":"
  <> show sentence
  <> ",\"alternatives\":["
  <> alternative
  <> "]}"

-- | The relative clause given on "People", then "left".
peopleWith ∷ String → String → String
peopleWith sentence clause = document sentence
  ( "{\"subject\":{\"head\":{\"noun\":\"People\"},"
      <> "\"modifiers\":[{\"relativeClause\":"
      <> clause
      <> "}]},\"predicate\":{\"verb\":{\"words\":[\"left\"]}}}"
  )

clausePath ∷ String
clausePath = "alternatives[0].subject.modifiers[0].relativeClause"

needsOne ∷ Failure
needsOne =
  { path: clausePath
  , expected: "a relative clause needs one relative word"
  , found: "an object"
  }

-- | The compound refusal of the word at the path from the clause's own.
compoundAt ∷ String → String → Failure
compoundAt path word =
  { path: clausePath <> "." <> path
  , expected: "a relative word in a compound part is not drawn yet"
  , found: show word
  }

-- | Each path from a clause's own.
subjectFirstPath ∷ String
subjectFirstPath = "subject.conjuncts[0].head.relative"

subjectSecondPath ∷ String
subjectSecondPath = "subject.conjuncts[1].head.relative"

objectPath ∷ String
objectPath = "predicate.directObject.conjuncts[1].head.relative"

complementPath ∷ String
complementPath = "predicate.subjectiveComplement.conjuncts[0].head.relative"

phraseObjectPath ∷ String
phraseObjectPath =
  "subject.conjuncts[0].modifiers[0].phrase.object.head.relative"

objectPhrasePath ∷ String
objectPhrasePath = "predicate.directObject.conjuncts[1].modifiers[0]"
  <> ".phrase.object.head.relative"

joinedPath ∷ String
joinedPath = "subject.conjuncts[0].modifiers[0].coordinated.conjuncts[0]"
  <> ".phrase.object.head.relative"

appositivePath ∷ String
appositivePath = "subject.conjuncts[0].appositive.head.relative"

whoJson ∷ String
whoJson = "{\"head\":{\"relative\":\"who\"}}"

whomJson ∷ String
whomJson = "{\"head\":{\"relative\":\"whom\"}}"

maryJson ∷ String
maryJson = "{\"head\":{\"name\":[\"Mary\"]}}"

annJson ∷ String
annJson = "{\"head\":{\"name\":[\"Ann\"]}}"

-- | Two noun phrases joined by "and".
compoundJson ∷ String → String → String
compoundJson first second = "{\"conjuncts\":["
  <> first
  <> ","
  <> second
  <> "],\"joiners\":[{\"conjunction\":\"and\"}]}"

-- | A clause whose subject is the two noun phrases joined, then "called".
subjectJson ∷ String → String → String
subjectJson first second = "{\"subject\":"
  <> compoundJson first second
  <> ",\"predicate\":{\"verb\":{\"words\":[\"called\"]}}}"

-- | A phrase, its object's JSON given.
phraseJson ∷ String → String → String
phraseJson preposition object = "{\"phrase\":{\"preposition\":"
  <> show preposition
  <> ",\"object\":"
  <> object
  <> "}}"

-- | "friends", its modifiers' JSON given.
friendsWith ∷ String → String
friendsWith modifiers = "{\"head\":{\"noun\":\"friends\"},\"modifiers\":["
  <> modifiers
  <> "]}"

-- | "Mary saw …", the object's JSON given.
marySaw ∷ String → String
marySaw object = "{\"subject\":" <> maryJson
  <> ",\"predicate\":{\"verb\":{\"words\":[\"saw\"]},\"directObject\":"
  <> object
  <> "}}"

-- | "Mary and who called"
maryAndWhoJson ∷ String
maryAndWhoJson = subjectJson maryJson whoJson

-- | "who and Mary called"
whoAndMaryJson ∷ String
whoAndMaryJson = subjectJson whoJson maryJson

-- | "friends of whom and Mary called"
friendsOfWhomJson ∷ String
friendsOfWhomJson =
  subjectJson (friendsWith (phraseJson "of" whomJson)) maryJson

-- | "friends of whom and of Ann"
friendsJoinedJson ∷ String
friendsJoinedJson = friendsWith
  ( "{\"coordinated\":{\"conjuncts\":["
      <> phraseJson "of" whomJson
      <> ","
      <> phraseJson "of" annJson
      <> "],\"joiners\":[{\"conjunction\":\"and\"}]}}"
  )

-- | "Mary, who,"
maryWhoJson ∷ String
maryWhoJson = "{\"head\":{\"name\":[\"Mary\"]},\"appositive\":"
  <> whoJson
  <> "}"

-- | "Mary and friends who called left", the relative clause on the second
-- | conjunct of the sentence's subject.
nestedJson ∷ String
nestedJson = "{\"subject\":"
  <> compoundJson maryJson
    ( friendsWith
        ( "{\"relativeClause\":{\"subject\":"
            <> whoJson
            <> ",\"predicate\":{\"verb\":{\"words\":[\"called\"]}}}}"
        )
    )
  <> ",\"predicate\":{\"verb\":{\"words\":[\"left\"]}}}"

-- | "Mary saw Ann and whom"
annAndWhomJson ∷ String
annAndWhomJson = marySaw (compoundJson annJson whomJson)

-- | "Mary saw Ann and friends of whom"
annAndFriendsJson ∷ String
annAndFriendsJson =
  marySaw (compoundJson annJson (friendsWith (phraseJson "of" whomJson)))

-- | "Mary was who and Ann"
wasWhoAndAnnJson ∷ String
wasWhoAndAnnJson = "{\"subject\":" <> maryJson
  <> ",\"predicate\":{\"verb\":{\"words\":[\"was\"]},"
  <> "\"subjectiveComplement\":"
  <> compoundJson whoJson annJson
  <> "}}"
