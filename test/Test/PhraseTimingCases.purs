-- | Two chains of prepositional phrases at the supported depth, 32, each
-- | phrase in the object of the one before (review round 4, F2), drawn
-- | through validation, notation and the public layout entry point
-- | (`Test.Features.LayoutPhraseTiming` counts the words each measures,
-- | in a child process):
-- |
-- | - "only in pond" 32 deep, every phrase modified as a whole by
-- |   "only", with the fixed metric at the reference settings;
-- | - "alongside the blue pond" 32 deep, every object widened by its
-- |   article and adjective, with the widened-slot fixture's metric and
-- |   settings (`Test.Features.LayoutPhraseWidened`).
-- |
-- | Each case is a function of the counting function its metric's
-- | advance runs on every word measured (`Test.Counted`), so that the
-- | child process, not the import, does the work; it gives "drawn", or
-- | why it could not draw.
module Test.PhraseTimingCases
  ( chainDepth
  , onlyChain
  , onlyChainAtProductionSize
  , widenedChain
  ) where

import Prelude

import Data.Array as Array
import Data.Array.NonEmpty as NonEmptyArray
import Data.Bifunctor (lmap)
import Data.Either (Either, either)
import Data.Foldable (traverse_)
import Data.Maybe (Maybe(..))
import Data.String (joinWith)
import Data.Variant (Variant)
import Domain.Geometry (fromInt)
import Domain.Grammar (Analysis, NounPhrase)
import Domain.Grammar.Modifier (NounModifier, PrepPhrase)
import Domain.TextMetrics (TextMetrics)
import Features.Layout.Style
  ( Settings
  , Style
  , StyleErrors
  , mkStyle
  , settingsAt
  )
import Features.Notation (diagrams)
import Test.Analyses
  ( adjective
  , adverbPhrase
  , analysisOf
  , clauseOf
  , phrase
  , validated
  , verb
  )
import Test.Counted (countingWith)
import Test.Features.LayoutPhraseWidened (narrowMetrics, wideGap)
import Test.LayoutFixtures (laidOut)
import Test.Metrics (fixedMetrics)
import Test.PhraseAnalyses (onNoun, onVerb, prepPhraseWith, the)

-- | How each phrase of a chain is written: its preposition, the adverbs
-- | of the whole phrase, and its object's head and modifiers, the next
-- | phrase aside; and how many phrases the chain nests.
type Link =
  { preposition ∷ String
  , ofPhrase ∷ Array String
  , head ∷ String
  , modifiers ∷ Array NounModifier
  , modifierWords ∷ Array String
  , depth ∷ Int
  }

type Refusal = Variant (StyleErrors ())

-- | How many phrases each chain nests: the format's depth limit.
chainDepth ∷ Int
chainDepth = 32

-- | "Birds fly only in pond …", 32 phrases deep, each word measured
-- | counted.
onlyChain ∷ (String → String) → String
onlyChain = onlyChainAt 1600

-- | The same junction searches on the production grid.
onlyChainAtProductionSize ∷ (String → String) → String
onlyChainAtProductionSize = onlyChainAt 16000

onlyChainAt ∷ Int → (String → String) → String
onlyChainAt size count = outcomeOf (countingWith count (fixedMetrics size))
  (settingsAt (fromInt size))
  (chainOf onlyIn)
  where
  onlyIn =
    { preposition: "in"
    , ofPhrase: [ "only" ]
    , head: "pond"
    , modifiers: []
    , modifierWords: []
    , depth: chainDepth
    }

-- | "Birds fly alongside the blue pond …", 32 phrases deep, each word
-- | measured counted.
widenedChain ∷ (String → String) → String
widenedChain count = outcomeOf (countingWith count narrowMetrics)
  (wideGap unit)
  (chainOf alongside)
  where
  alongside =
    { preposition: "alongside"
    , ofPhrase: []
    , head: "pond"
    , modifiers: [ the "the", adjective "blue" ]
    , modifierWords: [ "the", "blue" ]
    , depth: chainDepth
    }

-- | "drawn" when every alternative is drawn, or the first refusal.
outcomeOf ∷ TextMetrics → Settings → Analysis → String
outcomeOf metrics settings analysis = either identity (const "drawn") do
  style ← lmap show (mkStyle metrics settings ∷ Either Refusal Style)
  valid ← lmap show (validated analysis)
  traverse_ (laidOut style) (NonEmptyArray.toArray (diagrams valid))

-- | "Birds fly" and the chain of phrases on the verb.
chainOf ∷ Link → Analysis
chainOf link = analysisOf sentence [] clause
  where
  clause = clauseOf (phrase "Birds" []) (verb "fly" []) Nothing
    [ onVerb (linkPhrase link (objectFrom link 1)) ]
  linkWords = link.ofPhrase <> [ link.preposition ] <> link.modifierWords
    <> [ link.head ]
  sentence = joinWith " "
    ([ "Birds", "fly" ] <> Array.concat (Array.replicate link.depth linkWords))

-- | The object of the phrase at the depth given, holding the next phrase
-- | unless it is the deepest.
objectFrom ∷ Link → Int → NounPhrase
objectFrom link depth = phrase link.head (link.modifiers <> deeper)
  where
  deeper = if depth >= link.depth then [] else [ nested link depth ]

-- | The phrase below the depth given, on the object's noun.
nested ∷ Link → Int → NounModifier
nested link depth = onNoun (linkPhrase link (objectFrom link (depth + 1)))

-- | The link's phrase with the object given.
linkPhrase ∷ Link → NounPhrase → PrepPhrase
linkPhrase link = prepPhraseWith
  { preposition: link.preposition
  , ofPreposition: []
  , ofPhrase: map plainAdverb link.ofPhrase
  }
  where
  plainAdverb word = adverbPhrase word []
