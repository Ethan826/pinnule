-- | Complements in JSON v2 (P3-T01 ruling 1): `subjectiveComplement` and
-- | `objectiveComplement` on a predicate part, `sharedComplement` on a
-- | compound predicate, each an attribute: a noun phrase, an adjective
-- | with its adverbs, or a compound of these. Each refusal of ruling 2
-- | names its path and its message, and the depth limit counts the levels
-- | inside an attribute.
module Test.Format.AnalysisComplements (analysisComplementsSpec) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Monoid (power)
import Data.String (joinWith)
import Domain.Grammar (Analysis)
import Domain.Grammar.Complement (Complement(..))
import Domain.Grammar.Coordination (Compound(..))
import Domain.Grammar.Modifier (AdverbPhrase)
import Test.Analyses (adverbPhrase, phrase)
import Test.ComplementAnalyses
  ( adjectiveOf
  , complementedOf
  , oneClause
  , partWith
  , reallyInsane
  )
import Test.CompoundJson (documentOf, nounJson, partJson)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisComplementsSpec ∷ Spec Unit
analysisComplementsSpec = describe "Format.Analysis, complements" do
  it "decodes an adjective complement with an adverb of an adverb"
    $ deferred \_ →
        decodedAnalysis reallyInsaneJson `shouldEqual` Right reallyInsane
  it "refuses a phrase as an attribute, at its path" $ deferred \_ →
    decodedAnalysis (single (subjective phraseJson)) `shouldEqual` refused
      { path: predicate <> ".subjectiveComplement.phrase"
      , expected: "a phrase as complement is not drawn yet"
      , found: "an object"
      }
      []
  it "refuses an objective complement with no direct object" $ deferred \_ →
    decodedAnalysis (single (objective queen)) `shouldEqual` refused
      { path: predicate <> ".objectiveComplement"
      , expected: "an objective complement needs a direct object"
      , found: "an object"
      }
      []
  it "refuses a subjective complement beside an object of either kind"
    $ deferred \_ → do
        decodedAnalysis (single (object <> subjective queen))
          `shouldEqual` takesNoObject ".subjectiveComplement"
        decodedAnalysis
          (single (object <> subjective queen <> objective queen))
          `shouldEqual` takesNoObject ".subjectiveComplement"
  it "refuses a part's own complement beside a shared one" $ deferred \_ →
    decodedAnalysis (parts [ bare, partWithJson (subjective queen) ] shared)
      `shouldEqual` refused
        { path: predicate <> ".conjuncts[1].subjectiveComplement"
        , expected: "no complement of its own beside the shared complement"
        , found: "an object"
        }
        []
  it "refuses a part's own object beside a shared complement" $ deferred \_ →
    decodedAnalysis (parts [ bare, partWithJson object ] shared)
      `shouldEqual` takesNoObject ".conjuncts[1].directObject"
  it "refuses a subjective complement on a part beside a shared object"
    $ deferred \_ →
        decodedAnalysis
          (parts [ bare, partWithJson (subjective queen) ] sharedObject)
          `shouldEqual` takesNoObject ".conjuncts[1].subjectiveComplement"
  it "refuses a shared complement beside a shared object" $ deferred \_ →
    decodedAnalysis (parts [ bare, bare ] (shared <> sharedObject))
      `shouldEqual` refused
        { path: predicate <> ".sharedComplement"
        , expected: "no shared complement beside the shared object"
        , found: "an object"
        }
        []
  it "refuses a shared complement on a predicate of one part"
    $ deferred \_ →
        decodedAnalysis (single shared) `shouldEqual` refused
          { path: predicate <> ".sharedComplement"
          , expected: "no such field"
          , found: "an object"
          }
          []
  it "refuses an objective complement on a part beside a shared object"
    $ deferred \_ →
        decodedAnalysis
          (parts [ partWithJson (objective queen), bare ] sharedObject)
          `shouldEqual` refused
            { path: predicate <> ".conjuncts[0].objectiveComplement"
            , expected: "an objective complement on a shared object is "
                <> "not drawn yet"
            , found: "an object"
            }
            []
  it "refuses a compound appositive on a conjunct of a compound attribute"
    $ deferred \_ → do
        decodedAnalysis (single (object <> objective appositiveConjunct))
          `shouldEqual` onConjunct ".objectiveComplement"
        decodedAnalysis (single (subjective appositiveConjunct))
          `shouldEqual` onConjunct ".subjectiveComplement"
  it "refuses an adjective attribute with a phrase or an \"as\""
    $ deferred \_ → do
        decodedAnalysis (single (subjective (adjectiveWith phraseJson)))
          `shouldEqual` adverbOnly "the key \"phrase\""
        decodedAnalysis
          (single (subjective (adjectiveWith "{ \"as\": \"as\" }")))
          `shouldEqual` adverbOnly "the key \"as\""
  it "decodes an attribute with 32 levels of modifiers nested below it"
    $ deferred \_ →
        decodedAnalysis (single (subjective (chainJson 32)))
          `shouldEqual` Right (chainedAnalysis 32)
  it "refuses a 33rd level inside an attribute, naming its path"
    $ deferred \_ →
        decodedAnalysis (single (subjective (chainJson 33))) `shouldEqual`
          refused
            { path: predicate <> ".subjectiveComplement.adjective"
                <> power ".modifiers[0].adverb" 32
                <> ".modifiers[0]"
            , expected: "modifiers nested at most 32 deep"
            , found: "nested deeper than 32"
            }
            []
  where
  predicate = "alternatives[0].predicate"
  takesNoObject field = refused
    { path: predicate <> field
    , expected: "a subjective complement takes no object"
    , found: "an object"
    }
    []
  onConjunct field = refused
    { path: predicate <> field <> ".conjuncts[1].appositive"
    , expected: "a simple appositive: a compound appositive on a conjunct "
        <> "is not drawn yet"
    , found: "an object"
    }
    []
  adverbOnly found = refused
    { path: predicate <> ".subjectiveComplement.adjective.modifiers[0]"
    , expected: "one key: \"adverb\""
    , found
    }
    []
  single fields = documentOf (nounJson "S")
    ("{ \"verb\": { \"words\": [ \"is\" ] }" <> fields <> " }")
  parts items fields = documentOf (nounJson "S")
    ( "{ \"conjuncts\": [ " <> joined items
        <> " ], \"joiners\": [ { \"conjunction\": \"and\" } ]"
        <> fields
        <> " }"
    )
  joined items = joinWith ", " items
  bare = partJson "is"
  partWithJson fields =
    "{ \"verb\": { \"words\": [ \"is\" ] }" <> fields <> " }"
  subjective attribute = ", \"subjectiveComplement\": " <> attribute
  objective attribute = ", \"objectiveComplement\": " <> attribute
  object = ", \"directObject\": " <> nounJson "O"
  shared = ", \"sharedComplement\": " <> queen
  sharedObject = ", \"sharedObject\": " <> nounJson "O"
  queen = nounJson "queen"
  phraseJson = "{ \"phrase\": { \"preposition\": \"of\", \"object\": "
    <> nounJson "courage"
    <> " } }"
  appositiveConjunct = "{ \"conjuncts\": [ { \"adjective\": \"wise\" }, "
    <> "{ \"head\": { \"noun\": \"queen\" }, \"appositive\": "
    <> "{ \"conjuncts\": [ "
    <> nounJson "ruler"
    <> ", "
    <> nounJson "judge"
    <> " ], \"joiners\": [ { \"conjunction\": \"and\" } ] } } ], "
    <> "\"joiners\": [ { \"conjunction\": \"and\" } ] }"
  adjectiveWith modifier = "{ \"adjective\": { \"word\": \"full\", "
    <> "\"modifiers\": [ "
    <> modifier
    <> " ] } }"

