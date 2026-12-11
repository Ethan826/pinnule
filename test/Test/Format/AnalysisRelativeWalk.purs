-- | Where decoding counts relative words and refuses them (P3-T02b
-- | correction 3). F2: a relative clause's words are counted only at the
-- | head positions its decoders read, inside their depth limit, never by
-- | walking the JSON: a chain of 1,200 phrases gets the depth refusal at
-- | its path, and an unknown field holding a relative head is refused as
-- | unknown, adding no relative and hiding no missing one. F4: a relative
-- | word in an appositive's phrase's object is refused at its value, with
-- | or without a relative elsewhere in the clause and with a malformed
-- | field beside it. F5: a relative clause as an item of a verb's
-- | coordinated modifiers is refused as joined, at its value. A smart
-- | constructor's refusal at the clause itself is reported at the
-- | clause's path, with no full stop after it.
module Test.Format.AnalysisRelativeWalk
  ( analysisRelativeWalkSpec
  , deepPhrases
  , deepPhrasesFailure
  ) where

import Prelude

import Data.Array as Array
import Data.Foldable (fold)
import Format.Analysis.Coordination (joinedPath)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

type Failure = { path ∷ String, expected ∷ String, found ∷ String }

analysisRelativeWalkSpec ∷ Spec Unit
analysisRelativeWalkSpec =
  describe "Format.Analysis, relative words where decoders read them" do
    it "refuses 1,200 nested phrases at the depth limit, no more" $ deferred
      \_ → decodedAnalysis deepPhrases `shouldEqual` refused
        deepPhrasesFailure
        []
    it "refuses an unknown field holding a relative, counting none of it"
      $ deferred \_ → do
          decodedAnalysis (withBogus "{\"relative\":\"who\"}")
            `shouldEqual` refused unknownBogus []
          decodedAnalysis (withBogus "{\"pronoun\":\"I\"}")
            `shouldEqual` refused unknownBogus [ needsOne ]
    it "refuses a relative word in an appositive's phrase's object"
      $ deferred \_ → do
          decodedAnalysis (friendOfWhom "{\"pronoun\":\"I\"}" "\"of\"")
            `shouldEqual` refused (wordAt "subject") [ needsOne ]
          decodedAnalysis (friendOfWhom "{\"relative\":\"who\"}" "\"of\"")
            `shouldEqual` refused (wordAt "subject") []
    it "reports a malformed field beside the appositive's relative word"
      $ deferred \_ →
          decodedAnalysis (friendOfWhom "{\"relative\":\"who\"}" "7")
            `shouldEqual` refused
              { path: appositivePhrase "subject" <> ".preposition"
              , expected: "a string or an object"
              , found: "7"
              }
              [ wordAt "subject" ]
    it "joins a failure's path to the clause's, the clause's own alone"
      $ deferred \_ →
          map (joinedPath clausePath) [ "", "subject.head.relative" ]
            `shouldEqual`
              [ clausePath, clausePath <> ".subject.head.relative" ]
    it "refuses a relative clause among a verb's coordinated modifiers"
      $ deferred \_ →
          decodedAnalysis barkLoudlyAndWho `shouldEqual` refused
            { path: "alternatives[0].predicate.verb.modifiers[0].coordinated"
                <> ".conjuncts[1].relativeClause"
            , expected: "joined relative clauses are not drawn yet"
            , found: "an object"
            }
            []

document ∷ String → String → String
document sentence alternative = "{\"format\":2,\"sentence\":"
  <> show sentence
  <> ",\"alternatives\":["
  <> alternative
  <> "]}"

-- | "Dogs …  bark.", the relative clause given on "Dogs".
dogsBarkWith ∷ String → String
dogsBarkWith clause = "{\"subject\":{\"head\":{\"noun\":\"Dogs\"},"
  <> "\"modifiers\":[{\"relativeClause\":"
  <> clause
  <> "}]},\"predicate\":{\"verb\":{\"words\":[\"bark\"]}}}"

-- | The relative clause on the subject.
clausePath ∷ String
clausePath = "alternatives[0].subject.modifiers[0].relativeClause"

needsOne ∷ Failure
needsOne =
  { path: clausePath
  , expected: "a relative clause needs one relative word"
  , found: "an object"
  }

