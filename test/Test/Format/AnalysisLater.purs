-- | Keys JSON v2 reserves for a later tranche (P2-T01 ruling 4): each is
-- | refused at its own path as not supported yet, which is not the
-- | failure of an unknown field.
module Test.Format.AnalysisLater (analysisLaterSpec) where

import Prelude

import Data.Foldable (for_)
import Test.AnalysisJson (loveConquersWith)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.Spec (Spec, it)
import Test.Spec.Assertions (shouldEqual)

analysisLaterSpec ∷ Spec Unit
analysisLaterSpec = do
  for_ laterKeys \{ text, path, found } →
    it ("names " <> path <> " as not supported yet") do
      decodedAnalysis text `shouldEqual` refused
        { path, expected: unsupported, found }
        []
  it "names every key of a coordinated nominal as not supported yet" do
    decodedAnalysis (loveConquersWith _ { subject = coordinatedSubject })
      `shouldEqual` refused
        { path: "alternatives[0].subject.conjuncts"
        , expected: unsupported
        , found: "an array"
        }
        [ { path: "alternatives[0].subject.joiners"
          , expected: unsupported
          , found: "an array"
          }
        ]
  where
  coordinatedSubject =
    "{ \"conjuncts\": [ { \"head\": { \"noun\": \"Love\" } } ],"
      <> " \"joiners\": [] }"

unsupported ∷ String
unsupported = "not supported yet (Phase 2)"

-- | One document per key the format names for a later tranche, with the
-- | path it must be refused at and what is found there.
laterKeys ∷ Array { text ∷ String, path ∷ String, found ∷ String }
laterKeys =
  [ { text: subjectWith (loveWithModifier phrase)
    , path: "alternatives[0].subject.modifiers[0].phrase"
    , found: "an object"
    }
  , { text: verbWith phrase
    , path: "alternatives[0].predicate.verb.modifiers[0].phrase"
    , found: "an object"
    }
  , { text: subjectWith (loveWithModifier possessive)
    , path: "alternatives[0].subject.modifiers[0].possessive"
    , found: "an object"
    }
  , { text: subjectWith (loveWithModifier coordinated)
    , path: "alternatives[0].subject.modifiers[0].coordinated"
    , found: "an object"
    }
  , { text: verbWith coordinated
    , path: "alternatives[0].predicate.verb.modifiers[0].coordinated"
    , found: "an object"
    }
  , { text: subjectWith (loveWithModifier wordObject)
    , path: "alternatives[0].subject.modifiers[0].adjective"
    , found: "an object"
    }
  , { text: verbWith adverbObject
    , path: "alternatives[0].predicate.verb.modifiers[0].adverb"
    , found: "an object"
    }
  , { text: subjectWith "{ \"head\": { \"name\": [ \"Love\" ] } }"
    , path: "alternatives[0].subject.head.name"
    , found: "an array"
    }
  , { text: subjectWith appositive
    , path: "alternatives[0].subject.appositive"
    , found: "an object"
    }
  , { text: loveConquersWith _ { object = ", \"conjuncts\": []" }
    , path: "alternatives[0].predicate.conjuncts"
    , found: "an array"
    }
  ]
  where
  subjectWith subject = loveConquersWith _ { subject = subject }
  verbWith item = loveConquersWith _ { verb = conquersWith item }
  conquersWith item =
    "{ \"words\": [ \"conquers\" ], \"modifiers\": [ " <> item <> " ] }"
  loveWithModifier item =
    "{ \"head\": { \"noun\": \"Love\" }, \"modifiers\": [ " <> item <> " ] }"
  phrase = "{ \"phrase\": {} }"
  possessive = "{ \"possessive\": { \"head\": { \"noun\": \"Love\" } } }"
  coordinated = "{ \"coordinated\": {} }"
  wordObject = "{ \"adjective\": { \"word\": \"true\" } }"
  adverbObject = "{ \"adverb\": { \"word\": \"now\" } }"
  appositive = "{ \"head\": { \"noun\": \"Love\" }, \"appositive\": {} }"
