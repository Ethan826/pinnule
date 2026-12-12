-- | Relative possessives and relative adverbs in JSON v2 (P3-T02c rulings
-- | 1 to 3): the corpus rows decode to their hand-built analyses, DS11 is
-- | refused with its full list, and each refusal of ruling 3 names its
-- | path, what it found and its message, once, in order, with a malformed
-- | field beside it reported too; the counting cases and any spelling of
-- | an admitted word are accepted.
module Test.Format.AnalysisPossessiveAdverbs
  ( analysisPossessiveAdverbsSpec
  ) where

import Prelude

import Data.Either (isRight)
import Effect.Class (liftEffect)
import Node.Encoding (Encoding(..))
import Node.FS.Sync (readTextFile)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, failuresOf)
import Test.PossessiveAdverbAnalyses
  ( depotIsAPlace
  , unhappyIsTheMan
  , youthIsTheTime
  )
import Test.PossessiveAdverbJson as Json
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

type Failure = { path ∷ String, expected ∷ String, found ∷ String }

analysisPossessiveAdverbsSpec ∷ Spec Unit
analysisPossessiveAdverbsSpec =
  describe "Format.Analysis, \"whose\", \"where\" and \"when\"" do
    it "decodes D12 to D14 to the analyses built by hand" $ deferred \_ → do
      d12 ← liftEffect (readTextFile UTF8 "docs/corpus/phase-3/D12.json")
      d13 ← liftEffect (readTextFile UTF8 "docs/corpus/phase-3/D13.json")
      d14 ← liftEffect (readTextFile UTF8 "docs/corpus/phase-3/D14.json")
      decodedAnalysis d12 `shouldEqual` pure unhappyIsTheMan
      decodedAnalysis d13 `shouldEqual` pure depotIsAPlace
      decodedAnalysis d14 `shouldEqual` pure youthIsTheTime
    it "refuses DS11's \"whose\" on a phrase's object, with every failure"
      $ deferred \_ → do
          ds11 ← liftEffect (readTextFile UTF8 "docs/corpus/phase-3/DS11.json")
          failuresOf (decodedAnalysis ds11) `shouldEqual`
            [ whoseHere
                ( ds11Clause <> ".predicate.verb.modifiers[0].phrase.object"
                    <> ".modifiers[0].relative"
                )
                "\"whose\""
            , needsOneAt ds11Clause
            ]
    it "refuses \"whose\" anywhere but on its clause's subject" $ deferred \_ →
      do
        refusedOnly Json.whoseOnObject
          (whoseHere (inside ".predicate.directObject.modifiers[0]") whose)
        refusedOnly Json.whoseOnComplement
          ( whoseHere (inside ".predicate.subjectiveComplement.modifiers[0]")
              whose
          )
        refusedOnly Json.whoseOnNested
          ( whoseHere
              (inside ".subject.modifiers[1].phrase.object.modifiers[0]")
              whose
          )
        refusedOnly Json.whoseOnShared
          (whoseHere (inside ".subject.shared[0]") whose)
    it "reports a malformed field beside a refused \"whose\" too"
      $ deferred \_ →
          failuresOf (decodedAnalysis Json.whoseOnObjectMalformed) `shouldEqual`
            [ whoseHere (inside ".predicate.directObject.modifiers[0]") whose
            , { path: Json.clausePath
                  <> ".predicate.directObject.modifiers[1]"
              , expected: nounModifierKeys
              , found: "the key \"adverb\""
              }
            , needsOneAt Json.clausePath
            ]
    it "lets the compound part's refusal win inside a conjunct (R11)"
      $ deferred \_ →
          refusedOnly Json.whoseInConjunct
            { path: inside ".subject.conjuncts[0].modifiers[0]"
            , expected: "a relative word in a compound part is not drawn yet"
            , found: whose
            }
    it "refuses \"where\" on a compound predicate, a part's or shared"
      $ deferred \_ → do
          refusedOnly Json.whereOnPart
            (onCompound (inside ".predicate.conjuncts[0].verb.modifiers[0]"))
          refusedOnly Json.whereOnShared
            (onCompound (inside ".predicate.shared[0]"))
    it "refuses \"whose\" on a compound predicate's part's object"
      $ deferred \_ →
          failuresOf (decodedAnalysis Json.whoseOnPartObject) `shouldEqual`
            [ whoseHere
                (inside ".predicate.conjuncts[0].directObject.modifiers[0]")
                whose
            ]
    it "refuses each as an item of coordinated modifiers (R9)"
      $ deferred \_ → do
          refusedOnly Json.whereJoined
            ( joinedAt
                (inside ".predicate.verb.modifiers[0].coordinated.conjuncts[0]")
                "\"where\""
            )
          refusedOnly Json.whoseJoined
            ( joinedAt (inside ".subject.modifiers[0].coordinated.conjuncts[0]")
                whose
            )
    it
      "refuses one among an adverb's, an adjective's, a preposition's or a \
      \possessive's own modifiers as an unlisted key"
      $ deferred \_ → do
          failuresOf (decodedAnalysis Json.whereOnAdverb) `shouldEqual`
            [ wordHere
                (inside ".predicate.verb.modifiers[0].adverb.modifiers[0]")
                "\"where\""
            ]
          failuresOf (decodedAnalysis Json.whoseOnAdjective) `shouldEqual`
            [ wordHere
                ( inside
                    ( ".predicate.directObject.modifiers[0].adjective"
                        <> ".modifiers[0]"
                    )
                )
                whose
            ]
          failuresOf (decodedAnalysis Json.whoseOnPreposition) `shouldEqual`
            [ wordHere
                ( inside
                    ( ".predicate.verb.modifiers[0].phrase.preposition"
                        <> ".modifiers[0]"
                    )
                )
                whose
            ]
          failuresOf (decodedAnalysis Json.whoseOnPossessive) `shouldEqual`
            [ wordHere
                ( inside
                    ( ".predicate.directObject.modifiers[0].possessive"
                        <> ".modifiers[0]"
                    )
                )
                whose
            ]
    it "tells how to write \"whose\" written as a possessive's head"
      $ deferred \_ →
          refusedOnly Json.possessiveWhose
            { path: Json.clausePath
                <> ".subject.modifiers[0].possessive.head.relative"
            , expected: "write \"whose\" as { \"relative\": \"whose\" } among "
                <> "the noun's modifiers"
            , found: whose
            }
    it "refuses each outside a relative clause as belonging in one"
      $ deferred \_ → do
          failuresOf (decodedAnalysis Json.outsideWhose) `shouldEqual`
            [ belongs "alternatives[0].subject.modifiers[0].relative"
                "\"Whose\""
            ]
          failuresOf (decodedAnalysis Json.outsideWhere) `shouldEqual`
            [ belongs "alternatives[0].predicate.verb.modifiers[0].relative"
                "\"where\""
            ]
          failuresOf (decodedAnalysis Json.outsidePossessive) `shouldEqual`
            [ belongs
                ( "alternatives[0].subject.modifiers[0].possessive.head"
                    <> ".relative"
                )
                "\"Whose\""
            ]
    it "lets the appositive's refusal win inside an appositive"
      $ deferred \_ →
          refusedOnly Json.whoseInAppositive
            (wordHere (inside ".subject.appositive.modifiers[0]") whose)
    it "refuses a second relative word, at the second in tree order"
      $ deferred \_ → do
          failuresOf (decodedAnalysis Json.whoAndWhose) `shouldEqual`
            [ hasOneAt (inside ".subject.modifiers[0]") whose ]
          failuresOf (decodedAnalysis Json.whoseAndWhere) `shouldEqual`
            [ hasOneAt (inside ".predicate.verb.modifiers[0]") "\"where\"" ]
    it "counts a nested clause's word for the nested clause alone"
      $ deferred \_ → do
          isRight (decodedAnalysis Json.whoWithNestedWhose) `shouldEqual` true
          failuresOf (decodedAnalysis Json.whereOnlyNested) `shouldEqual`
            [ needsOneAt Json.clausePath ]
    it "reports only the misplaced word beside an admitted one"
      $ deferred \_ →
          failuresOf (decodedAnalysis Json.whoAndWhereOnPart) `shouldEqual`
            [ onCompound (inside ".predicate.conjuncts[0].verb.modifiers[0]")
            ]
    it "accepts any spelling of an admitted word" $ deferred \_ → do
      isRight (decodedAnalysis Json.capitalized.whose) `shouldEqual` true
      isRight (decodedAnalysis Json.capitalized.adverb) `shouldEqual` true
  where
  refusedOnly text failure =
    failuresOf (decodedAnalysis text) `shouldEqual`
      [ failure, needsOneAt Json.clausePath ]

