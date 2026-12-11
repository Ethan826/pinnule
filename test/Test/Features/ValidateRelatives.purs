-- | Validation of relative words and relative clauses in analyses built
-- | in code (P3-T02b rulings 1 and 3): the sentence's own clause holds no
-- | relative word, and no relative clause stands where none is drawn yet,
-- | each refused at its path; an understood word is never counted as
-- | written, so a written "that" beside an understood "(that)" is counted
-- | once.
module Test.Features.ValidateRelatives (validateRelativesSpec) where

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
import Domain.Grammar.Coordination (Joiner(Conjunction))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( NounModifier(..)
  , plainAdjective
  , singleNominal
  )
import Domain.Grammar.Relative
  ( RelativeClause
  , RelativeErrors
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

validateRelativesSpec ∷ Spec Unit
validateRelativesSpec = describe "Features.Validate, relative words" do
  it "refuses a relative word in the sentence's own clause, at its path"
    $ deferred \_ →
        validated "Who left." (clause (single (Relative "Who")) "left" Nothing)
          `shouldEqual` refusedWith
            [ MisplacedRelative
                { alternative: 0
                , path: "subject.head.relative"
                , found: AdmittedWord
                }
            ]
  it "refuses a relative clause among coordinated modifiers, at its path"
    $ deferred \_ →
        validated "Big and who saw dogs bark."
          ( clause
              ( singleNominal
                  { head: Noun "dogs"
                  , modifiers:
                      [ Coordinate
                          { first: Adjective (plainAdjective "Big")
                          , rest: NonEmptyArray.singleton
                              { joiner: Conjunction "and"
                              , item: RelativeClause (relativeOf whoSaw)
                              }
                          , correlative: Nothing
                          }
                      ]
                  , appositive: Nothing
                  }
              )
              "bark"
              Nothing
          )
          `shouldEqual` refusedWith
            [ MisplacedRelative
                { alternative: 0
                , path: "subject.modifiers[0].coordinated.conjuncts[1]"
                , found: StrayClause
                }
            ]
  it "accepts a written that beside an understood (that), counted once"
    $ deferred \_ →
        isRight (validated "The dog that bit the man I saw ran." (dogRan unit))
          `shouldEqual` true
  it "refuses an analysis that matches only if the understood word counts"
    $ deferred \_ →
        validated "The dog that bit the man that I saw ran." (dogRan unit)
          `shouldEqual` refusedWith
            [ WordsMismatch { alternative: 0, missing: [ "that" ], surplus: [] }
            ]

type Validated = Either (Variant (ValidationErrors ())) ValidAnalysis

validated ∷ String → Clause → Validated
validated sentence found = validate (analysisOf sentence found)

analysisOf ∷ String → Clause → Analysis
analysisOf sentence found =
  { sentence, alternatives: NonEmptyArray.singleton (SimpleSentence found) }

refusedWith ∷ Array ValidationFailure → Validated
refusedWith failures = maybe' none refusal (NonEmptyArray.fromArray failures)
  where
  refusal found = Left (inj (Proxy ∷ Proxy "invalidAnalysis") found)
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

-- | "who saw"
whoSaw ∷ Clause
whoSaw = clause (single (Relative "who")) "saw" Nothing

-- | "The dog that bit the man (that) I saw ran.", the inner relative
-- | understood.
dogRan ∷ Unit → Clause
dogRan _ = clause
  ( singleNominal
      { head: Noun "dog"
      , modifiers: [ Article "The", RelativeClause (relativeOf thatBit) ]
      , appositive: Nothing
      }
  )
  "ran"
  Nothing
  where
  thatBit = clause (single (Relative "that")) "bit" (Just man)
  man = singleNominal
    { head: Noun "man"
    , modifiers: [ Article "the", RelativeClause (relativeOf iSaw) ]
    , appositive: Nothing
    }
  iSaw = clause (single (Pronoun "I")) "saw"
    (Just (single (Understood (Relative "that"))))

relativeOf ∷ Clause → RelativeClause
relativeOf inner = either refusedByMistake identity (mkRelativeClause inner)
  where
  refusedByMistake ∷ Variant (RelativeErrors ()) → RelativeClause
  refusedByMistake _ = unsafeCrashWith "a test built an invalid clause"
