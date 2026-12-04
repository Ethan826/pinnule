-- | Names and possessives in JSON v2 (P2-T05 rulings 1 and 3): a head
-- | may be `{ "name": [ ... ] }`, a non-empty array of words, each
-- | non-empty and holding no whitespace; a noun's modifier may be
-- | `{ "possessive": { "head", "modifiers" } }`, whose modifiers are
-- | articles, adjectives, attributive nouns and possessives. What Reed
-- | and Kellogg do not draw on a possessive is refused at its path as not
-- | drawn yet, and possessive levels count toward the depth limit.
module Test.Format.AnalysisNames (analysisNamesSpec) where

import Prelude

import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Domain.Grammar (Analysis, NounPhrase)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier (AdjectivePhrase(..), AdverbPhrase)
import Domain.Grammar.Possessive (PossessiveModifier(..))
import Domain.Grammar.Possessive as Possession
import Test.AnalysisJson (loveConquersWith)
import Test.Analyses (adverbPhrase, analysisOf, clauseOf, phrase, verb)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.NameAnalyses (name, nameHead, possessive, possessiveWith)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisNamesSpec ∷ Spec Unit
analysisNamesSpec = describe "Format.Analysis, names and possessives" do
  it "reads a name of two words, the period kept" $ deferred \_ →
    decodedAnalysis (subjectHead "{ \"name\": [ \"St.\", \"Paul\" ] }")
      `shouldEqual` Right (conquersBy (name "St." [ "Paul" ] []))
  it "reads a name of one word" $ deferred \_ →
    decodedAnalysis (subjectHead "{ \"name\": [ \"Love\" ] }")
      `shouldEqual` Right (conquersBy (name "Love" [] []))
  it "refuses a name of no words at its path" $ deferred \_ →
    decodedAnalysis (subjectHead "{ \"name\": [] }") `shouldEqual` refused
      { path: subjectAt ".head.name"
      , expected: "at least one word"
      , found: "an empty array"
      }
      []
  it "refuses an empty word of a name at its path" $ deferred \_ →
    decodedAnalysis (subjectHead "{ \"name\": [ \"St.\", \"\" ] }")
      `shouldEqual` refused
        { path: subjectAt ".head.name[1]"
        , expected: wordExpected
        , found: "\"\""
        }
        []
  it "refuses a word of a name holding a space at its path" $ deferred \_ →
    decodedAnalysis (subjectHead "{ \"name\": [ \"St. Paul\" ] }")
      `shouldEqual` refused
        { path: subjectAt ".head.name[0]"
        , expected: wordExpected
        , found: "\"St. Paul\""
        }
        []
  it "refuses a word of a name holding a thin space at its path"
    $ deferred \_ →
        decodedAnalysis
          (subjectHead "{ \"name\": [ \"Love\", \"Bird\x2009Song\" ] }")
          `shouldEqual` refused
            { path: subjectAt ".head.name[1]"
            , expected: wordExpected
            , found: "\"Bird\x2009Song\""
            }
            []
  it "reads a noun holding a thin space as before" $ deferred \_ →
    decodedAnalysis (subjectHead "{ \"noun\": \"Bird\x2009Song\" }")
      `shouldEqual` Right (conquersBy (phrase "Bird\x2009Song" []))
  it "reads a possessive with each modifier it may hold" $ deferred \_ →
    decodedAnalysis (subjectModifier everyModifierJson)
      `shouldEqual` Right
        (conquersBy (phrase "Love" [ everyModifier ]))
  it "reads a possessive name" $ deferred \_ →
    decodedAnalysis (subjectModifier possessiveNameJson) `shouldEqual` Right
      ( conquersBy
          (phrase "Love" [ possessive (nameHead "Elizabeth's" []) ])
      )
  it "refuses a phrase in a possessive at its path" $ deferred \_ →
    decodedAnalysis (subjectModifier (possessiveHolding phraseJson))
      `shouldEqual` refused
        { path: firstModifier <> ".possessive.modifiers[0].phrase"
        , expected: "no phrase: a phrase in a possessive is not drawn yet"
        , found: "an object"
        }
        []
  it "refuses a coordination in a possessive at its path" $ deferred \_ →
    decodedAnalysis (subjectModifier (possessiveHolding coordinatedJson))
      `shouldEqual` refused
        { path: firstModifier <> ".possessive.modifiers[0].coordinated"
        , expected: "no coordination: a coordination in a possessive is "
            <> "not drawn yet"
        , found: "an object"
        }
        []
  it "refuses an appositive on a possessive at its path" $ deferred \_ →
    decodedAnalysis (subjectModifier possessiveWithAppositive)
      `shouldEqual` refused
        { path: firstModifier <> ".possessive.appositive"
        , expected: "no appositive: an appositive on a possessive is not "
            <> "drawn yet"
        , found: "an object"
        }
        []
  it "refuses a compound possessor at its path" $ deferred \_ →
    decodedAnalysis (subjectModifier compoundPossessor)
      `shouldEqual` refused
        { path: firstModifier <> ".possessive"
        , expected: "one possessor: a compound possessor is not drawn yet"
        , found: "an object"
        }
        []
  it "refuses a possessive coordinated with other modifiers at its path"
    $ deferred \_ →
        decodedAnalysis (subjectModifier coordinatedPossessive)
          `shouldEqual` refused
            { path: firstModifier <> ".coordinated.conjuncts[1].possessive"
            , expected: "no possessive: a coordinated possessive is not "
                <> "drawn yet"
            , found: "an object"
            }
            []
  it "refuses a possessive coordinated with a verb's modifiers at its path"
    $ deferred \_ →
        decodedAnalysis verbPossessive `shouldEqual` refused
          { path: "alternatives[0].predicate.verb.modifiers[0].coordinated"
              <> ".conjuncts[1].possessive"
          , expected: "no possessive: a coordinated possessive is not "
              <> "drawn yet"
          , found: "an object"
          }
          []
  where
  verbPossessive = loveConquersWith _
    { verb = "{ \"words\": [ \"conquers\" ], \"modifiers\": [ "
        <> coordinatedVerbPossessive
        <> " ] }"
    }
  coordinatedVerbPossessive = "{ \"coordinated\": { \"conjuncts\": [ "
    <> "{ \"adverb\": \"high\" }, { \"possessive\": { \"head\": "
    <> "{ \"pronoun\": \"his\" } } } ], \"joiners\": [ "
    <> "{ \"conjunction\": \"and\" } ] } }"
  wordExpected = "a word: not empty, with no whitespace"
  firstModifier = subjectAt ".modifiers[0]"
  subjectHead head = loveConquersWith _
    { subject = "{ \"head\": " <> head <> " }" }
  everyModifierJson = "{ \"possessive\": { \"head\": { \"noun\": "
    <> "\"man's\" }, \"modifiers\": [ { \"article\": \"the\" }, "
    <> "{ \"adjective\": { \"word\": \"old\", \"modifiers\": [ "
    <> "{ \"adverb\": \"very\" } ] } }, { \"noun\": \"college\" }, "
    <> "{ \"possessive\": { \"head\": { \"pronoun\": \"his\" } } } ] } }"
  everyModifier = possessiveWith (Head.Noun "man's")
    [ PossessiveArticle "the"
    , PossessiveAdjective
        (adjectivePhraseOf "old" [ adverbPhrase "very" [] ])
    , PossessiveNoun "college"
    , NestedPossessive
        (Possession.Possessive { head: Head.Pronoun "his", modifiers: [] })
    ]
  possessiveNameJson = "{ \"possessive\": { \"head\": { \"name\": "
    <> "[ \"Elizabeth's\" ] } } }"
  phraseJson = "{ \"phrase\": { \"preposition\": \"of\", \"object\": "
    <> "{ \"head\": { \"noun\": \"x\" } } } }"
  coordinatedJson = "{ \"coordinated\": { \"conjuncts\": [ "
    <> "{ \"noun\": \"a\" }, { \"noun\": \"b\" } ], \"joiners\": [ "
    <> "{ \"conjunction\": \"and\" } ] } }"
  possessiveWithAppositive = "{ \"possessive\": { \"head\": { \"noun\": "
    <> "\"man's\" }, \"appositive\": { \"head\": { \"noun\": \"x\" } } } }"
  compoundPossessor = "{ \"possessive\": { \"conjuncts\": [ { \"head\": "
    <> "{ \"noun\": \"a\" } }, { \"head\": { \"noun\": \"b\" } } ], "
    <> "\"joiners\": [ { \"conjunction\": \"and\" } ] } }"
  coordinatedPossessive = "{ \"coordinated\": { \"conjuncts\": [ "
    <> "{ \"adjective\": \"old\" }, { \"possessive\": { \"head\": "
    <> "{ \"noun\": \"man's\" } } } ], \"joiners\": [ "
    <> "{ \"conjunction\": \"and\" } ] } }"

-- | A possessive of "man's" holding the one modifier given, as JSON.
possessiveHolding ∷ String → String
possessiveHolding inner = "{ \"possessive\": { \"head\": { \"noun\": "
  <> "\"man's\" }, \"modifiers\": [ "
  <> inner
  <> " ] } }"

-- | "Love conquers." with the subject's one modifier given, as JSON.
subjectModifier ∷ String → String
subjectModifier item = loveConquersWith _
  { subject = "{ \"head\": { \"noun\": \"Love\" }, \"modifiers\": [ "
      <> item
      <> " ] }"
  }

-- | The path of the subject of the first alternative, then the rest.
subjectAt ∷ String → String
subjectAt rest = "alternatives[0].subject" <> rest

-- | "Love conquers." with the subject given.
conquersBy ∷ NounPhrase → Analysis
conquersBy subject = analysisOf "Love conquers." []
  (clauseOf subject (verb "conquers" []) Nothing [])

adjectivePhraseOf ∷ String → Array AdverbPhrase → AdjectivePhrase
adjectivePhraseOf word modifiers = AdjectivePhrase { word, modifiers }
