-- | The canonical spelling (`Features.Compare.Spelling`) of the parts
-- | every kind of node shares: a word written as an object with its
-- | adverbs, and a coordination's conjuncts, joiners and correlative.
module Features.Compare.Words
  ( Modified
  , adverbs
  , adverbSpelling
  , wordObject
  , coordinationOf
  , coordinationFields
  , joinerSpelling
  ) where

import Prelude

import Data.Array.NonEmpty as NonEmptyArray
import Data.Tuple (Tuple(..))
import Domain.Grammar.Coordination
  ( Coordinated
  , Joiner(..)
  , coordinatedItems
  )
import Domain.Grammar.Modifier (AdverbPhrase(..))
import Features.Compare.Node (Spelling(..), keyed, node, optional)

-- | A modified word: its word and its adverbs.
type Modified = { word ∷ String, modifiers ∷ Array AdverbPhrase }

adverbs ∷ Array AdverbPhrase → Spelling
adverbs modifiers = Items (map adverbSpelling modifiers)

adverbSpelling ∷ AdverbPhrase → Spelling
adverbSpelling (AdverbPhrase adverb) = keyed "adverb" (wordObject adverb)

-- | A word written as an object: the word and its adverbs.
wordObject ∷ Modified → Spelling
wordObject modified = node "word"
  [ Tuple "word" (Text modified.word)
  , Tuple "modifiers" (adverbs modified.modifiers)
  ]

-- | A coordination of modifiers, as its own object.
coordinationOf ∷ ∀ a. (a → Spelling) → Coordinated a → Spelling
coordinationOf itemSpelling coordinated =
  node "coordination" (coordinationFields itemSpelling coordinated)

-- | A coordination's conjuncts, its joiners and its correlative.
coordinationFields
  ∷ ∀ a. (a → Spelling) → Coordinated a → Array (Tuple String Spelling)
coordinationFields itemSpelling coordinated =
  [ Tuple "conjuncts" (Items (map itemSpelling items))
  , Tuple "joiners" (Items (map (joinerSpelling <<< _.joiner) rest))
  , Tuple "correlative" (optional Text coordinated.correlative)
  ]
  where
  items = NonEmptyArray.toArray (coordinatedItems coordinated)
  rest = NonEmptyArray.toArray coordinated.rest

joinerSpelling ∷ Joiner → Spelling
joinerSpelling joiner = case joiner of
  Conjunction word → keyed "conjunction" (Text word)
  Understood word → keyed "understood" (Text word)
