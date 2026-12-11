-- | An understood head's word held to the rules a written word meets,
-- | and still never compared with the sentence (P3-T02b correction 5,
-- | F3). Decoded, an empty understood relative, one holding whitespace
-- | and an empty understood antecedent noun are each refused at their
-- | path; built in code, validation reports each as a malformed word, a
-- | word ending in a comma too. A well-formed understood word still
-- | decodes and validates.
module Test.Features.ValidateUnderstoodWord
  ( validateUnderstoodWordSpec
  , emptyUnderstood
  , emptyUnderstoodFailure
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either, isRight)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant, inj)
import Domain.Grammar (Analysis, Clause, Nominal)
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (NounModifier(..), singleNominal)
import Features.Validate
  ( ValidAnalysis
  , ValidationErrors
  , ValidationFailure(..)
  , validate
  )
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.RelativeBuilders
  ( adjectiveComplement
  , analysisOf
  , clauseOf
  , clauseOn
  , nameOf
  , nounPhrase
  , partOf
  , single
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

type Failure = { path ∷ String, expected ∷ String, found ∷ String }

type Validated = Either (Variant (ValidationErrors ())) ValidAnalysis

validateUnderstoodWordSpec ∷ Spec Unit
validateUnderstoodWordSpec =
  describe "an understood head's word, held as a written one is" do
    describe "decoded, refused at its path" do
      it "refuses an empty understood relative" $ deferred \_ →
        decodedAnalysis emptyUnderstood
          `shouldEqual` refused emptyUnderstoodFailure []
      it "refuses an understood relative holding whitespace" $ deferred \_ →
        decodedAnalysis (personCalled "th at")
          `shouldEqual` refused (understoodAt relativePath "th at") []
      it "refuses an empty understood antecedent noun" $ deferred \_ →
        decodedAnalysis (heDidJson "")
          `shouldEqual` refused (understoodAt nounPath "") []
      it "decodes and validates a well-formed understood word" $ deferred \_ →
        map (either (const false) (isRight <<< validate) <<< decodedAnalysis)
          [ personCalled "that", heDidJson "thing" ]
          `shouldEqual` [ true, true ]
    describe "built in code, validated" do
      it "reports an empty understood relative as malformed" $ deferred \_ →
        validate (personCalledBuilt "")
          `shouldEqual` malformed ""
      it "reports one holding whitespace as malformed" $ deferred \_ →
        validate (personCalledBuilt "th at")
          `shouldEqual` malformed "th at"
      it "reports one ending in a comma as malformed" $ deferred \_ →
        validate (personCalledBuilt "that,")
          `shouldEqual` malformed "that,"
      it "reports an empty understood antecedent noun as malformed"
        $ deferred \_ →
            validate (heDidBuilt "") `shouldEqual` malformed ""
      it "validates a well-formed understood word, not compared"
        $ deferred \_ →
            map isRight
              [ validate (personCalledBuilt "that")
              , validate (heDidBuilt "thing")
              ]
              `shouldEqual` [ true, true ]

-- | "The person Mary called left.", its understood relative empty.
emptyUnderstood ∷ String
emptyUnderstood = personCalled ""

-- | Its refusal, as `pinnule check` reports it.
emptyUnderstoodFailure ∷ Failure
emptyUnderstoodFailure = understoodAt relativePath ""

understoodAt ∷ String → String → Failure
understoodAt path word =
  { path
  , expected: "a word: not empty, with no whitespace, ending in no "
      <> "punctuation but one period"
  , found: show word
  }

relativePath ∷ String
relativePath = "alternatives[0].subject.modifiers[1].relativeClause"
  <> ".predicate.directObject.head.understood.relative"

nounPath ∷ String
nounPath = "alternatives[0].predicate.directObject.head.understood.noun"

document ∷ String → String → String
document sentence alternative = "{\"format\":2,\"sentence\":"
  <> show sentence
  <> ",\"alternatives\":["
  <> alternative
  <> "]}"

-- | "The person Mary called left.", the understood relative's word given.
personCalled ∷ String → String
personCalled word = document "The person Mary called left."
  ( "{\"subject\":{\"head\":{\"noun\":\"person\"},\"modifiers\":"
      <> "[{\"article\":\"The\"},{\"relativeClause\":{\"subject\":"
      <> "{\"head\":{\"name\":[\"Mary\"]}},\"predicate\":{\"verb\":"
      <> "{\"words\":[\"called\"]},\"directObject\":{\"head\":"
      <> "{\"understood\":{\"relative\":"
      <> show word
      <> "}}}}}}]},\"predicate\":{\"verb\":{\"words\":[\"left\"]}}}"
  )

-- | "He did what was right.", the understood antecedent's word given.
heDidJson ∷ String → String
heDidJson word = document "He did what was right."
  ( "{\"subject\":{\"head\":{\"pronoun\":\"He\"}},\"predicate\":{\"verb\":"
      <> "{\"words\":[\"did\"]},\"directObject\":{\"head\":{\"understood\":"
      <> "{\"noun\":"
      <> show word
      <> "}},\"modifiers\":[{\"relativeClause\":{\"subject\":{\"head\":"
      <> "{\"relative\":\"what\"}},\"predicate\":{\"verb\":{\"words\":"
      <> "[\"was\"]},\"subjectiveComplement\":{\"adjective\":\"right\"}}}}]}}}"
  )

-- | `personCalled`, built in code.
personCalledBuilt ∷ String → Analysis
personCalledBuilt word = analysisOf "The person Mary called left."
  (clauseOf person (partOf [ "left" ] [] Nothing Nothing))
  where
  person = singleNominal
    ( nounPhrase (Noun "person")
        [ Article "The", clauseOn maryCalled ]
    )

  maryCalled ∷ Clause
  maryCalled = clauseOf (single (nameOf [ "Mary" ]) [])
    ( partOf [ "called" ] []
        (Just (single (Understood (Relative word)) []))
        Nothing
    )

-- | `heDidJson`, built in code.
heDidBuilt ∷ String → Analysis
heDidBuilt word = analysisOf "He did what was right."
  ( clauseOf (single (Pronoun "He") [])
      (partOf [ "did" ] [] (Just thing) Nothing)
  )
  where
  thing ∷ Nominal
  thing = single (Understood (Noun word)) [ clauseOn whatWas ]
  whatWas = clauseOf (single (Relative "what") [])
    (partOf [ "was" ] [] Nothing (Just (adjectiveComplement "right")))

-- | The sentence refused for the one malformed word.
malformed ∷ String → Validated
malformed word = Left
  ( inj (Proxy ∷ Proxy "invalidAnalysis")
      (NonEmptyArray.singleton (MalformedWord { alternative: 0, word }))
  )