-- | "Dogs who lived bark.", its relative "who" before 1,200 phrases
-- | nested, each the object's modifier of the one before.
deepPhrases ∷ String
deepPhrases = document "Dogs who lived bark."
  ( dogsBarkWith
      ( "{\"subject\":{\"head\":{\"relative\":\"who\"}},\"predicate\":"
          <> "{\"verb\":{\"words\":[\"lived\"],\"modifiers\":["
          <> nested 1200
          <> "]}}}"
      )
  )
  where
  nested count = fold (Array.replicate count opening) <> "{\"adverb\":\"x\"}"
    <> fold (Array.replicate count closing)
  opening = "{\"phrase\":{\"preposition\":\"of\",\"object\":"
    <> "{\"head\":{\"noun\":\"x\"},\"modifiers\":["
  closing = "]}}}"

-- | The refusal of the first phrase deeper than the limit: the clause's
-- | verb's modifiers stand at level 1, one below the clause's modifier,
-- | a phrase's object's modifiers one below the phrase, and the limit is
-- | 32, so the 32nd object's modifier, at level 33, is refused.
deepPhrasesFailure ∷ Failure
deepPhrasesFailure =
  { path: clausePath <> ".predicate.verb.modifiers[0]"
      <> fold (Array.replicate 32 ".phrase.object.modifiers[0]")
  , expected: "modifiers nested at most 32 deep"
  , found: "nested deeper than 32"
  }

-- | "Dogs I lived bark.", the clause's subject given a field no subject
-- | has, holding the relative head given.
withBogus ∷ String → String
withBogus subjectHead = document "Dogs I lived bark."
  ( dogsBarkWith
      ( "{\"subject\":{\"head\":"
          <> subjectHead
          <> ",\"bogus\":{\"head\":{\"relative\":\"whom\"}}},"
          <> "\"predicate\":{\"verb\":{\"words\":[\"lived\"]}}}"
      )
  )

unknownBogus ∷ Failure
unknownBogus =
  { path: clausePath <> ".subject.bogus"
  , expected: "no such field"
  , found: "an object"
  }

-- | "Dogs that I, a friend of whom, saw bark.", the clause's subject
-- | head and the phrase's preposition given, the relative "whom" the
-- | object of a phrase on the appositive.
friendOfWhom ∷ String → String → String
friendOfWhom subjectHead preposition =
  document "Dogs I, a friend of whom, saw bark."
    ( dogsBarkWith
        ( "{\"subject\":{\"head\":"
            <> subjectHead
            <> ",\"appositive\":{\"head\":{\"noun\":\"friend\"},"
            <> "\"modifiers\":[{\"article\":\"a\"},{\"phrase\":"
            <> "{\"preposition\":"
            <> preposition
            <> ",\"object\":{\"head\":{\"relative\":\"whom\"}}}}]}},"
            <> "\"predicate\":{\"verb\":{\"words\":[\"saw\"]}}}"
        )
    )

-- | The phrase on the appositive of the clause's field given.
appositivePhrase ∷ String → String
appositivePhrase fieldName = clausePath <> "." <> fieldName
  <> ".appositive.modifiers[1].phrase"

-- | The relative word refused in the phrase on the appositive.
wordAt ∷ String → Failure
wordAt fieldName =
  { path: appositivePhrase fieldName <> ".object.head.relative"
  , expected: "a relative word here is not drawn yet"
  , found: "\"whom\""
  }

-- | "Dogs bark loudly and who lives.", a relative clause the second item
-- | of the verb's coordinated modifiers.
barkLoudlyAndWho ∷ String
barkLoudlyAndWho = document "Dogs bark loudly and who lives."
  ( "{\"subject\":{\"head\":{\"noun\":\"Dogs\"}},\"predicate\":{\"verb\":"
      <> "{\"words\":[\"bark\"],\"modifiers\":[{\"coordinated\":"
      <> "{\"conjuncts\":[{\"adverb\":\"loudly\"},{\"relativeClause\":"
      <> "{\"subject\":{\"head\":{\"relative\":\"who\"}},\"predicate\":"
      <> "{\"verb\":{\"words\":[\"lives\"]}}}}],"
      <> "\"joiners\":[{\"conjunction\":\"and\"}]}}]}}}"
  )
