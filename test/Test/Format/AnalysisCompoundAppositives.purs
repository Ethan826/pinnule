-- | Compound appositives in JSON v2 (P2-T05b ruling 5): `"appositive"`
-- | holds a noun phrase or `{ "conjuncts", "joiners", "shared"? }`,
-- | accepted on a single subject, direct object or object of a
-- | preposition. Each host the table refuses is refused at its path as
-- | not drawn yet, and a compound appositive's levels count toward the
-- | depth limit as a simple one's do. The JSON is written in
-- | `Test.AppositiveJson`.
module Test.Format.AnalysisCompoundAppositives
  ( analysisCompoundAppositivesSpec
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), isRight)
import Data.Maybe (Maybe(..), fromMaybe)
import Data.Variant (Variant, inj)
import Domain.Grammar.Coordination (CompoundErrors, CompoundFailure(..))
import Domain.Grammar.Modifier (Nominal, NounPhrase, mkNominal)
import Domain.Grammar.Modifier as Modifier
import Test.AnalysisJson (loveConquersWith)
import Test.Analyses (analysisOf, clauseOf, phrase, validated, verb)
import Test.AppositiveAnalyses
  ( bare
  , compoundOf
  , lampOfLife
  , sailorsOfDover
  , withCompound
  )
import Test.AppositiveJson
  ( accepted
  , chainedConjunct
  , chainedShared
  , compoundJson
  , compoundOnSimple
  , compoundWithin
  , forkOnSubject
  , nestedPath
  , nounJson
  , objectForkWithCompound
  , phraseForkWithCompound
  , possessiveWithCompound
  , subjectForkWithCompound
  , subjectWith
  )
import Test.Compounds (conjunction, coordinatedOf)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.NameAnalyses (withAppositive)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

