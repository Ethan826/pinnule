-- | Prepositional phrases in JSON v2 (P2-T03 ruling 1), with an object,
-- | a preposition admitting adverbs and at most one adverb of the whole
-- | phrase (G4a). Nesting shares the depth limit of 32 with adverbs.
module Test.Format.AnalysisPhrases (analysisPhrasesSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..))
import Data.Maybe (Maybe(..))
import Data.Monoid (power)
import Domain.Grammar (Analysis, NounPhrase)
import Domain.Grammar.Head as Head
import Domain.Grammar.Modifier (NounModifier)
import Domain.Grammar.Modifier as Modifier
import Domain.Grammar.VerbModifier (VerbModifier)
import Program.Render (checkedAnalysis)
import Test.Analyses
  ( adjectiveWith
  , adverbPhrase
  , analysisOf
  , clauseOf
  , phrase
  , verb
  )
import Test.AnalysisJson (loveConquersWith)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhrase, prepPhraseWith)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisPhrasesSpec ∷ Spec Unit
analysisPhrasesSpec = describe "a prepositional phrase" do
  it "decodes a phrase on a noun, its object's modifiers nested"
    (deferred decodesPhraseOnNoun)
  it "decodes a phrase on a verb with both kinds of adverb"
    (deferred decodesPhraseOnVerb)
  it "refuses a phrase without its object, naming the path"
    (deferred refusesMissingObject)
  it "refuses an article among a phrase's modifiers, naming the path"
    (deferred refusesArticleModifier)
  it "reads conjuncts under a phrase's object as a compound (P2-T04)"
    (deferred readsCompoundObject)
  it "decodes phrases nested 32 deep, and refuses a 33rd at its path"
    (deferred decodesPhraseDepth)
  it "shares the budget between phrases and adverbs, never resetting it"
    (deferred sharesDepthBudget)
  it "refuses two adverbs of a whole phrase at the phrase"
    (deferred refusesTwoAdverbs)
  it "refuses two adverbs of a nested whole phrase at the nested phrase"
    (deferred refusesNestedAdverbs)
  where
  decodesPhraseOnNoun _ =
    decodedAnalysis (subjectWith (phraseJson ofJson ofTheNote ""))
      `shouldEqual` Right
        (loveAs [ onNoun (prepPhrase "of" (phrase "note" [ article "the" ])) ])
  decodesPhraseOnVerb _ =
    decodedAnalysis (verbWith (phraseJson justBelow ofTheNote onlyJson))
      `shouldEqual` Right
        ( loveConquersBy
            [ onVerb
                ( prepPhraseWith
                    { preposition: "below"
                    , ofPreposition: [ adverbPhrase "just" [] ]
                    , ofPhrase: [ adverbPhrase "only" [] ]
                    }
                    (phrase "note" [ article "the" ])
                )
            ]
        )
  refusesMissingObject _ =
    decodedAnalysis (subjectWith "{ \"phrase\": { \"preposition\": \"of\" } }")
      `shouldEqual` refused
        { path: subjectModifier <> ".phrase.object"
        , expected: "an object"
        , found: "nothing"
        }
        []
  refusesArticleModifier _ =
    decodedAnalysis
      (subjectWith (phraseJson ofJson ofTheNote "{ \"article\": \"a\" }"))
      `shouldEqual` refused
        { path: subjectModifier <> ".phrase.modifiers[0]"
        , expected: "one key: \"adverb\""
        , found: "the key \"article\""
        }
        []
  readsCompoundObject _ =
    decodedAnalysis (subjectWith (phraseJson ofJson coordinated ""))
      `shouldEqual` refused
        { path: subjectModifier <> ".phrase.object.conjuncts"
        , expected: "two conjuncts or more"
        , found: "1 conjunct"
        }
        [ { path: subjectModifier <> ".phrase.object.joiners"
          , expected: "an array"
          , found: "nothing"
          }
        ]
  decodesPhraseDepth _ = do
    decodedAnalysis (subjectWith (phraseChainJson 32))
      `shouldEqual` Right (loveAs [ phraseChain 32 ])
    decodedAnalysis (subjectWith (phraseChainJson 33)) `shouldEqual` refused
      (tooDeepAt (subjectModifier <> power phraseLevel 33))
      []
  sharesDepthBudget _ = do
    decodedAnalysis (subjectWith (mixedJson 32))
      `shouldEqual` Right (loveAs [ mixedChain 32 ])
    decodedAnalysis (subjectWith (mixedJson 33)) `shouldEqual` refused
      (tooDeepAt (mixedPath 0))
      [ tooDeepAt (mixedPath 1) ]
  subjectModifier = "alternatives[0].subject.modifiers[0]"
  phraseLevel = ".phrase.object.modifiers[0]"
  mixedPath index = subjectModifier
    <> power ".phrase.object.modifiers[1]" 31
    <> ".phrase.object.modifiers["
    <> show index
    <> "].adjective.modifiers[0]"
  tooDeepAt path =
    { path
    , expected: "modifiers nested at most 32 deep"
    , found: "nested deeper than 32"
    }
  subjectWith item = loveConquersWith _ { subject = loveWith item }
  verbWith item = loveConquersWith _ { verb = conquersWith item }
  loveWith item =
    "{ \"head\": { \"noun\": \"Love\" }, \"modifiers\": [ " <> item <> " ] }"
  conquersWith item =
    "{ \"words\": [ \"conquers\" ], \"modifiers\": [ " <> item <> " ] }"
  ofTheNote = "{ \"head\": { \"noun\": \"note\" }, "
    <> "\"modifiers\": [ { \"article\": \"the\" } ] }"
  coordinated = "{ \"conjuncts\": [ { \"head\": { \"noun\": \"note\" } } ] }"
  justBelow =
    "{ \"word\": \"below\", \"modifiers\": [ { \"adverb\": \"just\" } ] }"
  onlyJson = "{ \"adverb\": \"only\" }"
  article = Modifier.Article
  twoAdverbs = onlyJson <> ", { \"adverb\": \"even\" }"
  refusal path = Left
    [ path <> ": the print draws one adverb of a whole phrase and no more" ]
  refusesTwoAdverbs _ =
    checkedAnalysis
      ( loveConquersWith _
          { sentence = "\"Love only even of x conquers.\""
          , subject = loveWith (phraseJson ofJson (objectJson []) twoAdverbs)
          }
      )
      `shouldEqual` refusal (subjectModifier <> ".phrase")
  refusesNestedAdverbs _ =
    checkedAnalysis
      ( loveConquersWith _
          { sentence = "\"Love of x only even of x conquers.\""
          , subject = loveWith (phraseJson ofJson (objectJson [ nested ]) "")
          }
      )
      `shouldEqual` refusal (subjectModifier <> phraseLevel <> ".phrase")
    where
    nested = phraseJson ofJson (objectJson []) twoAdverbs

