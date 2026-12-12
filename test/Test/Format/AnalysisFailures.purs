-- | What JSON v2 refuses (P2-T01 rulings 2 to 5), each failure exact: its
-- | path, what was expected there and what was found. A category is
-- | accepted only where the grammar allows it, a key for a later tranche
-- | is named as not supported yet, a field nobody knows is refused, and a
-- | document of format 1 fails once, at its root.
module Test.Format.AnalysisFailures (analysisFailuresSpec) where

import Prelude

import Test.AnalysisJson (loveConquersWith, modifier, nounPhrase)
import Test.Deferred (deferred)
import Test.Format.AnalysisLater (analysisLaterSpec)
import Test.Format.AnalysisOutcome
  ( decodedAnalysis
  , failuresOf
  , refused
  , retired
  , unknown
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisFailuresSpec ∷ Spec Unit
analysisFailuresSpec = describe "refusals" do
  it "refuses a document of format 1 with one message at the root"
    (deferred refusesFormatOne)
  it "refuses any other format once, at the root, with its value"
    (deferred refusesOtherFormats)
  it "refuses an adverb under a noun, naming a noun's categories"
    (deferred refusesAdverbUnderNoun)
  it "refuses an article under a verb, naming a verb's categories"
    (deferred refusesArticleUnderVerb)
  it "refuses a category object of two keys, and of none"
    (deferred refusesKeyCounts)
  it "refuses a head of a category a head cannot have"
    (deferred refusesVerbHead)
  it "refuses an unknown field" (deferred refusesUnknownField)
  analysisLaterSpec
  it "refuses a wrong type" (deferred refusesWrongType)
  it "refuses a verb of no words" (deferred refusesEmptyVerb)
  it "refuses a verb written as format 1's bare array"
    (deferred refusesBareVerbArray)
  it "refuses an analysis of no alternatives"
    (deferred refusesNoAlternatives)
  it "reports three failures in different places, in document order"
    (deferred reportsThreeFailures)
  it "brackets a key that is not an identifier, so no two paths meet"
    (deferred bracketsKeys)
  it "refuses a document that is not an object"
    (deferred refusesNonObject)
  it "refuses text that is not JSON, at the document"
    (deferred refusesNonJson)
  where
  refusesFormatOne _ = do
    decodedAnalysis formatOne `shouldEqual` retired
    decodedAnalysis (withFormat "1") `shouldEqual` retired
  refusesOtherFormats _ = do
    decodedAnalysis (withFormat "3") `shouldEqual` unknown "3"
    decodedAnalysis (invalidWithFormat "3") `shouldEqual` unknown "3"
    decodedAnalysis (invalidWithFormat "\"2\"") `shouldEqual` unknown "\"2\""
    decodedAnalysis (invalidWithFormat "null") `shouldEqual` unknown "null"
    decodedAnalysis (invalidWithFormat "1") `shouldEqual` retired
  refusesAdverbUnderNoun _ =
    decodedAnalysis (loveConquersWith _ { subject = loveWith adverb })
      `shouldEqual` refused
        { path: "alternatives[0].subject.modifiers[0]"
        , expected: nounCategories
        , found: "the key \"adverb\""
        }
        []
  refusesArticleUnderVerb _ =
    decodedAnalysis (loveConquersWith _ { verb = conquersWith article })
      `shouldEqual` refused
        { path: "alternatives[0].predicate.verb.modifiers[0]"
        , expected: verbCategories
        , found: "the key \"article\""
        }
        []
  refusesKeyCounts _ = do
    decodedAnalysis (loveConquersWith _ { subject = loveWith twoKeys })
      `shouldEqual` refused
        { path: "alternatives[0].subject.modifiers[0]"
        , expected: nounCategories
        , found: "the keys \"article\" and \"adjective\""
        }
        []
    decodedAnalysis (loveConquersWith _ { subject = loveWith "{}" })
      `shouldEqual` refused
        { path: "alternatives[0].subject.modifiers[0]"
        , expected: nounCategories
        , found: "no key"
        }
        []
  refusesVerbHead _ =
    decodedAnalysis (loveConquersWith _ { subject = verbHead })
      `shouldEqual` refused
        { path: "alternatives[0].subject.head"
        , expected: "one key: \"noun\", \"pronoun\", \"name\", \"relative\" "
            <> "or \"understood\""
        , found: "the key \"verb\""
        }
        []
  refusesUnknownField _ =
    decodedAnalysis (loveConquersWith _ { subject = extraField })
      `shouldEqual` refused
        { path: "alternatives[0].subject.extra"
        , expected: "no such field"
        , found: "1"
        }
        []
  refusesWrongType _ =
    decodedAnalysis (loveConquersWith _ { sentence = "5" })
      `shouldEqual` refused
        { path: "sentence", expected: "a string", found: "5" }
        []
  refusesEmptyVerb _ =
    decodedAnalysis (loveConquersWith _ { verb = "{ \"words\": [] }" })
      `shouldEqual` refused
        { path: "alternatives[0].predicate.verb.words"
        , expected: "at least one word"
        , found: "an empty array"
        }
        []
  refusesBareVerbArray _ =
    decodedAnalysis (loveConquersWith _ { verb = "[ \"conquers\" ]" })
      `shouldEqual` refused
        { path: "alternatives[0].predicate.verb"
        , expected: "an object"
        , found: "an array"
        }
        []
  refusesNoAlternatives _ =
    decodedAnalysis noAlternatives `shouldEqual` refused
      { path: "alternatives"
      , expected: "at least one alternative"
      , found: "an empty array"
      }
      []
  reportsThreeFailures _ =
    decodedAnalysis (loveConquersWith threeFailures)
      `shouldEqual` refused
        { path: "sentence", expected: "a string", found: "5" }
        [ { path: "alternatives[0].subject.modifiers[0]"
          , expected: nounCategories
          , found: "the key \"adverb\""
          }
        , { path: "alternatives[0].predicate.directObject"
          , expected: "an object or null"
          , found: "\"x\""
          }
        ]
  bracketsKeys _ = do
    -- A key named head.noun under subject is not the noun of subject's
    -- head: it is written in brackets, as JSON escapes it.
    pathsOf (loveConquersWith _ { subject = dottedKey })
      `shouldEqual` [ "alternatives[0].subject[\"head.noun\"]" ]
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
  refusesNonObject _ =
    decodedAnalysis "[]" `shouldEqual` refused
      { path: "", expected: "an object", found: "an array" }
      []
  refusesNonJson _ = do
    map _.path (failuresOf (decodedAnalysis "{")) `shouldEqual` [ "" ]
    map _.expected (failuresOf (decodedAnalysis "{"))
      `shouldEqual` [ "JSON" ]
  nounCategories = "one key: \"article\", \"adjective\", \"noun\", "
    <> "\"phrase\", \"coordinated\", \"possessive\", \"relativeClause\" or "
    <> "\"relative\""
  verbCategories =
    "one key: \"adverb\", \"phrase\", \"coordinated\" or \"relative\""
  noAlternatives =
    """{ "format": 2, "sentence": "Love conquers.", "alternatives": [] }"""
  formatOne =
    """{ "sentence": "Love conquers.", "alternatives": [ { "subject": """
      <> """{ "head": { "word": "Love", "category": "noun" }, """
      <> """"modifiers": [] }, "predicate": { "verb": ["conquers"], """
      <> """"modifiers": [], "directObject": null } } ] }"""
  withFormat format = """{ "format": """ <> format
    <> """, "sentence": "Love conquers.", "alternatives": [ { "subject": """
    <> """{ "head": { "noun": "Love" } }, "predicate": { "verb": """
    <> """{ "words": ["conquers"] } } } ] }"""
  -- A body with three failures of its own: a sentence that is a number,
  -- no alternatives, and a field nobody knows.
  invalidWithFormat format = """{ "format": """ <> format
    <> """, "sentence": 5, "alternatives": [], "extra": 1 }"""
  loveWith item = "{ \"head\": { \"noun\": \"Love\" }, \"modifiers\": [ "
    <> item
    <> " ] }"
  conquersWith item = "{ \"words\": [ \"conquers\" ], \"modifiers\": [ "
    <> item
    <> " ] }"
  adverb = modifier "Love" "adverb"
  article = modifier "the" "article"
  twoKeys = "{ \"article\": \"The\", \"adjective\": \"cold\" }"
  verbHead = nounPhrase "Love" "verb" []
  extraField = "{ \"head\": { \"noun\": \"Love\" }, \"extra\": 1 }"
  threeFailures parts = parts
    { sentence = "5"
    , subject = loveWith adverb
    , object = ", \"directObject\": \"x\""
    }
  dottedKey = "{ \"head\": { \"noun\": \"Love\" }, \"head.noun\": \"Love\" }"
  -- The sentence's text, then one more field of the document.
  withRootField key parts =
    parts { sentence = "\"Love conquers.\", " <> key <> ": 1" }
  pathsOf text = map _.path (failuresOf (decodedAnalysis text))