-- | "Critics thought Hamlet not really insane.", as JSON.
reallyInsaneJson ∷ String
reallyInsaneJson = "{ \"format\": 2, \"sentence\": "
  <> "\"Critics thought Hamlet not really insane.\", \"alternatives\": [ "
  <> "{ \"subject\": "
  <> nounJson "Critics"
  <> ", \"predicate\": { \"verb\": { \"words\": [ \"thought\" ] }, "
  <> "\"directObject\": "
  <> nounJson "Hamlet"
  <> ", \"objectiveComplement\": { \"adjective\": { \"word\": \"insane\", "
  <> "\"modifiers\": [ { \"adverb\": { \"word\": \"really\", \"modifiers\": "
  <> "[ { \"adverb\": \"not\" } ] } } ] } } } } ] }"

-- | An adjective attribute with `levels` levels of adverbs below it, one
-- | at each level, as JSON.
chainJson ∷ Int → String
chainJson levels = "{ \"adjective\": " <> wordJson levels <> " }"
  where
  wordJson remaining
    | remaining <= 0 = "\"very\""
    | otherwise = objectAround (shorterJson remaining)
  objectAround inner = "{ \"word\": \"very\", \"modifiers\": [ " <> inner
    <> " ] }"
  shorterJson remaining = adverbJson (remaining - 1)
  adverbJson remaining = "{ \"adverb\": " <> wordJson remaining <> " }"

-- | The analysis `single` decodes the chain to.
chainedAnalysis ∷ Int → Analysis
chainedAnalysis levels = oneClause "Compounds are tested." (phrase "S" [])
  ( complementedOf
      ( Single
          ( partWith { words: NonEmptyArray.singleton "is", modifiers: [] }
              Nothing
              (Just (Subjective (Single (adjectiveOf "very" (below levels)))))
          )
      )
      Nothing
      Nothing
      []
  )
  where
  below remaining
    | remaining <= 0 = []
    | otherwise = [ shorterChain remaining ]

-- | An adverb "very" with `levels` levels of adverbs below it.
chain ∷ Int → AdverbPhrase
chain levels
  | levels <= 0 = adverbPhrase "very" []
  | otherwise = veryOver (shorterChain levels)

-- | The chain one level shorter.
shorterChain ∷ Int → AdverbPhrase
shorterChain levels = chain (levels - 1)

-- | "very", modified by the chain given.
veryOver ∷ AdverbPhrase → AdverbPhrase
veryOver below = adverbPhrase "very" [ below ]
