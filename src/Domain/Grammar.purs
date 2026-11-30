-- | The grammatical analysis of a sentence, as a person or a language model
-- | writes it. Fields name the grammatical function; what fills a slot
-- | states its own category (`Domain.Grammar.Head`,
-- | `Domain.Grammar.Modifier`). Every word is written as it appears in the
-- | sentence, once per occurrence; `Features.Validate` checks that.
-- |
-- | Phase 1 covers a subject, a verb of one or more words, an optional
-- | direct object, and one-word modifiers of the subject, the predicate or
-- | the object.
module Domain.Grammar
  ( Analysis
  , Sentence(..)
  , Clause
  , Predicate
  , NounPhrase
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Maybe (Maybe)
import Domain.Grammar.Head (Head)
import Domain.Grammar.Modifier (Modifier)

-- | The sentence as written, and one or more analyses of it. Each
-- | alternative is checked and drawn on its own.
type Analysis =
  { sentence ∷ String, alternatives ∷ NonEmptyArray Sentence }

-- | One analysis of a sentence. In this slice a sentence is one simple
-- | clause; later constructs add constructors.
data Sentence = SimpleSentence Clause

derive instance Eq Sentence

instance Show Sentence where
  show (SimpleSentence clause) = "(SimpleSentence " <> show clause <> ")"

type Clause = { subject ∷ NounPhrase, predicate ∷ Predicate }

-- | The verb's words in the order the author gives them, which is the
-- | order they are drawn in, and the modifiers of the predicate.
type Predicate =
  { verb ∷ NonEmptyArray String
  , directObject ∷ Maybe NounPhrase
  , modifiers ∷ Array Modifier
  }

-- | A head and the modifiers hanging from it, in the author's order.
type NounPhrase = { head ∷ Head, modifiers ∷ Array Modifier }
