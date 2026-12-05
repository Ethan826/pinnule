-- | How deep the mapping reads (P2-T06 review F2): as deep as JSON v2
-- | nests, counted as its decoder counts, so the deepest chain it reads
-- | maps to what the decoder gives for the same analysis, and one level
-- | more is refused at that word. A chain of any depth is read within the
-- | stack, and an unread relation in it, above or below the deepest level,
-- | is reported before its depth (review F9).
module Test.Features.FromDependenciesDepth (fromDependenciesDepthSpec) where

import Prelude

import Data.Array as Array
import Data.Either (Either(..), hush, isRight)
import Domain.Dependencies (Dependencies, wordIdNumber)
import Format.Analysis (decodeAnalysis)
import Test.Conllu.Built
  ( chain
  , chainLength
  , codeAndCulprit
  , mapped
  , sentenceOf
  , word
  )
import Test.Deferred (deferred)
import Test.Spec (Spec, describe, it)
import Test.Spec.Assertions (shouldEqual)

-- | How many adverbs the chain beside another adverb holds: deep enough
-- | that ordering the verb's two modifiers by recursing through each
-- | one's subtree would overflow the stack, which `chainLength` is not
-- | (a recursive `firstOf` overflows here, and not at 20,000).
besideLength ∷ Int
besideLength = 50000

-- | The most adverbs a chain on the verb holds in JSON v2, and the most
-- | phrases a chain on the subject holds: one, and 32 levels below it
-- | (`Format.Analysis.Modifier.deepestNesting`).
deepestChain ∷ Int
deepestChain = 33

fromDependenciesDepthSpec ∷ Spec Unit
fromDependenciesDepthSpec = describe "Features.FromDependencies, depth" do
  it "refuses a chain of adverbs too deep to draw, by name" $ deferred \_ →
    codeAndCulprit (mapped (chain chainLength)) `shouldEqual`
      Left "too-deep at 36"
  it "orders a verb's modifiers beside a deep chain within the stack"
    $ deferred \_ →
        codeAndCulprit (mapped (chainBeside besideLength)) `shouldEqual`
          Left "too-deep at 37"
  it "maps the deepest chain JSON v2 reads as JSON v2 decodes it" $ deferred
    \_ → do
      isRight (decodeAnalysis (chainJson deepestChain)) `shouldEqual` true
      hush (mapped (chain deepestChain)) `shouldEqual`
        hush (decodeAnalysis (chainJson deepestChain))
  it "refuses one adverb more than JSON v2 reads, at that adverb" $ deferred
    \_ →
      codeAndCulprit (mapped (chain (deepestChain + 1))) `shouldEqual`
        Left "too-deep at 36"
  it "reports an unread relation in a deep chain, not its depth" $ deferred
    \_ →
      codeAndCulprit (mapped (complementFirst (chain chainLength)))
        `shouldEqual` Left "unsupported-relation at 3"
  it "reports an unread relation below the deepest level, not its depth"
    $ deferred \_ →
        codeAndCulprit (mapped (auxiliaryBelow (deepestChain + 1)))
          `shouldEqual` Left "unsupported-relation at 37"
  it "reports an unread relation at the foot of a deep chain" $ deferred
    \_ →
      codeAndCulprit (mapped (auxiliaryBelow chainLength)) `shouldEqual`
        Left ("unsupported-relation at " <> show (chainLength + 3))
  it "maps the deepest chain of phrases JSON v2 reads as it decodes it"
    $ deferred \_ → do
        isRight (decodeAnalysis (phrasesJson deepestChain)) `shouldEqual` true
        hush (mapped (phrases deepestChain)) `shouldEqual`
          hush (decodeAnalysis (phrasesJson deepestChain))
  it "refuses one phrase more than JSON v2 reads, at its object" $ deferred
    \_ →
      codeAndCulprit (mapped (phrases (deepestChain + 1))) `shouldEqual`
        Left "too-deep at 69"

