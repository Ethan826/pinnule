-- | A word written as an object (P2-T02 ruling 1): under `adjective` and
-- | `adverb` it carries the adverbs that modify it, to any depth, and a
-- | string stays its short form; under `article` and `noun` it is not
-- | supported yet (`Test.Format.AnalysisLater`). Each failure names its
-- | path.
module Test.Format.AnalysisModifiers (analysisModifiersSpec) where

import Prelude

import Data.Either (Either(..))
import Data.Foldable (for_)
import Data.Maybe (Maybe(..))
import Data.Monoid (power)
import Domain.Grammar (Analysis, NounPhrase)
import Domain.Grammar.Modifier (AdverbPhrase)
import Domain.Grammar.VerbModifier (VerbModifier)
import Domain.Grammar.VerbModifier as VerbModifier
import Test.Analyses
  ( adjectiveWith
  , adverb
  , adverbPhrase
  , adverbWith
  , analysisOf
  , clauseOf
  , phrase
  , verb
  )
import Test.AnalysisJson (loveConquersWith)
import Test.Deferred (deferred)
import Test.Format.AnalysisOutcome (decodedAnalysis, refused)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

analysisModifiersSpec ∷ Spec Unit
analysisModifiersSpec = describe "a word as an object" do
  it "decodes an adverb's adverbs, to three levels"
    (deferred decodesAdverbsOfAdverb)
  it "decodes an adjective's adverbs" (deferred decodesAdverbsOfAdjective)
  it "reads an object's modifiers left out, empty or null as none"
    (deferred readsNoModifiers)
  it "refuses a noun among an adverb's modifiers, naming its path"
    (deferred refusesNounUnderAdverb)
  it "refuses an empty word object, naming the missing word's path"
    (deferred refusesEmptyWordObject)
  it "refuses an unknown field in a word object, at depth"
    (deferred refusesDeepExtra)
  it "decodes a modifier with 32 levels of modifiers nested below it"
    (deferred decodesDeepestChain)
  it "refuses a 33rd level, naming its path" $ deferred \_ →
    decodedAnalysis (conquersWith (chainJson 33)) `shouldEqual` tooDeep
  it "refuses 500 levels at the 33rd, without running out of stack"
    $ deferred \_ →
        decodedAnalysis (conquersWith (chainJson 500)) `shouldEqual` tooDeep
  where
  decodesAdverbsOfAdverb _ =
    decodedAnalysis (conquersWith stillMoreRapidly)
      `shouldEqual` Right
        ( loveConquersBy
            [ adverbWith "rapidly"
                [ adverbPhrase "more" [ adverbPhrase "still" [] ] ]
            ]
        )
  decodesAdverbsOfAdjective _ =
    decodedAnalysis (loveConquersWith _ { subject = loveWith highlyTrue })
      `shouldEqual` Right (loveConquersAs highlyTrueLove)
  readsNoModifiers _ =
    for_ [ "", ", \"modifiers\": []", ", \"modifiers\": null" ] \spelling →
      decodedAnalysis (conquersWith (adverbObject spelling))
        `shouldEqual` Right (loveConquersBy [ adverb "now" ])
  refusesNounUnderAdverb _ =
    decodedAnalysis (conquersWith nounUnderAdverb) `shouldEqual` refused
      { path: verbModifier <> ".adverb.modifiers[0]"
      , expected: "one key: \"adverb\""
      , found: "the key \"noun\""
      }
      []
  refusesEmptyWordObject _ =
    decodedAnalysis (conquersWith "{ \"adverb\": {} }") `shouldEqual` refused
      { path: verbModifier <> ".adverb.word"
      , expected: "a string"
      , found: "nothing"
      }
      []
  refusesDeepExtra _ =
    decodedAnalysis (conquersWith deepExtra) `shouldEqual` refused
      { path: verbModifier <> ".adverb.modifiers[0].adverb.extra"
      , expected: "no such field"
      , found: "1"
      }
      []
  decodesDeepestChain _ =
    decodedAnalysis (conquersWith (chainJson 32))
      `shouldEqual` Right (loveConquersBy [ VerbModifier.Adverb (chain 32) ])
  verbModifier = "alternatives[0].predicate.verb.modifiers[0]"
  tooDeep = refused
    { path: verbModifier <> power ".adverb.modifiers[0]" 33
    , expected: "modifiers nested at most 32 deep"
    , found: "nested deeper than 32"
    }
    []
  highlyTrueLove =
    phrase "Love" [ adjectiveWith "true" [ adverbPhrase "highly" [] ] ]
  conquersWith item = loveConquersWith _ { verb = verbWith item }
  verbWith item =
    "{ \"words\": [ \"conquers\" ], \"modifiers\": [ " <> item <> " ] }"
  loveWith item =
    "{ \"head\": { \"noun\": \"Love\" }, \"modifiers\": [ " <> item <> " ] }"
  stillMoreRapidly = "{ \"adverb\": { \"word\": \"rapidly\", \"modifiers\": "
    <> "[ { \"adverb\": { \"word\": \"more\", \"modifiers\": "
    <> "[ { \"adverb\": \"still\" } ] } } ] } }"
  highlyTrue = "{ \"adjective\": { \"word\": \"true\", \"modifiers\": "
    <> "[ { \"adverb\": \"highly\" } ] } }"
  adverbObject spelling =
    "{ \"adverb\": { \"word\": \"now\"" <> spelling <> " } }"
  nounUnderAdverb = "{ \"adverb\": { \"word\": \"now\", \"modifiers\": "
    <> "[ { \"noun\": \"very\" } ] } }"
  deepExtra = "{ \"adverb\": { \"word\": \"now\", \"modifiers\": "
    <> "[ { \"adverb\": { \"word\": \"very\", \"extra\": 1 } } ] } }"

-- | An adverb of the verb with `levels` levels of adverbs nested below
-- | it, one at each level, as JSON.
chainJson ∷ Int → String
chainJson levels = "{ \"adverb\": " <> wordJson levels <> " }"
  where
  wordJson remaining
    | remaining <= 0 = "\"very\""
    | otherwise = objectAround (shorterJson remaining)
  objectAround inner = opening <> inner <> closing
  opening = "{ \"word\": \"very\", \"modifiers\": [ "
  closing = " ] }"
  shorterJson remaining = chainJson (remaining - 1)

-- | The same chain as the analysis holds it.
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

-- | "Love conquers.", whatever words the verb's modifiers hold: decoding
-- | does not compare words with the sentence.
loveConquersBy ∷ Array VerbModifier → Analysis
loveConquersBy modifiers = analysisOf "Love conquers." []
  (clauseOf (phrase "Love" []) (verb "conquers" []) Nothing modifiers)

-- | "Love conquers.", with the subject given.
loveConquersAs ∷ NounPhrase → Analysis
loveConquersAs subject = analysisOf "Love conquers." []
  (clauseOf subject (verb "conquers" []) Nothing [])
