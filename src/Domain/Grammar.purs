-- | The grammatical analysis of a sentence, as a person or a language model
-- | writes it. Fields name the grammatical function; what fills a slot
-- | states its own category (`Domain.Grammar.Head`,
-- | `Domain.Grammar.Modifier`). Every word is written as it appears in the
-- | sentence, once per occurrence; `Features.Validate` checks that.
-- |
-- | This is version 2 of the tree (Phase 2 design, "The grammar AST"),
-- | for Phase 1's constructs: a subject, a verb of one or more words with
-- | its adverbs, an optional direct object, and one-word modifiers of the
-- | subject and the object.
module Domain.Grammar
  ( Analysis
  , Sentence(..)
  , Clause
  , Predicate
  , Verb
  , NounPhrase
  ) where

import Prelude

import Data.Array.NonEmpty (NonEmptyArray)
import Data.Maybe (Maybe)
import Domain.Grammar.Head (Head)
import Domain.Grammar.Modifier (NounModifier, VerbModifier)

-- | The sentence as written, and one or more analyses of it. Each
-- | alternative is checked and drawn on its own.
-- |
-- | - `sentence`: the sentence as written, punctuation and all: "Love
-- |   conquers." Each alternative is drawn on its own baseline (notation
-- |   reference, section 2.1).
-- | - `alternatives`: the analyses of the sentence, more than one only
-- |   where it is genuinely ambiguous: in "French teachers protest.",
-- |   "French" as an adjective or as a noun. Each is drawn as its own
-- |   diagram (notation reference, section 2.1).
type Analysis =
  { sentence ∷ String
  , alternatives ∷ NonEmptyArray Sentence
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
-- |
-- | - `subject`: who or what the clause is about: "Love" in "Love
-- |   conquers." It stands left of the subject–predicate divider
-- |   (notation reference, section 2.2).
-- | - `predicate`: what the clause says about the subject: "conquers" in
-- |   "Love conquers." It stands right of the subject–predicate divider
-- |   (notation reference, section 2.2).
type Clause =
  { subject ∷ NounPhrase
  , predicate ∷ Predicate
  }

-- | What the clause says about its subject: a verb and, if there is one,
-- | its direct object.
-- |
-- | - `verb`: the verb with its own modifiers: "fall quietly" in "The
-- |   leaves fall quietly." It is written on the baseline right of the
-- |   subject–predicate divider (notation reference, section 2.2).
-- | - `directObject`: what receives the action, if there is one: "writing"
-- |   in "Clear thinking makes clear writing." It stands behind the
-- |   direct-object divider (notation reference, section 2.3).
type Predicate =
  { verb ∷ Verb
  , directObject ∷ Maybe NounPhrase
  }

-- | The verb's words in the order the author gives them, which is the
-- | order they are drawn in, and the words that modify the verb.
-- |
-- | - `words`: the verb, one word or several: "is falling" in "The cold
-- |   November rain is falling." The words are written together on the
-- |   baseline (notation reference, section 2.2).
-- | - `modifiers`: the modifiers of the verb, which are adverbs: "quietly"
-- |   in "The leaves fall quietly." Each hangs on a slant under the verb
-- |   (notation reference, section 2.6).
type Verb =
  { words ∷ NonEmptyArray String
  , modifiers ∷ Array VerbModifier
  }

-- | A head and the modifiers hanging from it, in the author's order.
-- |
-- | - `head`: the word the phrase is about, a noun or a pronoun: "rain" in
-- |   "The cold November rain is falling." It is written on the baseline
-- |   (notation reference, section 2.1).
-- | - `modifiers`: the words that describe the head: "The", "cold" and
-- |   "November" in the same sentence. Each hangs on a slant under the
-- |   head (notation reference, section 2.6).
type NounPhrase =
  { head ∷ Head
  , modifiers ∷ Array NounModifier
  }
