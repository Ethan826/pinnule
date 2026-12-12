-- | Relative possessives and relative adverbs built in code (P3-T02c
-- | rulings 1 and 3), held by `mkRelativeClause` as the decoder holds
-- | them (`Test.Format.AnalysisPossessiveAdverbs`), at the same paths from
-- | the clause: "whose" admitted among its clause's own subject's
-- | modifiers and "where" among its own single verb's, each counted as
-- | the clause's one relative word; each refused elsewhere with its own
-- | failure, after R9's, the appositive's and R11's; and, in the
-- | sentence's own clause, found as belonging in a relative clause.
module Test.Domain.RelativePossessiveAdverb (relativePossessiveAdverbSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either)
import Data.Maybe (Maybe(..))
import Data.Variant (Variant, inj)
import Domain.Grammar (Clause)
import Domain.Grammar.Coordination (Joiner(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( NounModifier(..)
  , plainAdjective
  , plainAdverb
  )
import Domain.Grammar.Relative
  ( RelativeClause
  , RelativeErrors
  , RelativeFailure(..)
  , mkRelativeClause
  )
import Domain.Grammar.RelativeWords (Found(..), clausePlaces)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Deferred (deferred)
import Test.PossessiveAdverbClauses
  ( conjunctOnSubject
  , iSaw
  , inAppositive
  , menSleep
  , objectParts
  , ofWhose
  , possessed
  , sharedOnSubject
  , twoParts
  , whoseOwner
  , whoseSleeps
  , withHead
  )
import Test.RelativeBuilders (clauseOn, refusedByMistake)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

type Refused = Either (Variant (RelativeErrors ())) RelativeClause

relativePossessiveAdverbSpec ∷ Spec Unit
relativePossessiveAdverbSpec =
  describe "\"whose\", \"where\" and \"when\", built in code" do
    it "admits \"whose\" on the subject and \"where\" on the verb"
      $ deferred \_ → do
          isAccepted (whoseOwner [] []) `shouldEqual` true
          isAccepted (menSleep [ where_ ]) `shouldEqual` true
          isAccepted (whoseOwner [ RelativePossessive "Whose" ] [])
            `shouldEqual` true
          isAccepted (menSleep [ VerbModifier.RelativeAdverb "WHEN" ])
            `shouldEqual` true
    it "refuses \"whose\" elsewhere, at its value, and needs a word"
      $ deferred \_ → do
          mkRelativeClause (iSaw [ whose ]) `shouldEqual` refusedWith
            [ WhoseHere "predicate.directObject.modifiers[0].relative"
            , NoRelativeWord
            ]
          mkRelativeClause (sharedOnSubject [ whose ]) `shouldEqual`
            refusedWith
              [ WhoseHere "subject.shared[0].relative", NoRelativeWord ]
          mkRelativeClause (ofWhose [ whose ]) `shouldEqual` refusedWith
            [ WhoseHere
                "subject.modifiers[0].phrase.object.modifiers[0].relative"
            , NoRelativeWord
            ]
    it "refuses \"whose\" on a compound predicate's own or shared object"
      $ deferred \_ → do
          mkRelativeClause (objectParts false [ whose ]) `shouldEqual`
            refusedWith
              [ WhoseHere
                  "predicate.conjuncts[0].directObject.modifiers[0].relative"
              , NoRelativeWord
              ]
          mkRelativeClause (objectParts true [ whose ]) `shouldEqual`
            refusedWith
              [ WhoseHere "predicate.sharedObject.modifiers[0].relative"
              , NoRelativeWord
              ]
    it "lets R11 win in a conjunct, R9 in joined items"
      $ deferred \_ → do
          mkRelativeClause (conjunctOnSubject [ whose ]) `shouldEqual`
            refusedWith
              [ RelativeWordCompound
                  "subject.conjuncts[0].modifiers[0].relative"
              , NoRelativeWord
              ]
          mkRelativeClause (whoseOwner [ joinedNoun ] []) `shouldEqual`
            refusedWith
              [ RelativeWordJoined
                  "subject.modifiers[0].coordinated.conjuncts[0].relative"
              , NoRelativeWord
              ]
          mkRelativeClause (menSleep [ joinedVerb ]) `shouldEqual`
            refusedWith
              [ RelativeWordJoined
                  "predicate.verb.modifiers[0].coordinated.conjuncts[0]\
                  \.relative"
              , NoRelativeWord
              ]
    it "refuses \"where\" on a compound predicate, a part's or shared"
      $ deferred \_ → do
          mkRelativeClause (twoParts [ where_ ] []) `shouldEqual` refusedWith
            [ AdverbOnCompound
                "predicate.conjuncts[0].verb.modifiers[0].relative"
            , NoRelativeWord
            ]
          mkRelativeClause (twoParts [] [ where_ ]) `shouldEqual` refusedWith
            [ AdverbOnCompound "predicate.shared[0].relative"
            , NoRelativeWord
            ]
    it "words \"whose\" as a possessive's head; another word as before"
      $ deferred \_ → do
          mkRelativeClause (possessed "whose") `shouldEqual` refusedWith
            [ WhoseAsPossessive
                "subject.modifiers[0].possessive.head.relative"
            , NoRelativeWord
            ]
          mkRelativeClause (possessed "which") `shouldEqual` refusedWith
            [ RelativeWordHere "subject.modifiers[0].possessive.head.relative"
            , NoRelativeWord
            ]
    it "lets the appositive's refusal win inside an appositive"
      $ deferred \_ →
          mkRelativeClause inAppositive `shouldEqual` refusedWith
            [ RelativeWordHere "subject.appositive.modifiers[0].relative"
            , NoRelativeWord
            ]
    it "refuses a second relative word, at the second in tree order"
      $ deferred \_ → do
          mkRelativeClause (whoseOwner [] [] # withHead (Relative "who"))
            `shouldEqual` refusedWith
              [ SecondRelativeWord "subject.modifiers[0].relative" ]
          mkRelativeClause (whoseSleeps [ where_ ]) `shouldEqual` refusedWith
            [ SecondRelativeWord "predicate.verb.modifiers[0].relative" ]
    it "counts a nested clause's word for the nested clause alone"
      $ deferred \_ →
          mkRelativeClause (iSaw [ clauseOn (menSleep [ where_ ]) ])
            `shouldEqual` refusedWith [ NoRelativeWord ]
    it "finds each in the sentence's own clause, for validation"
      $ deferred \_ → do
          map _.found (clausePlaces (whoseOwner [] []))
            `shouldEqual` [ AdmittedWord ]
          map _.found (clausePlaces (menSleep [ where_ ]))
            `shouldEqual` [ AdmittedWord ]
          map _.found (clausePlaces (possessed "Whose"))
            `shouldEqual` [ PossessiveWhose ]
          map _.found (clausePlaces (twoParts [ where_ ] []))
            `shouldEqual` [ CompoundAdverb ]
          map _.found (clausePlaces (iSaw [ whose ]))
            `shouldEqual` [ StrayWhose ]
  where
  whose = RelativePossessive "whose"
  where_ = VerbModifier.RelativeAdverb "where"
  joinedNoun = Coordinate
    { first: whose
    , rest: NonEmptyArray.singleton
        { joiner: Conjunction "and", item: Adjective (plainAdjective "old") }
    , correlative: Nothing
    }
  joinedVerb = VerbModifier.Coordinate
    { first: where_
    , rest: NonEmptyArray.singleton
        { joiner: Conjunction "and"
        , item: VerbModifier.Adverb (plainAdverb "well")
        }
    , correlative: Nothing
    }

refusedWith ∷ Array RelativeFailure → Refused
refusedWith failures = case NonEmptyArray.fromArray failures of
  Just some → Left (failureOf some)
  Nothing → refusedByMistake "a list of failures" unit

failureOf
  ∷ NonEmptyArray.NonEmptyArray RelativeFailure
  → Variant (RelativeErrors ())
failureOf = inj (Proxy ∷ Proxy "relativeFailure")

isAccepted ∷ Clause → Boolean
isAccepted clause = either (const false) (const true) refused
  where
  refused = mkRelativeClause clause ∷ Refused
