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
  { -- | The sentence as written, punctuation and all: "Love conquers."
    -- | Each alternative is drawn on its own baseline (notation reference,
    -- | section 2.1).
    sentence ∷ String
  , -- | The analyses of the sentence, more than one only where it is
    -- | genuinely ambiguous: in "French teachers protest.", "French" as an
    -- | adjective or as a noun. Each is drawn as its own diagram (section
    -- | 2.1).
    alternatives ∷ NonEmptyArray Sentence
  }

-- | One analysis of a sentence. In this slice a sentence is one simple
-- | clause; later constructs add constructors.
data Sentence
  -- | A simple sentence: one clause, as "Love conquers." It has a subject
  -- | and a predicate, and is drawn on one baseline (notation reference,
  -- | section 2.1).
  = SimpleSentence Clause

derive instance Eq Sentence

instance Show Sentence where
  show (SimpleSentence clause) = "(SimpleSentence " <> show clause <> ")"

-- | A clause: a subject and what is said about it.
type Clause =
  { -- | The subject, who or what the clause is about: "Love" in "Love
    -- | conquers." It stands left of the subject–predicate divider
    -- | (notation reference, section 2.2).
    subject ∷ NounPhrase
  , -- | The predicate, what the clause says about the subject: "conquers"
    -- | in "Love conquers." It stands right of the subject–predicate
    -- | divider (section 2.2).
    predicate ∷ Predicate
  }

-- | The verb's words in the order the author gives them, which is the
-- | order they are drawn in, and the modifiers of the predicate.
type Predicate =
  { -- | The verb, one word or several: "is falling" in "The cold November
    -- | rain is falling." It is written on the baseline right of the
    -- | subject–predicate divider (notation reference, section 2.2).
    verb ∷ NonEmptyArray String
  , -- | The direct object, what receives the action, if there is one:
    -- | "writing" in "Clear thinking makes clear writing." It stands
    -- | behind the direct-object divider (section 2.3).
    directObject ∷ Maybe NounPhrase
  , -- | The modifiers of the verb, which are adverbs: "quietly" in "The
    -- | leaves fall quietly." Each hangs on a slant under the verb
    -- | (section 2.6).
    modifiers ∷ Array Modifier
  }

-- | A head and the modifiers hanging from it, in the author's order.
type NounPhrase =
  { -- | The word the phrase is about, a noun or a pronoun: "rain" in "The
    -- | cold November rain is falling." It is written on the baseline
    -- | (notation reference, section 2.1).
    head ∷ Head
  , -- | The words that describe the head: "The", "cold" and "November" in
    -- | the same sentence. Each hangs on a slant under the head (section
    -- | 2.6).
    modifiers ∷ Array Modifier
  }
