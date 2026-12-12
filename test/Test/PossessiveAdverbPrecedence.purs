-- | The precedence of a relative possessive's refusals around an
-- | appositive (P3-T02c ruling 3; correction 4, F2), written at a
-- | possessive's head as well (correction 5, F2), decoded and built
-- | in code alike: outside any relative clause it belongs in one, an
-- | appositive's own modifiers included; inside one, R9's refusal of an
-- | item of coordinated modifiers wins over the appositive's, whichever
-- | holds the other; the appositive's wins over R11's. A relative pronoun
-- | inside an appositive keeps P3-T02b's refusal, wherever it stands.
module Test.PossessiveAdverbPrecedence
  ( possessiveAdverbPrecedenceSpec
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Variant (Variant, inj)
import Domain.Grammar (Clause)
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier (NounModifier(..))
import Domain.Grammar.Relative
  ( RelativeClause
  , RelativeErrors
  , RelativeFailure(..)
  , mkRelativeClause
  )
import Domain.Grammar.RelativeWording (misplacedWording)
import Domain.Grammar.RelativeWords (clausePlaces)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, failuresOf)
import Test.PossessiveAdverbApposed
  ( apposed
  , apposedTo
  , appositiveJson
  , joinedAround
  , joinedItem
  , joinedJson
  , joinedPossessive
  , joinedPossessiveItem
  , joinedPossessiveJson
  , joinedWith
  , ofWhoJson
  , outside
  , outsidePath
  , possessiveHead
  , possessiveOf
  , possessiveWhoseJson
  , rexWith
  , whoseJson
  )
import Test.PossessiveAdverbClauses (conjunctOnSubject)
import Test.PossessiveAdverbJson (clausePath, inClause)
import Test.RelativeBuilders (nounPhraseOn, refusedByMistake, single)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)
import Type.Proxy (Proxy(..))

type Failure = { path ∷ String, expected ∷ String, found ∷ String }

type Refused = Either (Variant (RelativeErrors ())) RelativeClause

