-- | Appositives in JSON v2 (P2-T05 ruling 4): a noun phrase may carry
-- | `"appositive": <noun phrase>`, wherever a noun phrase stands on a
-- | level line. An appositive on an appositive and a coordinated
-- | appositive are refused at their paths as not drawn yet. Each
-- | possessive and each appositive level counts toward the depth limit
-- | (ruling 3).
module Test.Format.AnalysisAppositives (analysisAppositivesSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), isRight)
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier as Modifier
import Test.AnalysisJson (loveConquersWith)
import Test.Analyses (analysisOf, clauseOf, phrase, verb)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.NameAnalyses (withAppositive)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisAppositivesSpec ∷ Spec Unit
analysisAppositivesSpec = describe "Format.Analysis, appositives" do
  it "reads a subject's appositive with its own modifiers" $ deferred \_ →
    decodedAnalysis (loveConquersWith _ { subject = loveWith theVictor })
      `shouldEqual` Right
        ( analysisOf "Love conquers." []
            ( clauseOf (withAppositive victor (phrase "Love" []))
                (verb "conquers" [])
                Nothing
                []
            )
        )
  it "reads an appositive on a direct object, a phrase's object and a fork's"
    $ deferred \_ →
        map isRight (map decodedAnalysis placed)
          `shouldEqual` [ true, true, true ]
  it "refuses an appositive on an appositive at its path" $ deferred \_ →
    decodedAnalysis (loveConquersWith _ { subject = loveWith nested })
      `shouldEqual` refused
        { path: "alternatives[0].subject.appositive.appositive"
        , expected: "no appositive: an appositive on an appositive is not "
            <> "drawn yet"
        , found: "an object"
        }
        []
  it "refuses a coordinated appositive at its path" $ deferred \_ →
    decodedAnalysis (loveConquersWith _ { subject = loveWith coordinated })
      `shouldEqual` refused
        { path: "alternatives[0].subject.appositive.conjuncts"
        , expected: "one noun phrase: a coordinated appositive is not drawn "
            <> "yet (P2-T05b)"
        , found: "an array"
        }
        []
  it "decodes possessives nested to the depth limit, and refuses one more"
    $ deferred \_ → do
        map isRight [ decodedAnalysis (possessives 32) ]
          `shouldEqual` [ true ]
        decodedAnalysis (possessives 33) `shouldEqual` tooDeep
          (subjectModifier <> nestedPath 33)
  it "counts an appositive as a level toward the depth limit"
    $ deferred \_ → do
        map isRight [ decodedAnalysis (appositivePossessives 31) ]
          `shouldEqual` [ true ]
        decodedAnalysis (appositivePossessives 32) `shouldEqual` tooDeep
          ( "alternatives[0].subject.appositive.modifiers[0]"
              <> nestedPath 32
          )
  it "checks an appositive's own level against the limit on entering it"
    $ deferred \_ → do
        -- With k phrases nested, the last object lies k levels down and
        -- its appositive k + 1: 31 phrases decode, and 32 and the
        -- reviewer's 33 are refused at the appositive, read no further.
        map isRight [ decodedAnalysis (phrasesToAppositive 31) ]
          `shouldEqual` [ true ]
        decodedAnalysis (phrasesToAppositive 32) `shouldEqual` tooDeep
          (phrasePath 32)
        decodedAnalysis (phrasesToAppositive 33) `shouldEqual` tooDeep
          (phrasePath 33)
  where
  phrasePath levels = "alternatives[0].subject"
    <> joinWith "" (Array.replicate levels ".modifiers[0].phrase.object")
    <> ".appositive"
  victor = { head: Head.Noun "victor", modifiers: [ Modifier.Article "the" ] }
  theVictor = "{ \"head\": { \"noun\": \"victor\" }, \"modifiers\": "
    <> "[ { \"article\": \"the\" } ] }"
  nested = "{ \"head\": { \"noun\": \"victor\" }, \"appositive\": "
    <> "{ \"head\": { \"noun\": \"x\" } } }"
  coordinated = "{ \"conjuncts\": [ { \"head\": { \"noun\": \"a\" } }, "
    <> "{ \"head\": { \"noun\": \"b\" } } ], \"joiners\": [ "
    <> "{ \"conjunction\": \"and\" } ] }"
  placed =
    [ loveConquersWith _
        { object = ", \"directObject\": " <> loveWith theVictor }
    , loveConquersWith _
        { verb = "{ \"words\": [ \"conquers\" ], \"modifiers\": [ "
            <> "{ \"phrase\": { \"preposition\": \"in\", \"object\": "
            <> loveWith theVictor
            <> " } } ] }"
        }
    , loveConquersWith _
        { subject = "{ \"conjuncts\": [ " <> loveWith theVictor
            <> ", { \"head\": { \"noun\": \"b\" } } ], \"joiners\": [ "
            <> "{ \"conjunction\": \"and\" } ] }"
        }
    ]
  subjectModifier = "alternatives[0].subject.modifiers[0]"
  tooDeep path = refused
    { path
    , expected: "modifiers nested at most 32 deep"
    , found: "nested deeper than 32"
    }
    []

