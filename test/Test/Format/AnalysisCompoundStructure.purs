-- | A compound's structure is checked from its JSON alone (P2-T04 ruling
-- | 1; review round 1, F3): the count of conjuncts, the count of joiners
-- | against the gaps, an own object beside a shared one and a stray
-- | `head` or `verb` are each refused whatever else in the compound
-- | fails, so a document wrong in several places names every place.
module Test.Format.AnalysisCompoundStructure
  ( analysisCompoundStructureSpec
  ) where

import Prelude

import Test.CompoundJson (documentOf, nounJson, verbOnly)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisCompoundStructureSpec ∷ Spec Unit
analysisCompoundStructureSpec =
  describe "Format.Analysis, a compound's structure" do
    it "counts conjuncts and joiners whatever their items, with a stray head"
      (deferred countsSubject)
    it "refuses an own object beside the shared one whatever else fails"
      (deferred refusesOwnObject)
    it "counts a phrase's compound object's conjuncts whatever they hold"
      (deferred countsPhraseObject)
  where
  countsSubject _ =
    decodedAnalysis (documentOf badSubject (verbOnly "met"))
      `shouldEqual` refused
        { path: subject <> ".conjuncts[0].head"
        , expected: "one key: \"noun\", \"pronoun\", \"name\", \"relative\" "
            <> "or \"understood\""
        , found: "the key \"verb\""
        }
        [ { path: subject <> ".conjuncts"
          , expected: "two conjuncts or more"
          , found: "1 conjunct"
          }
        , { path: subject <> ".joiners"
          , expected: "0 joiners, one per gap"
          , found: "2 joiners"
          }
        , { path: subject <> ".head"
          , expected: "no such field"
          , found: "an object"
          }
        ]
  refusesOwnObject _ =
    decodedAnalysis (documentOf (nounJson "James") badPredicate)
      `shouldEqual` refused
        { path: predicate <> ".conjuncts[0].verb.words"
        , expected: "at least one word"
        , found: "an empty array"
        }
        [ { path: predicate <> ".joiners"
          , expected: "1 joiner, one per gap"
          , found: "0 joiners"
          }
        , { path: predicate <> ".conjuncts[1].directObject"
          , expected: "no object of its own beside the shared object"
          , found: "an object"
          }
        , { path: predicate <> ".verb"
          , expected: "no such field"
          , found: "an object"
          }
        ]
  countsPhraseObject _ =
    decodedAnalysis (documentOf (nounJson "James") badPhrase)
      `shouldEqual` refused
        { path: phraseObject <> ".conjuncts[0].modifiers[0]"
        , expected: "one key: \"article\", \"adjective\", \"noun\", "
            <> "\"phrase\", \"coordinated\", \"possessive\", "
            <> "\"relativeClause\" or \"relative\""
        , found: "the key \"adverb\""
        }
        [ { path: phraseObject <> ".conjuncts"
          , expected: "two conjuncts or more"
          , found: "1 conjunct"
          }
        ]
  subject = "alternatives[0].subject"
  predicate = "alternatives[0].predicate"
  phraseObject = predicate <> ".verb.modifiers[0].phrase.object"

-- | One conjunct whose head is a verb, two joiners and a stray head.
badSubject ∷ String
badSubject = "{ \"conjuncts\": [ { \"head\": { \"verb\": \"friend\" } } ],"
  <> " \"joiners\": [ { \"conjunction\": \"and\" },"
  <> " { \"conjunction\": \"or\" } ],"
  <> " \"head\": { \"noun\": \"foe\" } }"

-- | A part of no words, a part with its own object beside a shared one,
-- | no joiner and a stray verb.
badPredicate ∷ String
badPredicate = "{ \"conjuncts\": [ { \"verb\": { \"words\": [] } }, "
  <> "{ \"verb\": { \"words\": [ \"recite\" ] }, \"directObject\": "
  <> nounJson "poems"
  <> " } ], \"joiners\": [], \"sharedObject\": "
  <> nounJson "grammar"
  <> ", \"verb\": { \"words\": [ \"sing\" ] } }"

-- | A verb whose phrase's object is one conjunct holding an adverb.
badPhrase ∷ String
badPhrase = "{ \"verb\": { \"words\": [ \"met\" ], \"modifiers\": [ "
  <> "{ \"phrase\": { \"preposition\": \"in\", \"object\": "
  <> "{ \"conjuncts\": [ { \"head\": { \"noun\": \"Egypt\" }, "
  <> "\"modifiers\": [ { \"adverb\": \"far\" } ] } ], "
  <> "\"joiners\": [] } } } ] } }"