analysisCompoundAppositivesSpec ∷ Spec Unit
analysisCompoundAppositivesSpec =
  describe "Format.Analysis, compound appositives" do
    it "reads one on a subject, with the modifiers its conjuncts share"
      $ deferred \_ →
          decodedAnalysis (subjectWith (compoundJson sharedThe))
            `shouldEqual` Right
              ( analysisOf "Love conquers." []
                  ( clauseOf (withCompound aAndB (phrase "Love" []))
                      (verb "conquers" [])
                      Nothing
                      []
                  )
              )
    it "reads one on a direct object, a phrase's object, and in a conjunct"
      $ deferred \_ →
          map (isRight <<< decodedAnalysis) accepted
            `shouldEqual` [ true, true, true, true ]
    it "refuses one on a conjunct of a fork, at the conjunct's appositive"
      $ deferred \_ → do
          decodedAnalysis subjectForkWithCompound
            `shouldEqual` onConjunct "alternatives[0].subject.conjuncts[0]"
          decodedAnalysis objectForkWithCompound
            `shouldEqual` onConjunct
              "alternatives[0].predicate.directObject.conjuncts[1]"
          decodedAnalysis phraseForkWithCompound
            `shouldEqual` onConjunct
              ( "alternatives[0].subject.modifiers[0].phrase.object"
                  <> ".conjuncts[1]"
              )
    it "refuses one on a conjunct of a fork whatever else in it fails"
      $ deferred \_ →
          -- Review F5: its own joiners are missing, and it is refused
          -- unread, at its path, as not drawn yet.
          decodedAnalysis (forkOnSubject unjoined)
            `shouldEqual` onConjunct "alternatives[0].subject.conjuncts[0]"
    it "reads an appositive left out or written null as none (R2)"
      $ deferred \_ →
          map decodedAnalysis [ loveConquersWith identity, subjectWith "null" ]
            `shouldEqual` Array.replicate 2 (Right plainLove)
    it "refuses an appositive on a conjunct of a compound appositive"
      $ deferred \_ → do
          decodedAnalysis (subjectWith (compoundWithin (nounJson "x" "")))
            `shouldEqual` withinConjunct
          decodedAnalysis (subjectWith (compoundWithin (compoundJson "")))
            `shouldEqual` withinConjunct
    it "refuses an appositive on an appositive, simple or compound"
      $ deferred \_ → do
          decodedAnalysis (subjectWith compoundOnSimple)
            `shouldEqual` onAppositive
          decodedAnalysis (subjectWith (compoundJson appositiveOnCompound))
            `shouldEqual` onAppositive
    it "refuses a compound appositive on a possessive" $ deferred \_ →
      decodedAnalysis (loveConquersWith _ { subject = possessiveWithCompound })
        `shouldEqual` refused
          { path: "alternatives[0].subject.modifiers[0].possessive.appositive"
          , expected: "no appositive: an appositive on a possessive is not "
              <> "drawn yet"
          , found: "an object"
          }
          []
    it "refuses a correlative in a compound appositive" $ deferred \_ →
      decodedAnalysis (subjectWith (compoundJson correlated))
        `shouldEqual` refused
          { path: "alternatives[0].subject.appositive.correlative"
          , expected: "no correlative: a correlative in a compound "
              <> "appositive is not drawn yet"
          , found: "\"both\""
          }
          []
    it "validates C23 and S05: the conjuncts' words, not an understood joiner"
      $ deferred \_ →
          map (isRight <<< validated) [ lampOfLife, sailorsOfDover ]
            `shouldEqual` [ true, true ]
    it "refuses, built by hand, a compound appositive on a conjunct only"
      $ deferred \_ → do
          hostedBy (Just (withCompound aAndB (phrase "c" [])))
            `shouldEqual` Left
              ( inj (Proxy ∷ Proxy "compoundFailure")
                  (NonEmptyArray.singleton (CompoundAppositiveOnConjunct 1))
              )
          map (const unit)
            (hostedBy (Just (withAppositive (bare "x") (phrase "c" []))))
            `shouldEqual` Right unit
    it "counts a conjunct's and a shared modifier's levels toward the limit"
      $ deferred \_ → do
          map (isRight <<< decodedAnalysis)
            [ subjectWith (chainedConjunct 31), subjectWith (chainedShared 31) ]
            `shouldEqual` [ true, true ]
          decodedAnalysis (subjectWith (chainedConjunct 32)) `shouldEqual`
            tooDeep
              ( "alternatives[0].subject.appositive.conjuncts[0].modifiers[0]"
                  <> nestedPath 32
              )
          decodedAnalysis (subjectWith (chainedShared 32)) `shouldEqual`
            tooDeep
              ("alternatives[0].subject.appositive.shared[0]" <> nestedPath 32)
  where
  aAndB = compoundOf (bare "a")
    (NonEmptyArray.singleton (conjunction "and" (bare "b")))
    [ Modifier.Article "the" ]
  sharedThe = ", \"shared\": [ { \"article\": \"the\" } ]"
  unjoined = "{ \"conjuncts\": [ " <> nounJson "a" "" <> ", "
    <> nounJson "b" ""
    <> " ], \"joiners\": [] }"
  plainLove = analysisOf "Love conquers." []
    (clauseOf (phrase "Love" []) (verb "conquers" []) Nothing [])
  appositiveOnCompound = ", \"appositive\": " <> nounJson "x" ""
  correlated = ", \"correlative\": \"both\""
  onConjunct path = refused
    { path: path <> ".appositive"
    , expected: "a simple appositive: a compound appositive on a conjunct "
        <> "is not drawn yet"
    , found: "an object"
    }
    []
  withinConjunct = refused
    { path: "alternatives[0].subject.appositive.conjuncts[1].appositive"
    , expected: "no appositive: an appositive on a conjunct of a compound "
        <> "appositive is not drawn yet"
    , found: "an object"
    }
    []
  onAppositive = refused
    { path: "alternatives[0].subject.appositive.appositive"
    , expected: "no appositive: an appositive on an appositive is not "
        <> "drawn yet"
    , found: "an object"
    }
    []
  tooDeep path = refused
    { path
    , expected: "modifiers nested at most 32 deep"
    , found: "nested deeper than 32"
    }
    []

-- | A coordination of "d" and the noun phrase given, built by hand.
hostedBy
  ∷ Maybe NounPhrase → Either (Variant (CompoundErrors ())) Nominal
hostedBy second = mkNominal
  { conjuncts: coordinatedOf Nothing (phrase "d" [])
      (NonEmptyArray.singleton (conjunction "and" (fromMaybe noun second)))
  , shared: []
  }
  where
  noun = phrase "e" []
