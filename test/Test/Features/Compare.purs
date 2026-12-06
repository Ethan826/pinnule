-- | Comparing two decoded analyses (P2-T08 ruling 2): each difference
-- | named by its path in the canonical v2 spelling. The analyses are
-- | written as JSON with single quotes for double ones, and decoded
-- | (`Test.Features.CompareJson`); kinds and alternatives are in
-- | `Test.Features.CompareKinds`.
module Test.Features.Compare (compareSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis, Sentence(..), simplePredicate)
import Domain.Grammar.Coordination (Joiner(..))
import Domain.Grammar.Head (Head(..))
import Domain.Grammar.Modifier
  ( NounModifier(..)
  , plainAdjective
  , singleNominal
  )
import Features.Compare (differences)
import Test.Deferred (deferred)
import Test.Features.CompareJson
  ( clauses
  , compared
  , compound
  , document
  , modified
  , sharing
  , subjectPath
  , verbModifierPath
  , verbWith
  , withPredicate
  , withSubject
  )
import Test.Features.CompareKinds (alternativesSpec, kindsSpec)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

compareSpec ∷ Spec Unit
compareSpec = describe "Features.Compare" do
  equalSpellingsSpec
  fieldsSpec
  kindsSpec
  alternativesSpec

equalSpellingsSpec ∷ Spec Unit
equalSpellingsSpec = describe "equal spellings" do
  it "a short and a long word" $ deferred \_ →
    map (clauses (withSubject (modified "[{'adjective': 'cold'}]")))
      [ withSubject (modified "[{'adjective': {'word': 'cold'}}]")
      , withSubject
          (modified "[{'adjective': {'word': 'cold', 'modifiers': []}}]")
      ]
      `shouldEqual` [ Right [], Right [] ]
  it "missing, empty and null modifiers" $ deferred \_ →
    map (clauses (withSubject "{'head': {'noun': 'n'}}"))
      [ withSubject (modified "[]"), withSubject (modified "null") ]
      `shouldEqual` [ Right [], Right [] ]
  it "a null direct object" $ deferred \_ →
    clauses (withPredicate "{'verb': {'words': ['v']}}")
      (withPredicate "{'verb': {'words': ['v']}, 'directObject': null}")
      `shouldEqual` Right []
  it "key order" $ deferred \_ →
    clauses (withSubject "{'head': {'noun': 'n'}}")
      ( "{'predicate': {'verb': {'words': ['v']}}, "
          <> "'subject': {'head': {'noun': 'n'}}}"
      )
      `shouldEqual` Right []

