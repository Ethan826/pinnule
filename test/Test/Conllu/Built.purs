-- | Sentences built in a test rather than decoded (P2-T06 ruling 3), and
-- | the mapping's outcome on them as a refusal's code and culprit. Each
-- | word is built through `Domain.Dependencies`' smart constructors, as
-- | the decoder builds it.
module Test.Conllu.Built
  ( mapped
  , codeAndCulprit
  , word
  , sentenceOf
  , chain
  , chainLength
  ) where

import Prelude

import Data.Array as Array
import Data.Bifunctor (lmap)
import Data.Either (Either)
import Data.String (joinWith)
import Data.Variant (Variant, match)
import Domain.Dependencies
  ( Dependencies
  , SyntacticWord
  , mkHead
  , mkWordId
  )
import Domain.Grammar (Analysis)
import Features.FromDependencies
  ( DependencyErrors
  , analysisOf
  , culpritText
  , refusalCode
  )

-- | How many adverbs the deep chain holds: deep enough that reading it
-- | by recursion would overflow the stack.
chainLength ∷ Int
chainLength = 20000

mapped ∷ Dependencies → Either (Variant (DependencyErrors ())) Analysis
mapped sentence = analysisOf sentence

-- | The refusal's code and culprit, or the analysis.
codeAndCulprit
  ∷ Either (Variant (DependencyErrors ())) Analysis → Either String Analysis
codeAndCulprit outcome = lmap named outcome
  where
  named failure = match { refusedDependencies: codeAt } failure
  codeAt refusal =
    refusalCode refusal.kind <> " at " <> culpritText refusal.culprit

-- | The word numbered so, with the HEAD numbered so; none if either
-- | number names no ID or HEAD, which a test then sees as a missing word.
word ∷ Int → String → String → Int → String → Array SyntacticWord
word id form upos head relation =
  Array.fromFoldable (wordWith <$> mkWordId id <*> mkHead head)
  where
  wordWith wordId headId =
    { id: wordId
    , form
    , upos
    , head: headId
    , relation
    , spaceAfter: true
    , opaque:
        { lemma: "_", xpos: "_", feats: "_", deps: "_", misc: "_" }
    }

-- | The words in order, and their forms joined by spaces as the text.
sentenceOf ∷ Array (Array SyntacticWord) → Dependencies
sentenceOf written =
  { text: joinWith " " (map _.form words)
  , words
  , multiwordTokens: []
  , emptyNodes: []
  }
  where
  words = Array.concat written

-- | "Birds sing very very …": each adverb modifies the next one after it
-- | toward the verb, the first the verb itself.
chain ∷ Int → Dependencies
chain length = sentenceOf
  ( [ word 1 "Birds" "NOUN" 2 "nsubj", word 2 "sing" "VERB" 0 "root" ]
      <> Array.mapWithIndex adverb (Array.replicate length "very")
  )
  where
  adverb index form = word (index + 3) form "ADV" (index + 2) "advmod"
