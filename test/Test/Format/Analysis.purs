-- | Decoding an analysis from JSON (T04 ruling 1): the format mirrors the
-- | grammar tree, every field is required, an unknown field is refused,
-- | and every failure names its path and what was expected there.
module Test.Format.Analysis (analysisSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Variant (Variant, inj, match)
import Domain.Grammar (Analysis)
import Format.Analysis (AnalysisErrors, decodeAnalysis)
import Format.Json (DecodeFailure)
import Test.Analyses (clearThinking, coldRain, loveConquers)
import Test.AnalysisJson
  ( clearThinkingJson
  , coldRainJson
  , loveConquersJson
  , loveConquersWith
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

type Outcome = Either (Variant (AnalysisErrors ())) Analysis

analysisSpec ∷ Spec Unit
analysisSpec = describe "Format.Analysis" do
  it "decodes each reference sentence to the analysis built by hand" do
    decodedAnalysis loveConquersJson `shouldEqual` Right loveConquers
    decodedAnalysis clearThinkingJson `shouldEqual` Right clearThinking
    decodedAnalysis coldRainJson `shouldEqual` Right coldRain
  it "refuses a missing field" do
    decodedAnalysis (loveConquersWith _ { subject = noModifiers })
      `shouldEqual` refused
        { path: "alternatives[0].subject.modifiers"
        , expected: "an array"
        , found: "nothing"
        }
        []
  it "refuses an unknown field" do
    decodedAnalysis (loveConquersWith _ { subject = extraField })
      `shouldEqual` refused
        { path: "alternatives[0].subject.extra"
        , expected: "no such field"
        , found: "1"
        }
        []
  it "refuses a wrong type" do
    decodedAnalysis (loveConquersWith _ { sentence = "5" })
      `shouldEqual` refused
        { path: "sentence", expected: "a string", found: "5" }
        []
  it "refuses an unknown head category" do
    decodedAnalysis (loveConquersWith _ { subject = verbHead })
      `shouldEqual` refused
        { path: "alternatives[0].subject.head.category"
        , expected: "\"noun\" or \"pronoun\""
        , found: "\"verb\""
        }
        []
  it "refuses an unknown modifier category" do
    decodedAnalysis (loveConquersWith _ { subject = determiner })
      `shouldEqual` refused
        { path: "alternatives[0].subject.modifiers[0].category"
        , expected: "\"article\", \"adjective\", \"noun\" or \"adverb\""
        , found: "\"determiner\""
        }
        []
  it "refuses a verb of no words" do
    decodedAnalysis (loveConquersWith _ { verb = "[]" })
      `shouldEqual` refused
        { path: "alternatives[0].predicate.verb"
        , expected: "at least one word"
        , found: "an empty array"
        }
        []
  it "refuses an analysis of no alternatives" do
    decodedAnalysis """{ "sentence": "Love conquers.", "alternatives": [] }"""
      `shouldEqual` refused
        { path: "alternatives"
        , expected: "at least one alternative"
        , found: "an empty array"
        }
        []
  it "reports three failures in different places, in document order" do
    decodedAnalysis (loveConquersWith threeFailures)
      `shouldEqual` refused
        { path: "sentence", expected: "a string", found: "5" }
        [ { path: "alternatives[0].subject.head.category"
          , expected: "\"noun\" or \"pronoun\""
          , found: "\"verb\""
          }
        , { path: "alternatives[0].predicate.directObject"
          , expected: "an object or null"
          , found: "\"x\""
          }
        ]
  it "brackets a key that is not an identifier, so no two paths meet" do
    -- A key named head.category under subject is not the category of
    -- subject's head: it is written in brackets, as JSON escapes it.
    pathsOf (loveConquersWith _ { subject = dottedKey })
      `shouldEqual` [ "alternatives[0].subject[\"head.category\"]" ]
    pathsOf (loveConquersWith (withRootField "\"\""))
      `shouldEqual` [ "[\"\"]" ]
    pathsOf (loveConquersWith (withRootField "\"a\\nb\""))
      `shouldEqual` [ "[\"a\\nb\"]" ]
    pathsOf (loveConquersWith (withRootField "\"say \\\"hi\\\"\""))
      `shouldEqual` [ "[\"say \\\"hi\\\"\"]" ]
    -- An identifier as jq writes one: a letter or "_", then letters,
    -- digits or "_".
    pathsOf (loveConquersWith (withRootField "\"_ok1\""))
      `shouldEqual` [ "_ok1" ]
    pathsOf (loveConquersWith (withRootField "\"1st\""))
      `shouldEqual` [ "[\"1st\"]" ]
    pathsOf (loveConquersWith (withRootField "\"a$\""))
      `shouldEqual` [ "[\"a$\"]" ]
    pathsOf (loveConquersWith (withRootField "\"é\""))
      `shouldEqual` [ "[\"é\"]" ]
  it "refuses a document that is not an object" do
    decodedAnalysis "[]" `shouldEqual` refused
      { path: "", expected: "an object", found: "an array" }
      []
  it "refuses text that is not JSON, at the document" do
    map _.path (failuresOf (decodedAnalysis "{")) `shouldEqual` [ "" ]
    map _.expected (failuresOf (decodedAnalysis "{"))
      `shouldEqual` [ "JSON" ]
  where
  noModifiers = """{ "head": { "word": "Love", "category": "noun" } }"""
  extraField =
    """{ "head": { "word": "Love", "category": "noun" }, "modifiers": [],"""
      <> """ "extra": 1 }"""
  verbHead =
    """{ "head": { "word": "Love", "category": "verb" }, "modifiers": [] }"""
  determiner =
    """{ "head": { "word": "Love", "category": "noun" }, "modifiers": """
      <> """[ { "word": "Love", "category": "determiner" } ] }"""
  threeFailures parts =
    parts { sentence = "5", subject = verbHead, object = "\"x\"" }
  dottedKey =
    """{ "head": { "word": "Love", "category": "noun" }, "modifiers": [],"""
      <> """ "head.category": "noun" }"""
  -- The sentence's text, then one more field of the document.
  withRootField key parts =
    parts { sentence = "\"Love conquers.\", " <> key <> ": 1" }
  pathsOf text = map _.path (failuresOf (decodedAnalysis text))

-- | `decodeAnalysis` with its error row closed.
decodedAnalysis ∷ String → Outcome
decodedAnalysis = decodeAnalysis

refused ∷ DecodeFailure → Array DecodeFailure → Outcome
refused first rest = Left
  ( inj (Proxy ∷ Proxy "undecodableAnalysis")
      (NonEmptyArray.cons' first rest)
  )

failuresOf ∷ Outcome → Array DecodeFailure
failuresOf outcome = case outcome of
  Left errors → listedFailures errors
  Right _ → []
  where
  listedFailures errors =
    match { undecodableAnalysis: NonEmptyArray.toArray } errors