whose ∷ String
whose = "\"whose\""

ds11Clause ∷ String
ds11Clause = "alternatives[0].subject.modifiers[1].relativeClause"

-- | The `relative` key of the modifier at the path given inside the
-- | clause on "Dogs".
inside ∷ String → String
inside path = Json.clausePath <> path <> ".relative"

whoseHere ∷ String → String → Failure
whoseHere path found =
  { path, expected: "a \"whose\" here is not drawn yet", found }

onCompound ∷ String → Failure
onCompound path =
  { path
  , expected: "a relative adverb on a compound predicate is not drawn yet"
  , found: "\"where\""
  }

joinedAt ∷ String → String → Failure
joinedAt path found =
  { path
  , expected: "a relative word in joined phrases is not drawn yet"
  , found
  }

wordHere ∷ String → String → Failure
wordHere path found =
  { path, expected: "a relative word here is not drawn yet", found }

belongs ∷ String → String → Failure
belongs path found =
  { path, expected: "a relative word belongs in a relative clause", found }

hasOneAt ∷ String → String → Failure
hasOneAt path found =
  { path, expected: "a relative clause has one relative word", found }

needsOneAt ∷ String → Failure
needsOneAt path =
  { path
  , expected: "a relative clause needs one relative word"
  , found: "an object"
  }

nounModifierKeys ∷ String
nounModifierKeys =
  "one key: \"article\", \"adjective\", \"noun\", \"phrase\", "
    <> "\"coordinated\", \"possessive\", \"relativeClause\" or \"relative\""