-- | "Love" with the appositive given, as JSON.
loveWith ∷ String → String
loveWith appositive = "{ \"head\": { \"noun\": \"Love\" }, \"appositive\": "
  <> appositive
  <> " }"

-- | "Love conquers." with a chain of possessives under the subject, the
-- | deepest `levels` levels below the first.
possessives ∷ Int → String
possessives levels = loveConquersWith _
  { subject = "{ \"head\": { \"noun\": \"Love\" }, \"modifiers\": [ "
      <> chainJson levels
      <> " ] }"
  }

-- | "Love conquers." with a chain of possessives under the subject's
-- | appositive, the deepest `levels` levels below the first.
appositivePossessives ∷ Int → String
appositivePossessives levels = loveConquersWith _
  { subject = loveWith
      ( "{ \"head\": { \"noun\": \"victor\" }, \"modifiers\": [ "
          <> chainJson levels
          <> " ] }"
      )
  }

-- | "Love conquers." with `levels` phrases nested under the subject, the
-- | last one's object carrying an appositive with a head alone.
phrasesToAppositive ∷ Int → String
phrasesToAppositive levels = loveConquersWith _
  { subject = phraseChainJson levels }

-- | A noun phrase with `levels` phrases nested below it, one at each
-- | level, the deepest object carrying a head-only appositive, as JSON.
phraseChainJson ∷ Int → String
phraseChainJson levels
  | levels <= 0 = "{ \"head\": { \"noun\": \"x\" }, \"appositive\": "
      <> "{ \"head\": { \"noun\": \"y\" } } }"
  | otherwise = phraseAround (shorterPhraseChain levels)

-- | "x" with a phrase "of" whose object is the noun phrase given, as
-- | JSON.
phraseAround ∷ String → String
phraseAround object = "{ \"head\": { \"noun\": \"x\" }, \"modifiers\": [ "
  <> "{ \"phrase\": { \"preposition\": \"of\", \"object\": "
  <> object
  <> " } } ] }"

-- | The phrase chain one level shorter.
shorterPhraseChain ∷ Int → String
shorterPhraseChain levels = phraseChainJson (levels - 1)

-- | A possessive with `levels` possessives nested below it, one at each
-- | level, as JSON.
chainJson ∷ Int → String
chainJson levels
  | levels <= 0 = "{ \"possessive\": { \"head\": { \"noun\": \"x's\" } } }"
  | otherwise = around (shorterChain levels)
      where
      around inner = "{ \"possessive\": { \"head\": { \"noun\": \"x's\" }, "
        <> "\"modifiers\": [ "
        <> inner
        <> " ] } }"

-- | The chain one level shorter.
shorterChain ∷ Int → String
shorterChain levels = chainJson (levels - 1)

-- | The path from a possessive to the one `levels` levels below it.
nestedPath ∷ Int → String
nestedPath levels =
  joinWith "" (Array.replicate levels ".possessive.modifiers[0]")
