-- | P3-T01 correction 2, F2: `mkComplementedPredicate` refuses a compound
-- | appositive on a noun conjunct of a compound attribute, as `mkNominal`
-- | refuses one on a conjunct of a nominal (P2-T05b ruling 5), in each
-- | place an attribute stands: a subjective complement, an objective
-- | complement and a shared complement. One noun attribute may still carry
-- | a compound appositive, as one noun phrase may.
module Test.Domain.AttributeAppositives (attributeAppositivesSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), isRight)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant, inj)
import Domain.Grammar
  ( ComplementedPart
  , Predicate
  , mkComplementedPredicate
  )
import Domain.Grammar.Complement (Attribute, Complement(..))
import Domain.Grammar.Coordination (Compound(..), CompoundFailure(..))
import Domain.Grammar.Modifier (Appositive(..), singleNominal)
import Domain.Grammar.PredicateFailure
  ( ComplementPlace(..)
  , PredicateErrors
  , PredicateFailure(..)
  , predicateFailurePath
  )
import Domain.Grammar.Head as Head
import Test.Analyses (phrase)
import Test.ComplementAnalyses (adjectiveOf, attributesOf, nounOf, partWith)
import Test.Compounds (conjunction, coordinatedOf)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

type Built = Either (Variant (PredicateErrors ())) Predicate

attributeAppositivesSpec ∷ Spec Unit
attributeAppositivesSpec =
  describe "mkComplementedPredicate, appositives in attributes" do
    it "refuses one on a conjunct of a subjective complement" do
      single (partWith is Nothing (Just (Subjective wiseAndQueen))) Nothing
        `shouldEqual` refusedAt (PartSubjective Nothing)
      single (partWith is Nothing (Just (Subjective queenAndWise))) Nothing
        `shouldEqual` refusedAt0 (PartSubjective Nothing)
    it "refuses one on a conjunct of an objective complement" do
      single (partWith is object (Just (Objective wiseAndQueen))) Nothing
        `shouldEqual` refusedAt (PartObjective Nothing)
    it "refuses one on a conjunct of a part's own complement" do
      parts (partWith is Nothing (Just (Subjective wiseAndQueen)))
        (partWith is Nothing Nothing)
        Nothing
        `shouldEqual` refusedAt (PartSubjective (Just 0))
    it "refuses one on a conjunct of a shared complement" do
      parts (partWith is Nothing Nothing) (partWith is Nothing Nothing)
        (Just wiseAndQueen)
        `shouldEqual` refusedAt SharedAttributes
    it "names each place's path" do
      map predicateFailurePath
        [ AttributeRefused (PartSubjective Nothing) onSecond
        , AttributeRefused (PartObjective (Just 2)) onSecond
        , AttributeRefused SharedAttributes onSecond
        ]
        `shouldEqual`
          [ "subjectiveComplement.conjuncts[1].appositive"
          , "conjuncts[2].objectiveComplement.conjuncts[1].appositive"
          , "sharedComplement.conjuncts[1].appositive"
          ]
    it "accepts one on a noun attribute standing alone" do
      isRight
        ( single (partWith is Nothing (Just (Subjective (Single queen))))
            Nothing
        )
        `shouldEqual` true
  where
  is = { words: NonEmptyArray.singleton "is", modifiers: [] }
  object = Just (singleNominal (phrase "Victoria" []))
  wiseAndQueen = attributesOf (adjectiveOf "wise" []) queen
  queenAndWise = attributesOf queen (adjectiveOf "wise" [])
  onSecond = CompoundAppositiveOnConjunct 1
  refusedAt place = refusedWith (AttributeRefused place onSecond)
  refusedAt0 place =
    refusedWith (AttributeRefused place (CompoundAppositiveOnConjunct 0))

-- | "queen (ruler and judge)": a noun attribute with a compound
-- | appositive.
queen ∷ Attribute
queen = nounOf (withAppositive (phrase "queen" []))
  where
  withAppositive noun = noun { appositive = Just compound }
  compound = CompoundAppositive
    { first: { head: Head.Noun "ruler", modifiers: [] }
    , rest: NonEmptyArray.singleton
        (conjunction "and" { head: Head.Noun "judge", modifiers: [] })
    , shared: []
    }

single ∷ ComplementedPart → Maybe (Compound Attribute) → Built
single part sharedComplement = mkComplementedPredicate
  { parts: Single part, sharedObject: Nothing, sharedComplement, shared: [] }

parts
  ∷ ComplementedPart → ComplementedPart → Maybe (Compound Attribute) → Built
parts first second sharedComplement = mkComplementedPredicate
  { parts: coordinatedOf Nothing first
      (NonEmptyArray.singleton (conjunction "and" second))
  , sharedObject: Nothing
  , sharedComplement
  , shared: []
  }

refusedWith ∷ PredicateFailure → Built
refusedWith failure =
  Left
    (inj (Proxy ∷ Proxy "predicateFailure") (NonEmptyArray.singleton failure))
