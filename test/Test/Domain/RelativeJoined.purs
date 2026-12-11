-- | Relative words in joined phrases and in a coordinated predicate's
-- | shares, built in code (P3-T02b correction 4), as
-- | `Test.Format.AnalysisRelativeJoined` decodes them, at the same paths.
-- | F1, owner ruling R9: a relative word in a phrase that is an item of
-- | coordinated modifiers, a verb's or a noun's, at any depth inside the
-- | item, is refused at its value by the smart constructor, and found
-- | joined by validation in the sentence's own clause; a relative in a
-- | plain phrase beside joined phrases is accepted. A relative word in a
-- | compound appositive's shared modifiers is refused, as decoded. F2: the
-- | second relative, a shared modifier's after the shared object's, is
-- | refused at the path the decoder names.
module Test.Domain.RelativeJoined (relativeJoinedSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..), either, isRight)
import Data.Maybe (Maybe(..), maybe')
import Data.Variant (Variant, inj)
import Domain.Grammar
  ( Analysis
  , Clause
  , Predicate
  , Sentence(..)
  , mkComplementedPredicate
  )
import Domain.Grammar.Coordination (Compound(..), Joiner(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (Appositive(..), NounModifier, singleNominal)
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.PredicateFailure (PredicateErrors)
import Domain.Grammar.Relative
  ( RelativeClause
  , RelativeErrors
  , RelativeFailure(..)
  , mkRelativeClause
  )
import Domain.Grammar.RelativeWords (Found(..))
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Features.Validate
  ( ValidAnalysis
  , ValidationErrors
  , ValidationFailure(..)
  , validate
  )
import Partial.Unsafe (unsafeCrashWith)
import Test.Deferred (deferred)
import Test.Format.AnalysisRelativeJoined
  ( deeperJoinedPath
  , nounJoinedPath
  , sharedModifierPath
  , verbJoinedPath
  )
import Test.RelativeBuilders
  ( clauseOf
  , nameOf
  , nounPhraseOn
  , partOf
  , phraseOn
  , refusedByMistake
  , single
  )
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

type Refused = Either (Variant (RelativeErrors ())) RelativeClause

type Validated = Either (Variant (ValidationErrors ())) ValidAnalysis

relativeJoinedSpec ∷ Spec Unit
relativeJoinedSpec = describe "relative words in joined phrases, in code" do
  describe "owner ruling R9" do
    it "refuses a relative word in a verb's joined phrase, at its value" do
      mkRelativeClause (iSpoke [ verbJoined (Relative "whom") ])
        `shouldEqual` refusedWith
          [ RelativeWordJoined verbJoinedPath, NoRelativeWord ]
    it "refuses a relative word in a noun's joined phrase, at its value" do
      mkRelativeClause whoSawFriends
        `shouldEqual` refusedWith [ RelativeWordJoined nounJoinedPath ]
    it "refuses a relative word deeper inside a joined phrase" do
      mkRelativeClause (iSpoke [ deeperJoined ])
        `shouldEqual` refusedWith
          [ RelativeWordJoined deeperJoinedPath, NoRelativeWord ]
    it "accepts a relative in a plain phrase beside joined phrases" do
      isRight (mkRelativeClause besideJoined) `shouldEqual` true
    it "finds one in the sentence's clause joined, worded as misplaced"
      $ deferred \_ →
          validate (analysisOf (iSpoke [ verbJoined (Relative "whom") ]))
            `shouldEqual` misplaced verbJoinedPath JoinedWord
    it "refuses a relative word in a compound appositive's shared phrase" do
      mkRelativeClause compoundAppositive
        `shouldEqual` refusedWith
          [ RelativeWordHere
              "subject.appositive.shared[0].phrase.object.head.relative"
          ]
  describe "counted in tree order (correction 4, F2)" do
    it "refuses the shared modifier's relative after the shared object's" do
      mkRelativeClause sharedBoth
        `shouldEqual` refusedWith [ SecondRelativeWord sharedModifierPath ]

-- | "I spoke …", the verb's modifiers given.
iSpoke ∷ Array VerbModifier → Clause
iSpoke modifiers =
  clauseOf (single (Pronoun "I") [])
    (partOf [ "spoke" ] modifiers Nothing Nothing)

-- | The first phrase given, joined by "and" to "with" the name given.
joinedWith ∷ VerbModifier → String → VerbModifier
joinedWith first name = VerbModifier.Coordinate
  { first
  , rest: NonEmptyArray.singleton
      { joiner: Conjunction "and"
      , item: phraseOn "with" (single (nameOf [ name ]) [])
      }
  , correlative: Nothing
  }

-- | "to … and with Mary", the first phrase's object's head given.
verbJoined ∷ Head → VerbModifier
verbJoined object = joinedWith (phraseOn "to" (single object [])) "Mary"

-- | "to friends of whom and with Mary"
deeperJoined ∷ VerbModifier
deeperJoined = joinedWith (phraseOn "to" friendsOfWhom) "Mary"
  where
  friendsOfWhom = single (Noun "friends")
    [ nounPhraseOn "of" (single (Relative "whom") []) ]

-- | "I spoke to whom with Mary and with Ann"
besideJoined ∷ Clause
besideJoined = iSpoke
  [ phraseOn "to" (single (Relative "whom") [])
  , joinedWith (phraseOn "with" (single (nameOf [ "Mary" ]) [])) "Ann"
  ]

-- | "who saw friends of whom and of Mary"
whoSawFriends ∷ Clause
whoSawFriends = clauseOf (single (Relative "who") [])
  ( partOf [ "saw" ] []
      (Just (single (Noun "friends") [ nounJoined ]))
      Nothing
  )
  where
  nounJoined ∷ NounModifier
  nounJoined = Modifier.Coordinate
    { first: nounPhraseOn "of" (single (Relative "whom") [])
    , rest: NonEmptyArray.singleton
        { joiner: Conjunction "and"
        , item: nounPhraseOn "of" (single (nameOf [ "Mary" ]) [])
        }
    , correlative: Nothing
    }

-- | "who, a friend and a foe of whom, saw", the phrase shared by a
-- | compound appositive.
compoundAppositive ∷ Clause
compoundAppositive = clauseOf subject (partOf [ "saw" ] [] Nothing Nothing)
  where
  subject = singleNominal
    { head: Relative "who"
    , modifiers: []
    , appositive: Just
        ( CompoundAppositive
            { first: { head: Noun "friend", modifiers: [] }
            , rest: NonEmptyArray.singleton
                { joiner: Conjunction "and"
                , item: { head: Noun "foe", modifiers: [] }
                }
            , shared: [ nounPhraseOn "of" (single (Relative "whom") []) ]
            }
        )
    }

-- | "I wrote and sang which with whom": a relative in the shared object
-- | and one in a shared modifier's phrase.
sharedBoth ∷ Clause
sharedBoth = { subject: single (Pronoun "I") [], predicate }
  where
  predicate = either refusedPredicate identity
    ( mkComplementedPredicate
        { parts: Coordinated
            { first: partOf [ "wrote" ] [] Nothing Nothing
            , rest: NonEmptyArray.singleton
                { joiner: Conjunction "and"
                , item: partOf [ "sang" ] [] Nothing Nothing
                }
            , correlative: Nothing
            }
        , sharedObject: Just (single (Relative "which") [])
        , sharedComplement: Nothing
        , shared: [ phraseOn "with" (single (Relative "whom") []) ]
        }
    )

  refusedPredicate ∷ Variant (PredicateErrors ()) → Predicate
  refusedPredicate = refusedByMistake "a predicate"

analysisOf ∷ Clause → Analysis
analysisOf clause =
  { sentence: "I spoke to whom and with Mary."
  , alternatives: NonEmptyArray.singleton (SimpleSentence clause)
  }

-- | The sentence refused for the one relative word found at the path.
misplaced ∷ String → Found → Validated
misplaced path found = Left
  ( inj (Proxy ∷ Proxy "invalidAnalysis")
      ( NonEmptyArray.singleton
          (MisplacedRelative { alternative: 0, path, found })
      )
  )

refusedWith ∷ Array RelativeFailure → Refused
refusedWith failures = maybe' none refusal (NonEmptyArray.fromArray failures)
  where
  refusal found = Left (inj (Proxy ∷ Proxy "relativeFailure") found)
  none _ = unsafeCrashWith "a test expected a refusal with no failure"