possessiveAdverbPrecedenceSpec ∷ Spec Unit
possessiveAdverbPrecedenceSpec =
  describe "\"whose\" around an appositive, the refusals' precedence" do
    it "decoded, belongs in a relative clause first" $ deferred \_ → do
      failuresOf (decodedAnalysis (outside (appositiveJson whoseJson)))
        `shouldEqual`
          [ belongs (outsidePath <> ".modifiers[0].relative") ]
      failuresOf (decodedAnalysis (outside (appositiveJson joinedJson)))
        `shouldEqual`
          [ belongs (outsidePath <> joinedItem) ]
    it "built in code, belongs in a relative clause first" $ deferred \_ → do
      wordings (rex (apposed [ whose ])) `shouldEqual`
        [ wordedBelongs "subject.appositive.modifiers[0].relative" ]
      wordings (rex (apposed [ joinedWhose ])) `shouldEqual`
        [ wordedBelongs ("subject.appositive" <> joinedItem) ]
      wordings (rex (apposed [ nounPhraseOn "of" catAndDogWhose ]))
        `shouldEqual`
          [ wordedBelongs
              ( "subject.appositive.modifiers[0].phrase.object"
                  <> ".conjuncts[0].modifiers[0].relative"
              )
          ]
    it "decoded, R9 wins over the appositive's refusal" $ deferred \_ → do
      refusedOnly (appositiveJson joinedJson)
        (joinedAt (inside (".subject.appositive" <> joinedItem)))
      refusedOnly joinedAround
        ( joinedAt
            ( inside
                ( ".subject.modifiers[0].coordinated.conjuncts[0].phrase"
                    <> ".object.appositive.modifiers[0].relative"
                )
            )
        )
    it "built in code, R9 wins over the appositive's refusal" $ deferred \_ →
      do
        mkRelativeClause (rex (apposed [ joinedWhose ])) `shouldEqual`
          refusedWith
            [ RelativeWordJoined ("subject.appositive" <> joinedItem)
            , NoRelativeWord
            ]
        mkRelativeClause (rexWith catWithDogWhose Nothing) `shouldEqual`
          refusedWith
            [ RelativeWordJoined
                ( "subject.modifiers[0].coordinated.conjuncts[0].phrase"
                    <> ".object.appositive.modifiers[0].relative"
                )
            , NoRelativeWord
            ]
    it "keeps the appositive's refusal of \"whose\" inside a relative clause"
      $ deferred \_ → do
          refusedOnly (appositiveJson whoseJson)
            (wordHere (inside ".subject.appositive.modifiers[0].relative"))
          mkRelativeClause (rex (apposed [ whose ])) `shouldEqual` refusedWith
            [ RelativeWordHere "subject.appositive.modifiers[0].relative"
            , NoRelativeWord
            ]
    it "lets the appositive's refusal win over R11's" $ deferred \_ →
      mkRelativeClause (rex (apposed [ nounPhraseOn "of" catAndDogWhose ]))
        `shouldEqual` refusedWith
          [ RelativeWordHere
              ( "subject.appositive.modifiers[0].phrase.object"
                  <> ".conjuncts[0].modifiers[0].relative"
              )
          , NoRelativeWord
          ]
    it "decoded, \"whose\" at a possessive's head takes the same precedence"
      $ deferred \_ → do
          failuresOf
            (decodedAnalysis (outside (appositiveJson possessiveWhoseJson)))
            `shouldEqual` [ belongs (outsidePath <> possessiveHead) ]
          failuresOf
            (decodedAnalysis (outside (appositiveJson joinedPossessiveJson)))
            `shouldEqual` [ belongs (outsidePath <> joinedPossessiveItem) ]
          refusedOnly (appositiveJson joinedPossessiveJson)
            (joinedAt (inside (".subject.appositive" <> joinedPossessiveItem)))
          refusedOnly (appositiveJson possessiveWhoseJson)
            (wordHere (inside (".subject.appositive" <> possessiveHead)))
    it "built in code, \"whose\" at a possessive's head, the same precedence"
      $ deferred \_ → do
          wordings (rex (apposed [ possessiveOf "whose" ])) `shouldEqual`
            [ wordedBelongs ("subject.appositive" <> possessiveHead) ]
          wordings (rex (apposed [ joinedPossessive ])) `shouldEqual`
            [ wordedBelongs ("subject.appositive" <> joinedPossessiveItem) ]
          mkRelativeClause (rex (apposed [ joinedPossessive ])) `shouldEqual`
            refusedWith
              [ RelativeWordJoined
                  ("subject.appositive" <> joinedPossessiveItem)
              , NoRelativeWord
              ]
          mkRelativeClause (rex (apposed [ possessiveOf "whose" ]))
            `shouldEqual` refusedWith
              [ RelativeWordHere ("subject.appositive" <> possessiveHead)
              , NoRelativeWord
              ]
    it "keeps another word's refusal at a possessive's head (P3-T02b)"
      $ deferred \_ →
          wordings (rex (apposed [ possessiveOf "which" ])) `shouldEqual`
            [ { path: "subject.appositive" <> possessiveHead
              , wording: "a relative word here is not drawn yet"
              }
            ]
    it "keeps a relative pronoun's refusal inside an appositive (P3-T02b)"
      $ deferred \_ → do
          failuresOf (decodedAnalysis (outside (appositiveJson ofWhoJson)))
            `shouldEqual`
              [ wordHereOf "\"who\""
                  (outsidePath <> ".modifiers[0].phrase.object.head.relative")
              ]
          wordings (rex (apposed [ ofWho ])) `shouldEqual`
            [ { path: "subject.appositive.modifiers[0].phrase.object.head"
                  <> ".relative"
              , wording: "a relative word here is not drawn yet"
              }
            ]
          mkRelativeClause (rex (apposed [ joinedOfWho ])) `shouldEqual`
            refusedWith
              [ RelativeWordHere
                  ( "subject.appositive.modifiers[0].coordinated"
                      <> ".conjuncts[0].phrase.object.head.relative"
                  )
              , NoRelativeWord
              ]
  where
  refusedOnly clauseJson failure =
    failuresOf (decodedAnalysis (inClause "Rex dog whose called" clauseJson))
      `shouldEqual` [ failure, needsOneAt ]
  whose = RelativePossessive "whose"
  ofWho = nounPhraseOn "of" (single (Relative "who") [])
  joinedWhose = joinedWith whose
  joinedOfWho = joinedWith ofWho
  catWithDogWhose =
    [ joinedWith
        (nounPhraseOn "of" (apposedTo (Noun "cat") [] (apposed [ whose ])))
    ]
  catAndDogWhose = (conjunctOnSubject [ whose ]).subject
  rex = rexWith []

-- | Each place found in the sentence's own clause, worded as the command
-- | line words it.
wordings ∷ Clause → Array { path ∷ String, wording ∷ String }
wordings clause = map worded (clausePlaces clause)
  where
  worded place = { path: place.path, wording: misplacedWording place.found }

wordedBelongs ∷ String → { path ∷ String, wording ∷ String }
wordedBelongs path =
  { path, wording: "a relative word belongs in a relative clause" }

inside ∷ String → String
inside path = clausePath <> path

belongs ∷ String → Failure
belongs path =
  { path
  , expected: "a relative word belongs in a relative clause"
  , found: "\"whose\""
  }

joinedAt ∷ String → Failure
joinedAt path =
  { path
  , expected: "a relative word in joined phrases is not drawn yet"
  , found: "\"whose\""
  }

wordHere ∷ String → Failure
wordHere = wordHereOf "\"whose\""

wordHereOf ∷ String → String → Failure
wordHereOf found path =
  { path, expected: "a relative word here is not drawn yet", found }

needsOneAt ∷ Failure
needsOneAt =
  { path: clausePath
  , expected: "a relative clause needs one relative word"
  , found: "an object"
  }

refusedWith ∷ Array RelativeFailure → Refused
refusedWith failures = case NonEmptyArray.fromArray failures of
  Just some → Left (failureOf some)
  Nothing → refusedByMistake "a list of failures" unit

failureOf
  ∷ NonEmptyArray.NonEmptyArray RelativeFailure
  → Variant (RelativeErrors ())
failureOf = inj (Proxy ∷ Proxy "relativeFailure")
