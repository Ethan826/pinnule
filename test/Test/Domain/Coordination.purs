-- | The coordination types and the smart constructors of a nominal and a
-- | predicate (P2-T04 ruling 2): `shared` and `sharedObject` are refused
-- | on a single conjunct, and `sharedObject` beside a part's own object,
-- | each failure a value naming its path.
module Test.Domain.Coordination (coordinationSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), isRight)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant, inj)
import Domain.Grammar
  ( Predicate
  , PredicatePart
  , mkPredicate
  , predicateWords
  )
import Domain.Grammar.Coordination
  ( Compound(..)
  , CompoundErrors
  , CompoundFailure(..)
  , Joiner(..)
  , compoundFailurePath
  , compoundItems
  )
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier
  ( Nominal
  , NounPhrase
  , mkNominal
  , singleNominal
  )
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.NounWords (nominalWords)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

coordinationSpec ∷ Spec Unit
coordinationSpec = describe "coordination" do
  it "lists a compound's items in order" do
    NonEmptyArray.toArray (compoundItems friendAndFoe)
      `shouldEqual` [ noun "friend", noun "foe" ]
  it "refuses shared modifiers on a single conjunct, at shared" do
    nominalOf (Single (noun "wives")) [ Modifier.Article "The" ]
      `shouldEqual` refusedWith SharedOnSingle
  it "accepts shared modifiers on a coordination" do
    isRight (nominalOf friendAndFoe [ Modifier.Article "The" ])
      `shouldEqual` true
  it "refuses a shared object on a single part, at sharedObject" do
    predicateOf (Single (part "study" Nothing)) (Just grammar)
      `shouldEqual` refusedWith SharedObjectOnSingle
  it "refuses shared modifiers on a single part, at shared" do
    predicateWith (Single (part "study" Nothing)) Nothing [ rested ]
      `shouldEqual` refusedWith SharedOnSingle
  it "refuses a shared object beside each part's own object" do
    predicateOf
      (coordinated (part "study" (Just grammar)) (part "recite" Nothing))
      (Just grammar)
      `shouldEqual` refusedWith (SharedObjectBesideOwn 0)
  it "names each failure's path" do
    map compoundFailurePath
      [ SharedOnSingle, SharedObjectOnSingle, SharedObjectBesideOwn 1 ]
      `shouldEqual`
        [ "shared", "sharedObject", "conjuncts[1].directObject" ]
  it "counts a correlative and a written joiner, never an understood one" do
    nominalWords (single correlated)
      `shouldEqual` [ "Both", "friend", "and", "foe" ]
    nominalWords (single understood) `shouldEqual` [ "wives", "mothers" ]
  it "counts a predicate's parts, its shared object and its shared words" do
    map predicateWords
      ( predicateWith
          (coordinated (part "study" Nothing) (part "recite" Nothing))
          (Just grammar)
          [ rested ]
      )
      `shouldEqual` Right
        [ "study", "and", "recite", "grammar", "quietly" ]
  where
  friendAndFoe = Coordinated
    { first: noun "friend"
    , rest: NonEmptyArray.singleton
        { joiner: Conjunction "and", item: noun "foe" }
    , correlative: Nothing
    }
  correlated = Coordinated
    { first: noun "friend"
    , rest: NonEmptyArray.singleton
        { joiner: Conjunction "and", item: noun "foe" }
    , correlative: Just "Both"
    }
  understood = Coordinated
    { first: noun "wives"
    , rest: NonEmptyArray.singleton
        { joiner: Understood "and", item: noun "mothers" }
    , correlative: Nothing
    }
  single conjuncts = either' (nominalOf conjuncts [])
  grammar = singleNominal (noun "grammar")
  rested = VerbModifier.Adverb (Modifier.plainAdverb "quietly")

-- | A nominal, its error row closed so that results compare.
nominalOf
  ∷ Compound NounPhrase
  → Array Modifier.NounModifier
  → Either (Variant (CompoundErrors ())) Nominal
nominalOf conjuncts shared = mkNominal { conjuncts, shared }

predicateOf
  ∷ Compound PredicatePart
  → Maybe Nominal
  → Either (Variant (CompoundErrors ())) Predicate
predicateOf parts sharedObject = predicateWith parts sharedObject []

predicateWith
  ∷ Compound PredicatePart
  → Maybe Nominal
  → Array VerbModifier.VerbModifier
  → Either (Variant (CompoundErrors ())) Predicate
predicateWith parts sharedObject shared =
  mkPredicate { parts, sharedObject, shared }

refusedWith
  ∷ ∀ a
  . CompoundFailure
  → Either (Variant (CompoundErrors ())) a
refusedWith failure = Left (inj (Proxy ∷ Proxy "compoundFailure") failures)
  where
  failures = NonEmptyArray.singleton failure

-- | The nominal built, or a single "none" when it was refused, which no
-- | test expects.
either' ∷ Either (Variant (CompoundErrors ())) Nominal → Nominal
either' built = case built of
  Right nominal → nominal
  Left _ → singleNominal (noun "none")

coordinated ∷ ∀ a. a → a → Compound a
coordinated first second = Coordinated
  { first
  , rest: NonEmptyArray.singleton { joiner: Conjunction "and", item: second }
  , correlative: Nothing
  }

part ∷ String → Maybe Nominal → PredicatePart
part word directObject =
  { verb: { words: NonEmptyArray.singleton word, modifiers: [] }
  , directObject
  }

noun ∷ String → NounPhrase
noun word = { head: Head.Noun word, modifiers: [], appositive: Nothing }