fieldsSpec ∷ Spec Unit
fieldsSpec = describe "one path per field" do
  it "an adjective's word" $ deferred \_ →
    clauses (withSubject (modified "[{'adjective': 'cold'}]"))
      (withSubject (modified "[{'adjective': 'warm'}]"))
      `shouldEqual` Right [ subjectPath ".modifiers[0].adjective.word" ]
  it "an adverb added to a preposition alone" $ deferred \_ →
    clauses (withPredicate (verbWith (phrase "'below'" "")))
      ( withPredicate
          ( verbWith
              (phrase "{'word': 'below', 'modifiers': [{'adverb': 'just'}]}" "")
          )
      )
      `shouldEqual` Right [ verbModifierPath ".phrase.preposition.modifiers" ]
  it "an adverb added to the whole phrase" $ deferred \_ →
    clauses (withPredicate (verbWith (phrase "'below'" "")))
      ( withPredicate
          (verbWith (phrase "'below'" ", 'modifiers': [{'adverb': 'just'}]"))
      )
      `shouldEqual` Right [ verbModifierPath ".phrase.modifiers" ]
  it "a name's word" $ deferred \_ →
    clauses (withSubject "{'head': {'name': ['St.', 'Paul']}}")
      (withSubject "{'head': {'name': ['St.', 'Peter']}}")
      `shouldEqual` Right [ subjectPath ".head.name[1]" ]
  it "a correlative, changed or present on one side" $ deferred \_ →
    map (clauses (withSubject (compound ", 'correlative': 'both'")))
      [ withSubject (compound ", 'correlative': 'either'")
      , withSubject (compound "")
      ]
      `shouldEqual` map (const (Right [ subjectPath ".correlative" ])) [ 1, 2 ]
  it "a written and an understood joiner's word" $ deferred \_ →
    [ clauses (withSubject (compound ""))
        (withSubject (joinedBy "conjunction" "or"))
    , clauses (withSubject (joinedBy "understood" "and"))
        (withSubject (joinedBy "understood" "or"))
    ]
      `shouldEqual`
        [ Right [ subjectPath ".joiners[0].conjunction" ]
        , Right [ subjectPath ".joiners[0].understood" ]
        ]
  it "a simple appositive against a compound one" $ deferred \_ →
    clauses (withSubject (apposed "{'head': {'noun': 'a'}}"))
      (withSubject (apposed (compound "")))
      `shouldEqual` Right [ subjectPath ".appositive" ]
  it "a nested possessive's word" $ deferred \_ →
    clauses (withSubject (modified (possessive "his")))
      (withSubject (modified (possessive "her")))
      `shouldEqual` Right
        [ subjectPath
            ".modifiers[0].possessive.modifiers[0].possessive.head.pronoun"
        ]
  it "a shared object's word" $ deferred \_ →
    clauses (withPredicate (sharing "{'head': {'noun': 'rank'}}"))
      (withPredicate (sharing "{'head': {'noun': 'place'}}"))
      `shouldEqual` Right [ "alternatives[0].predicate.sharedObject.head.noun" ]
  it "a correlative on coordinated modifiers built in code" $ deferred \_ →
    differences
      { reference: coordinatedAdjectives Nothing
      , candidate: coordinatedAdjectives (Just "both")
      }
      `shouldEqual` [ subjectPath ".modifiers[0].coordinated.correlative" ]
  it "compares an analysis that fails validation" $ deferred \_ →
    compared (document "Love conquers." [ loveConquers "Love" ])
      (document "Love conquers." [ loveConquers "Hope" ])
      `shouldEqual` Right [ subjectPath ".head.noun" ]
  where
  phrase preposition extra = "[{'phrase': {'preposition': " <> preposition
    <> ", 'object': {'head': {'noun': 'Falls'}}"
    <> extra
    <> "}}]"
  joinedBy kind word = "{'conjuncts': [{'head': {'noun': 'a'}}, "
    <> "{'head': {'noun': 'b'}}], 'joiners': [{'"
    <> kind
    <> "': '"
    <> word
    <> "'}]}"
  apposed appositive = "{'head': {'noun': 'n'}, 'appositive': " <> appositive
    <> "}"
  possessive pronoun = "[{'possessive': {'head': {'noun': 'Masters'}, "
    <> "'modifiers': [{'possessive': {'head': {'pronoun': '"
    <> pronoun
    <> "'}}}]}}]"
  loveConquers noun = "{'subject': {'head': {'noun': '" <> noun
    <> "'}}, 'predicate': {'verb': {'words': ['conquers']}}}"

-- | "a and b" as adjectives of the subject, with the correlative given:
-- | a tree the decoder could not produce with one.
coordinatedAdjectives ∷ Maybe String → Analysis
coordinatedAdjectives correlative =
  { sentence: "S."
  , alternatives: NonEmptyArray.singleton (SimpleSentence clause)
  }
  where
  clause =
    { subject: singleNominal
        { head: Noun "n", modifiers: [ coordinated ], appositive: Nothing }
    , predicate: simplePredicate
        { verb: { words: NonEmptyArray.singleton "v", modifiers: [] }
        , directObject: Nothing
        }
    }
  coordinated = Coordinate
    { first: Adjective (plainAdjective "a")
    , rest: NonEmptyArray.singleton
        { joiner: Conjunction "and", item: Adjective (plainAdjective "b") }
    , correlative
    }