-- | A phrase as JSON: its preposition and its object as JSON text, and
-- | the items of its modifiers' list, if any.
phraseJson ∷ String → String → String → String
phraseJson preposition object modifiers =
  "{ \"phrase\": { \"preposition\": " <> preposition <> ", \"object\": "
    <> object
    <> listed
    <> " } }"
  where
  listed = if modifiers == "" then "" else listOf modifiers
  listOf items = ", \"modifiers\": [ " <> items <> " ]"

-- | A chain of phrases `levels` levels deep below the first, one in each
-- | object, as JSON.
phraseChainJson ∷ Int → String
phraseChainJson levels = phraseJson ofJson (objectJson (jsonBelow levels)) ""

jsonBelow ∷ Int → Array String
jsonBelow levels
  | levels <= 0 = []
  | otherwise = [ shorterJson levels ]

shorterJson ∷ Int → String
shorterJson levels = phraseChainJson (levels - 1)

phraseChain ∷ Int → NounModifier
phraseChain levels = onNoun (prepPhrase "of" (objectOf (chainBelow levels)))

chainBelow ∷ Int → Array NounModifier
chainBelow levels
  | levels <= 0 = []
  | otherwise = [ shorterChain levels ]

shorterChain ∷ Int → NounModifier
shorterChain levels = phraseChain (levels - 1)

-- | A chain whose deepest word lies `levels` levels below its first
-- | modifier: phrases, each object carrying an adjective with an adverb
-- | and the next phrase, alternating, down to an adjective and its
-- | adverb.
mixedJson ∷ Int → String
mixedJson levels
  | levels <= 1 = adjectiveAdverbJson
  | otherwise = mixedPhraseJson levels

mixedPhraseJson ∷ Int → String
mixedPhraseJson levels = phraseJson ofJson (objectJson inner) ""
  where
  inner = [ adjectiveAdverbJson, mixedJson (levels - 1) ]

-- | The preposition "of" as JSON.
ofJson ∷ String
ofJson = "\"of\""

mixedChain ∷ Int → NounModifier
mixedChain levels
  | levels <= 1 = adjectiveAdverb
  | otherwise = mixedPhrase levels

mixedPhrase ∷ Int → NounModifier
mixedPhrase levels = onNoun (prepPhrase "of" (objectOf inner))
  where
  inner = [ adjectiveAdverb, mixedChain (levels - 1) ]

adjectiveAdverbJson ∷ String
adjectiveAdverbJson = "{ \"adjective\": { \"word\": \"x\", "
  <> "\"modifiers\": [ { \"adverb\": \"x\" } ] } }"

adjectiveAdverb ∷ NounModifier
adjectiveAdverb = adjectiveWith "x" [ adverbPhrase "x" [] ]

-- | An object "x" with the modifiers given, as JSON.
objectJson ∷ Array String → String
objectJson modifiers = "{ \"head\": { \"noun\": \"x\" }, \"modifiers\": [ "
  <> joined
  <> " ] }"
  where
  joined = Array.intercalate ", " modifiers

objectOf ∷ Array NounModifier → NounPhrase
objectOf modifiers = { head: Head.Noun "x", modifiers, appositive: Nothing }

-- | "Love conquers." with the subject's modifiers given.
loveAs ∷ Array NounModifier → Analysis
loveAs modifiers = analysisOf "Love conquers." []
  (clauseOf (phrase "Love" modifiers) (verb "conquers" []) Nothing [])

-- | "Love conquers." with the verb's modifiers given.
loveConquersBy ∷ Array VerbModifier → Analysis
loveConquersBy modifiers = analysisOf "Love conquers." []
  (clauseOf (phrase "Love" []) (verb "conquers" []) Nothing modifiers)
