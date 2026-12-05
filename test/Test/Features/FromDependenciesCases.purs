-- | The mapping on sentences built in the test (P2-T06 ruling 3): a short
-- | chain of adverbs, a word no head reaches, refusals of one kind
-- | reported in sentence order whatever the tree's shape, and modifiers
-- | ordered by the first word anywhere below each; a refusal found below a
-- | word that is itself refused (review F9); and the decoder on a
-- | chain of heads twenty thousand deep.
module Test.Features.FromDependenciesCases (fromDependenciesCasesSpec) where

import Prelude

import Data.Either (Either(..), hush, isRight)
import Data.String (joinWith)
import Domain.Dependencies (Dependencies, headNumber, wordIdNumber)
import Format.Analysis (decodeAnalysis)
import Test.Conllu.Built
  ( chain
  , chainLength
  , codeAndCulprit
  , mapped
  , sentenceOf
  , word
  )
import Test.Conllu.Verdict (decoded)
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

fromDependenciesCasesSpec ∷ Spec Unit
fromDependenciesCasesSpec = describe "Features.FromDependencies, cases" do
  it "orders modifiers by the first word anywhere below each" $ deferred
    \_ → do
      isRight (decodeAnalysis interleavedJson) `shouldEqual` true
      hush (mapped interleaved) `shouldEqual`
        hush (decodeAnalysis interleavedJson)
  it "maps a short chain of adverbs" $ deferred \_ →
    isRight (mapped (chain 3)) `shouldEqual` true
  it "decodes a chain of heads twenty thousand deep" $ deferred \_ →
    isRight (decoded (chainText chainLength)) `shouldEqual` true
  it "refuses a word that no head reaches, by its ID" $ deferred \_ →
    codeAndCulprit (mapped unreached) `shouldEqual`
      Left "unplaced-word at 3"
  it "reports the first refusal of a kind in sentence order" $ deferred \_ →
    codeAndCulprit (mapped deepFirst) `shouldEqual`
      Left "unsupported-relation at 2"
  it "reports a refusal inside an unread word before the word itself"
    $ deferred \_ →
        codeAndCulprit (mapped insideUnread) `shouldEqual`
          Left "unsupported-relation at 1"

-- | "Birds sing much loudly more quickly": "much" modifies "more", which
-- | modifies "quickly", so the first word below "quickly" is "much", two
-- | levels down and before "loudly", and "quickly" comes first.
interleaved ∷ Dependencies
interleaved = sentenceOf
  [ word 1 "Birds" "NOUN" 2 "nsubj"
  , word 2 "sing" "VERB" 0 "root"
  , word 3 "much" "ADV" 5 "advmod"
  , word 4 "loudly" "ADV" 2 "advmod"
  , word 5 "more" "ADV" 6 "advmod"
  , word 6 "quickly" "ADV" 2 "advmod"
  ]

interleavedJson ∷ String
interleavedJson = "{ \"format\": 2, \"sentence\": "
  <> "\"Birds sing much loudly more quickly\", \"alternatives\": [ { "
  <> "\"subject\": { \"head\": { \"noun\": \"Birds\" } }, \"predicate\": "
  <> "{ \"verb\": { \"words\": [ \"sing\" ], \"modifiers\": [ "
  <> "{ \"adverb\": { \"word\": \"quickly\", \"modifiers\": [ { \"adverb\": "
  <> "{ \"word\": \"more\", \"modifiers\": [ { \"adverb\": \"much\" } ] } "
  <> "} ] } }, { \"adverb\": \"loudly\" } ] } } } ] }"

-- | The chain as CoNLL-U text.
chainText ∷ Int → String
chainText length = joinWith "\n"
  ([ "# text = " <> sentence.text ] <> map row sentence.words)
  where
  sentence = chain length
  row item = joinWith "\t"
    [ show (wordIdNumber item.id)
    , item.form
    , "_"
    , item.upos
    , "_"
    , "_"
    , show (headNumber item.head)
    , item.relation
    , "_"
    , "_"
    ]

-- | "Birds sing loudly", the adverb's head a word that does not exist.
unreached ∷ Dependencies
unreached = sentenceOf
  [ word 1 "Birds" "NOUN" 2 "nsubj"
  , word 2 "sing" "VERB" 0 "root"
  , word 3 "loudly" "ADV" 9 "advmod"
  ]

-- | "Birds very sing happy": an adverb on the subject, two levels down,
-- | comes before an unread relation on the verb, one level down.
deepFirst ∷ Dependencies
deepFirst = sentenceOf
  [ word 1 "Birds" "NOUN" 3 "nsubj"
  , word 2 "very" "ADV" 1 "advmod"
  , word 3 "sing" "VERB" 0 "root"
  , word 4 "happy" "ADJ" 3 "xcomp"
  ]

-- | "will seeds Birds sing" (review F9): an object on the subject, unread
-- | there, and below it an auxiliary at an earlier word, which no noun
-- | takes, wherever the object stood.
insideUnread ∷ Dependencies
insideUnread = sentenceOf
  [ word 1 "will" "AUX" 2 "aux"
  , word 2 "seeds" "NOUN" 3 "obj"
  , word 3 "Birds" "NOUN" 4 "nsubj"
  , word 4 "sing" "VERB" 0 "root"
  ]
