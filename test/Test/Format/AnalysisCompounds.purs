-- | Compounds in JSON v2 (P2-T04 ruling 1): the `conjuncts` forms of a
-- | nominal and a predicate, their joiners, correlative, shared
-- | modifiers and shared object, and every failure at its path.
module Test.Format.AnalysisCompounds (analysisCompoundsSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Grammar (Sentence(..), Verb)
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier as Modifier
import Test.Compounds
  ( conjunction
  , coordinatedOf
  , nominalOf
  , partOf
  , predicateOf
  , single
  , understood
  )
import Test.CompoundJson (compound, documentOf, nounJson, partJson, verbOnly)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisCompoundsSpec ∷ Spec Unit
analysisCompoundsSpec = describe "Format.Analysis, compounds" do
  it "decodes a compound subject with a correlative and shared modifier"
    (deferred decodesCompoundSubject)
  it "decodes a compound predicate with a shared object"
    (deferred decodesCompoundPredicate)
  it "refuses fewer than two conjuncts, at conjuncts"
    (deferred refusesOneConjunct)
  it "refuses a joiner count other than one per gap, at joiners"
    (deferred refusesJoinerCount)
  it "refuses an empty shared list, at shared"
    (deferred refusesEmptyShared)
  it "refuses a shared object beside a part's own, at that part's object"
    (deferred refusesOwnBesideShared)
  it "refuses a joiner of another kind, and an unknown field"
    (deferred refusesJoinerKind)
  it "reports a stray head beside conjuncts with the conjuncts' own failure"
    (deferred reportsStrayHead)
  it "reports a stray verb beside a predicate's conjuncts"
    (deferred reportsStrayVerb)
  where
  decodesCompoundSubject _ =
    decodedAnalysis (documentOf bothAnxious (verbOnly "applauded"))
      `shouldEqual` Right
        { sentence: sentence
        , alternatives: NonEmptyArray.singleton
            ( SimpleSentence
                { subject: nominalOf
                    ( coordinatedOf (Just "Both") (noun "friend")
                        ( NonEmptyArray.cons' (understood "and" (noun "ally"))
                            [ conjunction "and" (noun "foe") ]
                        )
                    )
                    [ Modifier.Article "the" ]
                , predicate: predicateOf
                    (single' (partOf (verb "applauded") Nothing))
                    Nothing
                    []
                }
            )
        }
  decodesCompoundPredicate _ =
    decodedAnalysis (documentOf (nounJson "James") studyAndRecite)
      `shouldEqual` Right
        { sentence: sentence
        , alternatives: NonEmptyArray.singleton
            ( SimpleSentence
                { subject: single (noun "James")
                , predicate: predicateOf
                    ( coordinatedOf Nothing (partOf (verb "study") Nothing)
                        ( NonEmptyArray.singleton
                            (conjunction "and" (partOf (verb "recite") Nothing))
                        )
                    )
                    (Just (single (noun "grammar")))
                    []
                }
            )
        }
  refusesOneConjunct _ =
    decodedAnalysis
      (documentOf (compound [ nounJson "friend" ] "[]") (verbOnly "met"))
      `shouldEqual` refused
        { path: subject <> ".conjuncts"
        , expected: "two conjuncts or more"
        , found: "1 conjunct"
        }
        []
  refusesJoinerCount _ =
    decodedAnalysis
      (documentOf (compound friendFoe "[]") (verbOnly "met"))
      `shouldEqual` refused
        { path: subject <> ".joiners"
        , expected: "1 joiner, one per gap"
        , found: "0 joiners"
        }
        []
  refusesEmptyShared _ =
    decodedAnalysis
      (documentOf (withShared "[]") (verbOnly "met"))
      `shouldEqual` refused
        { path: subject <> ".shared"
        , expected: "one shared modifier or more"
        , found: "an empty array"
        }
        []
  refusesOwnBesideShared _ =
    decodedAnalysis (documentOf (nounJson "James") ownBesideShared)
      `shouldEqual` refused
        { path: "alternatives[0].predicate.conjuncts[1].directObject"
        , expected: "no object of its own beside the shared object"
        , found: "an object"
        }
        []
  refusesJoinerKind _ =
    decodedAnalysis
      ( documentOf
          ( "{ \"conjuncts\": " <> friendFoeList
              <> ", \"joiners\": [ { \"or\": \"and\" } ], \"extra\": 1 }"
          )
          (verbOnly "met")
      )
      `shouldEqual` refused
        { path: subject <> ".joiners[0]"
        , expected: "one key: \"conjunction\" or \"understood\""
        , found: "the key \"or\""
        }
        [ { path: subject <> ".extra", expected: "no such field", found: "1" } ]
  reportsStrayHead _ =
    decodedAnalysis
      ( documentOf
          ( "{ \"conjuncts\": [ " <> nounJson "friend" <> " ], \"joiners\": [],"
              <> " \"head\": { \"noun\": \"foe\" } }"
          )
          (verbOnly "met")
      )
      `shouldEqual` refused
        { path: subject <> ".conjuncts"
        , expected: "two conjuncts or more"
        , found: "1 conjunct"
        }
        [ { path: subject <> ".head"
          , expected: "no such field"
          , found: "an object"
          }
        ]
  reportsStrayVerb _ =
    decodedAnalysis
      ( documentOf (nounJson "James")
          ( "{ \"conjuncts\": [ " <> partJson "study" <> ", "
              <> partJson "recite"
              <> " ], \"joiners\": [ { \"conjunction\": \"and\" } ],"
              <> " \"verb\": { \"words\": [ \"sing\" ] } }"
          )
      )
      `shouldEqual` refused
        { path: "alternatives[0].predicate.verb"
        , expected: "no such field"
        , found: "an object"
        }
        []
  subject = "alternatives[0].subject"
  sentence = "Compounds are tested."
  single' item = Single item
  friendFoe = [ nounJson "friend", nounJson "foe" ]
  friendFoeList = "[ " <> nounJson "friend" <> ", " <> nounJson "foe" <> " ]"
  withShared shared = "{ \"conjuncts\": " <> friendFoeList
    <> ", \"joiners\": [ { \"conjunction\": \"and\" } ], \"shared\": "
    <> shared
    <> " }"
  bothAnxious = "{ \"conjuncts\": [ " <> nounJson "friend" <> ", "
    <> nounJson "ally"
    <> ", "
    <> nounJson "foe"
    <> " ], \"joiners\": [ { \"understood\": \"and\" },"
    <> " { \"conjunction\": \"and\" } ], \"correlative\": \"Both\","
    <> " \"shared\": [ { \"article\": \"the\" } ] }"
  studyAndRecite = "{ \"conjuncts\": [ " <> partJson "study" <> ", "
    <> partJson "recite"
    <> " ], \"joiners\": [ { \"conjunction\": \"and\" } ],"
    <> " \"sharedObject\": "
    <> nounJson "grammar"
    <> " }"
  ownBesideShared = "{ \"conjuncts\": [ " <> partJson "study" <> ", "
    <> "{ \"verb\": { \"words\": [ \"recite\" ] }, \"directObject\": "
    <> nounJson "poems"
    <> " } ], \"joiners\": [ { \"conjunction\": \"and\" } ],"
    <> " \"sharedObject\": "
    <> nounJson "grammar"
    <> " }"

noun ∷ String → Modifier.NounPhrase
noun word = { head: Head.Noun word, modifiers: [], appositive: Nothing }

verb ∷ String → Verb
verb word = { words: NonEmptyArray.singleton word, modifiers: [] }