-- | "Birds sing loudly very very …": two adverbs on the verb, "loudly"
-- | and the first "very", each later "very" modifying the one before it,
-- | so the verb's modifiers must be put in order.
chainBeside ∷ Int → Dependencies
chainBeside length = sentenceOf
  ( [ word 1 "Birds" "NOUN" 2 "nsubj"
    , word 2 "sing" "VERB" 0 "root"
    , word 3 "loudly" "ADV" 2 "advmod"
    , word 4 "very" "ADV" 2 "advmod"
    ]
      <> Array.mapWithIndex adverb (Array.replicate (length - 1) "very")
  )
  where
  adverb index form = word (index + 5) form "ADV" (index + 4) "advmod"

-- | The chain with its first adverb's relation `xcomp`, which Phase 2
-- | does not read.
complementFirst ∷ Dependencies → Dependencies
complementFirst sentence = sentence { words = map complement sentence.words }
  where
  complement item
    | wordIdNumber item.id == 3 = item { relation = "xcomp" }
    | otherwise = item

-- | The chain of adverbs with an auxiliary on its last adverb, which no
-- | adverb takes (review F9).
auxiliaryBelow ∷ Int → Dependencies
auxiliaryBelow length = sentence
  { text = sentence.text <> " can"
  , words = sentence.words <> word (length + 3) "can" "AUX" (length + 2) "aux"
  }
  where
  sentence = chain length

-- | The chain as a JSON v2 document: each adverb modifies the one before
-- | it, the first the verb.
chainJson ∷ Int → String
chainJson length = "{ \"format\": 2, \"sentence\": "
  <> show (chain length).text
  <> ", \"alternatives\": [ { \"subject\": { \"head\": { \"noun\": "
  <> "\"Birds\" } }, \"predicate\": { \"verb\": { \"words\": [ \"sing\" ], "
  <> "\"modifiers\": [ { \"adverb\": "
  <> adverbJson length
  <> " } ] } } } ] }"

-- | An adverb with the rest of the chain below it.
adverbJson ∷ Int → String
adverbJson remaining
  | remaining <= 1 = "\"very\""
  | otherwise = veryAbove remaining

-- | "very" with the rest of the chain as its one modifier.
veryAbove ∷ Int → String
veryAbove remaining = "{ \"word\": \"very\", \"modifiers\": [ { \"adverb\": "
  <> adverbJson (remaining - 1)
  <> " } ] }"

-- | "Birds of birds of … birds sing": each phrase modifies the noun
-- | before it, the first the subject.
phrases ∷ Int → Dependencies
phrases length = sentenceOf
  ( [ word 1 "Birds" "NOUN" verbId "nsubj" ]
      <> Array.concat (Array.mapWithIndex phrase (Array.replicate length "of"))
      <> [ word verbId "sing" "VERB" 0 "root" ]
  )
  where
  verbId = 2 * length + 2
  phrase index preposition =
    [ word (2 * index + 2) preposition "ADP" (2 * index + 3) "case"
    , word (2 * index + 3) "birds" "NOUN" (nounBefore index) "nmod"
    ]
  nounBefore index = if index == 0 then 1 else 2 * index + 1

-- | The phrases as a JSON v2 document.
phrasesJson ∷ Int → String
phrasesJson length = "{ \"format\": 2, \"sentence\": "
  <> show (phrases length).text
  <> ", \"alternatives\": [ { \"subject\": { \"head\": { \"noun\": "
  <> "\"Birds\" }, \"modifiers\": [ "
  <> phraseJson length
  <> " ] }, \"predicate\": { \"verb\": { \"words\": [ \"sing\" ] } } } ] }"

-- | A phrase with the rest of the chain inside its object.
phraseJson ∷ Int → String
phraseJson remaining = "{ \"phrase\": { \"preposition\": \"of\", "
  <> "\"object\": { \"head\": { \"noun\": \"birds\" }"
  <> inner
  <> " } } }"
  where
  inner
    | remaining <= 1 = ""
    | otherwise = modifiersBelow remaining

-- | A `modifiers` field holding the rest of the chain.
modifiersBelow ∷ Int → String
modifiersBelow remaining =
  ", \"modifiers\": [ " <> phraseJson (remaining - 1) <> " ]"
