-- | Understood heads in analyses built in code (P3-T02b ruling 1,
-- | correction 3, F3): only an understood relative pronoun, and an
-- | understood noun heading a noun phrase that holds a relative clause,
-- | are drawn in this tranche, as the decoder admits them. Both entry
-- | points refuse any other at its path, the key of the head it stands
-- | for: the sentence's (`validate`) and a relative clause's
-- | (`mkRelativeClause`). Refused: an understood pronoun subject, an
-- | understood noun with no relative clause, and an understood head
-- | inside an understood head.
module Test.Domain.RelativeUnderstood (relativeUnderstoodSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either, isRight)
import Data.Maybe (Maybe(..), maybe')
import Data.Variant (Variant, inj)
import Domain.Grammar
  ( Analysis
  , Clause
  , Nominal
  , Sentence(..)
  , simplePredicate
  )
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (NounModifier(..), singleNominal)
import Domain.Grammar.Relative
  ( RelativeClause
  , RelativeErrors
  , RelativeFailure(..)
  , mkRelativeClause
  )
import Domain.Grammar.RelativeWords (Found(..))
import Features.Validate
  ( ValidAnalysis
  , ValidationErrors
  , ValidationFailure(..)
  , validate
  )
import Partial.Unsafe (unsafeCrashWith)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

relativeUnderstoodSpec ∷ Spec Unit
relativeUnderstoodSpec = describe "Domain.Grammar, understood heads" do
  describe "the sentence's clause, validated" do
    it "refuses an understood pronoun subject, \"(you) Go.\"" $ deferred \_ →
      validated "Go."
        (clause (single (Understood (Pronoun "you"))) "Go" Nothing)
        `shouldEqual` misplaced "subject.head.understood.pronoun"
    it "refuses an understood noun with no relative clause" $ deferred \_ →
      validated "He did." (heDid (single (Understood (Noun "thing"))))
        `shouldEqual` misplaced "predicate.directObject.head.understood.noun"
    it "refuses an understood head inside an understood head" $ deferred \_ →
      validated "He did." (heDid (single (Understood (Understood thing))))
        `shouldEqual` misplaced
          "predicate.directObject.head.understood.understood"
    it "accepts an understood noun as a relative clause's antecedent"
      $ deferred \_ →
          isRight (validated "He did what was right." (heDid (thingWhat unit)))
            `shouldEqual` true
  describe "a relative clause, built by its smart constructor" do
    it "refuses an understood head inside an understood relative" do
      mkRelativeClause
        ( clause (single (Understood (Understood (Relative "that")))) "saw"
            Nothing
        )
        `shouldEqual` refusedWith
          [ UnderstoodHere "subject.head.understood.understood"
          , NoRelativeWord
          ]
    it "refuses an understood pronoun beside its relative word" do
      mkRelativeClause
        (clause whoSubject "saw" (Just (single (Understood (Pronoun "you")))))
        `shouldEqual` refusedWith
          [ UnderstoodHere "predicate.directObject.head.understood.pronoun" ]
    it "refuses an understood noun with no relative clause" do
      mkRelativeClause
        (clause whoSubject "saw" (Just (single (Understood (Noun "thing")))))
        `shouldEqual` refusedWith
          [ UnderstoodHere "predicate.directObject.head.understood.noun" ]
    it "accepts an understood relative and an understood antecedent" do
      isRight
        ( mkRelativeClause
            (clause whoSubject "did" (Just (thingWhat unit)))
        ) `shouldEqual` true
      isRight
        ( mkRelativeClause
            ( clause (single (Pronoun "I")) "saw"
                (Just (single (Understood (Relative "that"))))
            )
        ) `shouldEqual` true

type Validated = Either (Variant (ValidationErrors ())) ValidAnalysis

type Refused = Either (Variant (RelativeErrors ())) RelativeClause

thing ∷ Head
thing = Noun "thing"

validated ∷ String → Clause → Validated
validated sentence found = validate (analysisOf sentence found)

analysisOf ∷ String → Clause → Analysis
analysisOf sentence found =
  { sentence, alternatives: NonEmptyArray.singleton (SimpleSentence found) }

-- | The sentence refused for the one understood head at the path.
misplaced ∷ String → Validated
misplaced path = Left
  ( inj (Proxy ∷ Proxy "invalidAnalysis")
      ( NonEmptyArray.singleton
          (MisplacedRelative { alternative: 0, path, found: StrayUnderstood })
      )
  )

refusedWith ∷ Array RelativeFailure → Refused
refusedWith failures = maybe' none refusal (NonEmptyArray.fromArray failures)
  where
  refusal found = Left (inj (Proxy ∷ Proxy "relativeFailure") found)
  none _ = unsafeCrashWith "a test expected a refusal with no failure"

single ∷ Head → Nominal
single word = singleNominal { head: word, modifiers: [], appositive: Nothing }

clause ∷ Nominal → String → Maybe Nominal → Clause
clause subject verb directObject =
  { subject
  , predicate: simplePredicate
      { verb: { words: NonEmptyArray.singleton verb, modifiers: [] }
      , directObject
      }
  }

whoSubject ∷ Nominal
whoSubject = single (Relative "who")

-- | "He did …", the object given.
heDid ∷ Nominal → Clause
heDid object = clause (single (Pronoun "He")) "did" (Just object)

-- | "(thing) what was right"
thingWhat ∷ Unit → Nominal
thingWhat _ = singleNominal
  { head: Understood thing
  , modifiers: [ RelativeClause (relativeOf whatWas) ]
  , appositive: Nothing
  }
  where
  whatWas = clause (single (Relative "what")) "was"
    (Just (single (Noun "right")))

relativeOf ∷ Clause → RelativeClause
relativeOf inner = either refusedByMistake identity (mkRelativeClause inner)
  where
  refusedByMistake ∷ Variant (RelativeErrors ()) → RelativeClause
  refusedByMistake _ = unsafeCrashWith "a test built an invalid clause"
